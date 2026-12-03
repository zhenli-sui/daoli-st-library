(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TextileSizingPickupCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·纺织（浆纱）
 * 功能 (Function)       : 浆纱上浆率核算。上浆率必须用干重比，湿重直接相减会把回潮率差
 *                         当成浆料，误差可达数个百分点（回潮率每差 1% 就虚增约 1% 上浆率）。
 *                         本件先按回潮率折干重，再算 (干浆纱 − 干原纱)/干原纱。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 FZ/T 10007 浆纱上浆率试验方法
 *                         （干重法）与棉纺织手册回潮率折算惯例；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用实数运算。
 * 接口约定 (Contract)   : 重量单位 g（同批同长度试样）；回潮率为百分数（8.5 表示 8.5%）。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSizedWetG     : REAL ｜ 浆纱湿重 g
// [IN   ] rSizedMoistPct : REAL ｜ 浆纱回潮率 %
// [IN   ] rRawWetG       : REAL ｜ 原纱湿重 g
// [IN   ] rRawMoistPct   : REAL ｜ 原纱回潮率 %
// [IN   ] rTargetPickup  : REAL ｜ 目标上浆率 %
// [IN   ] rTolPct        : REAL ｜ 允许偏差 %
// [OUT  ] rDrySizedG     : REAL ｜ 浆纱干重 g
// [OUT  ] rDryRawG       : REAL ｜ 原纱干重 g
// [OUT  ] rPickupPct     : REAL ｜ 上浆率 %
// [OUT  ] rDevPct        : REAL ｜ 偏差 %
// [OUT  ] nLevel         : INT  ｜ 0 正常 1 预警 2 报警
// [OUT  ] bBad           : BOOL ｜ 入参非法
// [RET  ] 上浆率 %       : REAL
// 计算口径 / formula: 干重 = 湿重/(1+回潮/100)；上浆率 = (干浆 − 干原)/干原 × 100
// 调用示例 / usage:
//   rP := FC_DL_TextileSizingPickupCalc(rSizedWetG := 108.6, rSizedMoistPct := 7.2,
//   rRawWetG := 100.0, rRawMoistPct := 8.5, rTargetPickup := 10.0, rTolPct := 1.0,
//   rDrySizedG => rDS, rDryRawG => rDR, rPickupPct => rP, rDevPct => rD,
//   nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  事件触发（每批试验一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；回潮率分母已做正定保护
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TextileSizingPickupCalc : REAL
VAR_INPUT
    rSizedWetG     : REAL;   // 浆纱湿重 [g] / Sized wet weight [g]
    rSizedMoistPct : REAL;   // 浆纱回潮率 [%] / Sized moisture regain [%]
    rRawWetG       : REAL;   // 原纱湿重 [g] / Raw wet weight [g]
    rRawMoistPct   : REAL;   // 原纱回潮率 [%] / Raw moisture regain [%]
    rTargetPickup  : REAL;   // 目标上浆率 [%] / Target size pickup [%]
    rTolPct        : REAL;   // 允许偏差 [%] / Allowed deviation [%]
END_VAR
VAR_OUTPUT
    rDrySizedG     : REAL;   // 浆纱干重 [g] / Sized dry weight [g]
    rDryRawG       : REAL;   // 原纱干重 [g] / Raw dry weight [g]
    rPickupPct     : REAL;   // 上浆率 [%] / Size pickup [%]
    rDevPct        : REAL;   // 偏差 [%] / Deviation [%]
    nLevel         : INT;    // 等级 / Level
    bBad           : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rDev  : REAL;            // 偏差绝对值 [%] / Absolute deviation [%]
END_VAR
VAR CONSTANT
    DL_EPS : REAL := 1.0E-9;   // 分母零闸 [-] / Division-zero gate
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_MOIST_MAX : REAL := 40.0;   // 回潮率上限 [%] / Moisture regain ceiling
END_VAR

FC_DL_TextileSizingPickupCalc := 0.0;
rDrySizedG := 0.0;
rDryRawG := 0.0;
rPickupPct := 0.0;
rDevPct := 0.0;
nLevel := 0;
bBad := FALSE;

IF NOT (rSizedWetG > -DL_BIG AND rSizedWetG < DL_BIG)
   OR NOT (rSizedMoistPct > -DL_BIG AND rSizedMoistPct < DL_BIG)
   OR NOT (rRawWetG > -DL_BIG AND rRawWetG < DL_BIG)
   OR NOT (rRawMoistPct > -DL_BIG AND rRawMoistPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF (rSizedWetG <= 0.0) OR (rRawWetG <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
// 回潮率物理域：负值无意义，超过 40% 说明试样带水，折算会失真
IF (rSizedMoistPct < 0.0) OR (rSizedMoistPct > DL_MOIST_MAX)
   OR (rRawMoistPct < 0.0) OR (rRawMoistPct > DL_MOIST_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rTolPct <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

rDrySizedG := rSizedWetG / (1.0 + rSizedMoistPct / 100.0);
rDryRawG := rRawWetG / (1.0 + rRawMoistPct / 100.0);

IF rDryRawG <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;

rPickupPct := (rDrySizedG - rDryRawG) / rDryRawG * 100.0;

// 上浆率负值意味着浆纱比原纱轻，属称量或标签错，钳 0 并直接报警
IF rPickupPct < 0.0 THEN
    rPickupPct := 0.0;
    nLevel := 2;
END_IF;

rDevPct := rPickupPct - rTargetPickup;
rDev := rDevPct;
IF rDev < 0.0 THEN
    rDev := -rDev;
END_IF;

IF nLevel < 2 THEN
    IF rDev >= 2.0 * rTolPct THEN
        nLevel := 2;
    ELSIF rDev >= rTolPct THEN
        nLevel := 1;
    ELSE
        nLevel := 0;
    END_IF;
END_IF;

FC_DL_TextileSizingPickupCalc := rPickupPct;
END_FUNCTION
