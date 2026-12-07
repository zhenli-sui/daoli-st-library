(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TireMixerHeatBalance
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·轮胎（密炼热平衡）
 * 功能 (Function)       : 密炼机热平衡闭合度核算。机械功几乎全部转为热，一部分被冷却
 *                         水带走，其余蓄在胶料里升温；用能量差值预测排胶温升，与实测
 *                         温升相比得闭合度。闭合度持续偏低说明冷却水侧流量计或进出水
 *                         温差测点失准（水量虚高），是排胶温度超限的常见假信号来源。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《橡胶工业手册》第三分册密炼
 *                         热平衡章与 GB/T 2941 橡胶物理试验环境口径；能量方程独立推导。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 能量 kWh/kJ，温度 ℃（温差用 K），水流量 L/min。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSpecKwhKg   : REAL ｜ 本批比能量 kWh/kg
// [IN   ] rBatchKg     : REAL ｜ 批重 kg
// [IN   ] rCycleMin    : REAL ｜ 密炼周期 min
// [IN   ] rWaterLpm    : REAL ｜ 冷却水总流量 L/min
// [IN   ] rDtWaterC    : REAL ｜ 冷却水进出温差 ℃（出−进）
// [IN   ] rChargeTC    : REAL ｜ 投料温度 ℃
// [IN   ] rDischargeTC : REAL ｜ 排胶温度 ℃
// [IN   ] rCpRubberKj  : REAL ｜ 胶料比热 kJ/(kg·K)（典型 1.9）
// [OUT  ] rWorkKj      : REAL ｜ 机械功 kJ
// [OUT  ] rCoolKj      : REAL ｜ 冷却带走 kJ
// [OUT  ] rPredDtK     : REAL ｜ 预测温升 K
// [OUT  ] rClosurePct  : REAL ｜ 闭合度 %（预测/实测）
// [OUT  ] nLevel       : INT  ｜ 0 正常 1 偏差 2 严重偏差
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 闭合度      : REAL ｜ %，非法时返回 -1.0
// 计算口径 / formula: 功 W=E·m·3600 [kJ]；冷却 Q=Lpm·4.19·ΔT·t [kJ]；
//                     预测温升=(W−Q)/(m·cp) [K]；闭合度=预测/实测·100
// 调用示例 / usage:
//   rC := FC_DL_TireMixerHeatBalance(rSpecKwhKg := 0.30, rBatchKg := 255.0,
//           rCycleMin := 3.4, rWaterLpm := 520.0, rDtWaterC := 6.5, rChargeTC := 45.0,
//           rDischargeTC := 152.0, rCpRubberKj := 1.9,
//           rWorkKj => rW, rCoolKj => rQ, rPredDtK => rDt, rClosurePct => rC,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  事件触发（每批排胶时算一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；水比热取 4.19 kJ/(kg·K)、密度按 1.0 kg/L
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TireMixerHeatBalance : REAL
VAR_INPUT
    rSpecKwhKg   : REAL;   // 比能量 [kWh/kg] / Specific energy [kWh/kg]
    rBatchKg     : REAL;   // 批重 [kg] / Batch mass [kg]
    rCycleMin    : REAL;   // 周期 [min] / Cycle time [min]
    rWaterLpm    : REAL;   // 冷却水 [L/min] / Cooling water [L/min]
    rDtWaterC    : REAL;   // 水温差 [K] / Water temperature rise [K]
    rChargeTC    : REAL;   // 投料温度 [C] / Charge temperature [C]
    rDischargeTC : REAL;   // 排胶温度 [C] / Discharge temperature [C]
    rCpRubberKj  : REAL;   // 胶比热 [kJ/kgK] / Rubber specific heat [kJ/kgK]
END_VAR
VAR_OUTPUT
    rWorkKj      : REAL;   // 机械功 [kJ] / Mechanical work [kJ]
    rCoolKj      : REAL;   // 冷却热 [kJ] / Heat removed [kJ]
    rPredDtK     : REAL;   // 预测温升 [K] / Predicted temperature rise [K]
    rClosurePct  : REAL;   // 闭合度 [%] / Energy closure [%]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rMeasDtK     : REAL;   // 实测温升 [K] / Measured temperature rise [K]
    rAbsDev      : REAL;   // 闭合偏差 [%] / Closure deviation [%]
END_VAR
VAR CONSTANT
    DL_CP_WATER : REAL := 4.19;    // 水比热 [kJ/(kg·K)] / Water specific heat
    DL_BIG      : REAL := 1.0E12;  // 非有限值闸 [-] / Finiteness gate
    DL_EPS      : REAL := 1.0E-6;  // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_TireMixerHeatBalance := -1.0;
rWorkKj := 0.0;
rCoolKj := 0.0;
rPredDtK := 0.0;
rClosurePct := 0.0;
nLevel := 0;
bBad := FALSE;
rMeasDtK := 0.0;
rAbsDev := 0.0;

// 段 2｜非有限拦截
IF NOT (rSpecKwhKg > -DL_BIG AND rSpecKwhKg < DL_BIG)
   OR NOT (rBatchKg > -DL_BIG AND rBatchKg < DL_BIG)
   OR NOT (rCycleMin > -DL_BIG AND rCycleMin < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rWaterLpm > -DL_BIG AND rWaterLpm < DL_BIG)
   OR NOT (rDtWaterC > -DL_BIG AND rDtWaterC < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rChargeTC > -DL_BIG AND rChargeTC < DL_BIG)
   OR NOT (rDischargeTC > -DL_BIG AND rDischargeTC < DL_BIG)
   OR NOT (rCpRubberKj > -DL_BIG AND rCpRubberKj < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：比能量/批重/周期/比热为正；水温差不设上限（回水温度可低于进水）
IF rSpecKwhKg <= 0.0 OR rBatchKg <= DL_EPS OR rCycleMin <= DL_EPS OR rCpRubberKj <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rWaterLpm < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜实测温升：排胶必须比投料热，否则不是密炼过程
rMeasDtK := rDischargeTC - rChargeTC;
IF rMeasDtK <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 5｜机械功与冷却带走热（1 kWh = 3600 kJ）
rWorkKj := rSpecKwhKg * rBatchKg * 3600.0;
rCoolKj := rWaterLpm * DL_CP_WATER * rDtWaterC * rCycleMin;

// 段 6｜预测温升与闭合度
rPredDtK := (rWorkKj - rCoolKj) / (rBatchKg * rCpRubberKj);
IF rPredDtK < 0.0 THEN
    rPredDtK := 0.0;   // 冷却量大于机械功=热平衡不自洽，钳零并靠闭合度暴露
END_IF;
rClosurePct := (rPredDtK / rMeasDtK) * 100.0;
IF NOT (rClosurePct > -DL_BIG AND rClosurePct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 7｜分级：闭合度偏离 100% 的幅度，20% 偏差 / 35% 严重
rAbsDev := rClosurePct - 100.0;
IF rAbsDev < 0.0 THEN
    rAbsDev := -rAbsDev;
END_IF;
IF rAbsDev >= 35.0 THEN
    nLevel := 2;
ELSIF rAbsDev >= 20.0 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_TireMixerHeatBalance := rClosurePct;
END_FUNCTION
