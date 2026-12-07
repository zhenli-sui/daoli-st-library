(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TireMixerSpecificEnergy
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·轮胎（密炼比能量）
 * 功能 (Function)       : 密炼机比能量核算。以周期平均有功功率乘密炼周期得单批能耗，
 *                         再除以批重得 kWh/kg。比能量是胶料门尼黏度与分散度的唯一
 *                         可控代理量：低则分散不良，高则分子链断裂（门尼反弹、喷霜），
 *                         故必须落在窄带内。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《橡胶工业手册》第三分册密炼章
 *                         「比能量 = 单批能耗/批重」与 GB/T 1232.1 门尼黏度试验口径；
 *                         独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 功率 kW，周期 min，批重 kg；比能量 kWh/kg。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rAvgKw      : REAL ｜ 周期内有功功率均值 kW
// [IN   ] rIdleKw     : REAL ｜ 空载（空密炼）功率 kW
// [IN   ] rCycleMin   : REAL ｜ 密炼周期 min（从投料到排胶）
// [IN   ] rBatchKg    : REAL ｜ 单批胶重 kg
// [IN   ] rTargetKwhKg: REAL ｜ 目标比能量 kWh/kg
// [OUT  ] rSpecKwhKg  : REAL ｜ 实际比能量 kWh/kg
// [OUT  ] rDevPct     : REAL ｜ 相对偏差 %
// [OUT  ] rBatchKwh   : REAL ｜ 单批能耗 kWh
// [OUT  ] nLevel      : INT  ｜ 0 正常 1 预警 2 超限
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] 比能量     : REAL ｜ kWh/kg，非法时返回 -1.0
// 计算口径 / formula: 单批能耗=(P−P0)·t/60 [kWh]；比能量=单批能耗/批重 [kWh/kg]
// 调用示例 / usage:
//   rE := FC_DL_TireMixerSpecificEnergy(rAvgKw := 2100.0, rIdleKw := 260.0,
//           rCycleMin := 3.4, rBatchKg := 255.0, rTargetKwhKg := 0.30,
//           rSpecKwhKg => rE, rDevPct => rDev, rBatchKwh => rBk, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  事件触发（每批排胶时算一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；功率均值须用同一周期窗口，不得跨批累加
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TireMixerSpecificEnergy : REAL
VAR_INPUT
    rAvgKw       : REAL;   // 平均有功 [kW] / Average active power [kW]
    rIdleKw      : REAL;   // 空载 [kW] / Idle power [kW]
    rCycleMin    : REAL;   // 周期 [min] / Mixing cycle [min]
    rBatchKg     : REAL;   // 批重 [kg] / Batch mass [kg]
    rTargetKwhKg : REAL;   // 目标比能量 [kWh/kg] / Target specific energy [kWh/kg]
END_VAR
VAR_OUTPUT
    rSpecKwhKg   : REAL;   // 比能量 [kWh/kg] / Specific energy [kWh/kg]
    rDevPct      : REAL;   // 偏差 [%] / Deviation [%]
    rBatchKwh    : REAL;   // 单批能耗 [kWh] / Energy per batch [kWh]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rAbsDev      : REAL;   // 偏差绝对值 [%] / Absolute deviation [%]
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_TireMixerSpecificEnergy := -1.0;
rSpecKwhKg := 0.0;
rDevPct := 0.0;
rBatchKwh := 0.0;
nLevel := 0;
bBad := FALSE;
rAbsDev := 0.0;

// 段 2｜非有限拦截
IF NOT (rAvgKw > -DL_BIG AND rAvgKw < DL_BIG)
   OR NOT (rIdleKw > -DL_BIG AND rIdleKw < DL_BIG)
   OR NOT (rCycleMin > -DL_BIG AND rCycleMin < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rBatchKg > -DL_BIG AND rBatchKg < DL_BIG)
   OR NOT (rTargetKwhKg > -DL_BIG AND rTargetKwhKg < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：周期/批重/目标为正，空载不得吃掉全部功率
IF rCycleMin <= DL_EPS OR rBatchKg <= DL_EPS OR rTargetKwhKg <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rAvgKw <= 0.0 OR rIdleKw < 0.0 OR rIdleKw >= rAvgKw THEN
    bBad := TRUE;   // 空载不小于平均功率：多为功率变送器零点漂移
    RETURN;
END_IF;

// 段 4｜单批能耗与比能量
rBatchKwh := (rAvgKw - rIdleKw) * rCycleMin / 60.0;
rSpecKwhKg := rBatchKwh / rBatchKg;
IF NOT (rSpecKwhKg > -DL_BIG AND rSpecKwhKg < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 5｜分级 4% / 8%（比能量对门尼极敏感，窗口须窄）
rDevPct := ((rSpecKwhKg - rTargetKwhKg) / rTargetKwhKg) * 100.0;
rAbsDev := rDevPct;
IF rAbsDev < 0.0 THEN
    rAbsDev := -rAbsDev;
END_IF;
IF rAbsDev >= 8.0 THEN
    nLevel := 2;
ELSIF rAbsDev >= 4.0 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_TireMixerSpecificEnergy := rSpecKwhKg;
END_FUNCTION
