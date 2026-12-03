(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TireTreadMeterWeight
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·轮胎（胎面米重）
 * 功能 (Function)       : 胎面挤出米重与产量核算。截面近似矩形时每米质量 = 宽(mm) ×
 *                         厚(mm) × 密度(g/cm³)，量纲恰为 g/m（mm²·g/cm³ = g/m，已验）；
 *                         再乘线速得小时产量。米重是与压出尺寸脱钩的独立判据：尺寸
 *                         合格但密度漂移（气孔、焦烧）只能靠米重发现。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《橡胶工业手册》第六分册挤出章
 *                         米重法控厚与 GB/T 533 橡胶密度试验口径；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 宽厚 mm，密度 g/cm³，线速 m/min；米重 g/m，产量 kg/h。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rWidthMm     : REAL ｜ 胎面宽度 mm
// [IN   ] rThickMm     : REAL ｜ 胎面厚度 mm（含花纹沟基厚）
// [IN   ] rDensityGCm3 : REAL ｜ 胶料密度 g/cm³（典型 1.10~1.20）
// [IN   ] rSpeedMpm    : REAL ｜ 挤出线速 m/min
// [IN   ] rTargetGm    : REAL ｜ 目标米重 g/m
// [IN   ] rTolPct      : REAL ｜ 米重允差 %
// [OUT  ] rMeterGm     : REAL ｜ 实际米重 g/m
// [OUT  ] rKgH         : REAL ｜ 小时产量 kg/h
// [OUT  ] rDevPct      : REAL ｜ 偏差 %
// [OUT  ] nLevel       : INT  ｜ 0 正常 1 预警 2 超限
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 米重        : REAL ｜ g/m，非法时返回 -1.0
// 计算口径 / formula: 米重 = 宽·厚·密度 [g/m]；产量 = 米重·线速·60/1000 [kg/h]
// 调用示例 / usage:
//   rG := FC_DL_TireTreadMeterWeight(rWidthMm := 205.0, rThickMm := 14.5,
//           rDensityGCm3 := 1.15, rSpeedMpm := 4.2, rTargetGm := 3420.0, rTolPct := 3.0,
//           rMeterGm => rG, rKgH => rK, rDevPct => rDev, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  500 ms 周期（随线速与测厚刷新）
// 运行环境 / env:   IEC 61131-3 标准 ST；花纹胎面按基厚计，花纹体积另计补偿
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TireTreadMeterWeight : REAL
VAR_INPUT
    rWidthMm     : REAL;   // 宽度 [mm] / Tread width [mm]
    rThickMm     : REAL;   // 厚度 [mm] / Tread thickness [mm]
    rDensityGCm3 : REAL;   // 密度 [g/cm3] / Compound density [g/cm3]
    rSpeedMpm    : REAL;   // 线速 [m/min] / Line speed [m/min]
    rTargetGm    : REAL;   // 目标米重 [g/m] / Target meter weight [g/m]
    rTolPct      : REAL;   // 允差 [%] / Tolerance [%]
END_VAR
VAR_OUTPUT
    rMeterGm     : REAL;   // 米重 [g/m] / Meter weight [g/m]
    rKgH         : REAL;   // 产量 [kg/h] / Output [kg/h]
    rDevPct      : REAL;   // 偏差 [%] / Deviation [%]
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
FC_DL_TireTreadMeterWeight := -1.0;
rMeterGm := 0.0;
rKgH := 0.0;
rDevPct := 0.0;
nLevel := 0;
bBad := FALSE;
rAbsDev := 0.0;

// 段 2｜非有限拦截
IF NOT (rWidthMm > -DL_BIG AND rWidthMm < DL_BIG)
   OR NOT (rThickMm > -DL_BIG AND rThickMm < DL_BIG)
   OR NOT (rDensityGCm3 > -DL_BIG AND rDensityGCm3 < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rSpeedMpm > -DL_BIG AND rSpeedMpm < DL_BIG)
   OR NOT (rTargetGm > -DL_BIG AND rTargetGm < DL_BIG)
   OR NOT (rTolPct > -DL_BIG AND rTolPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸
IF rWidthMm <= DL_EPS OR rThickMm <= DL_EPS OR rTargetGm <= DL_EPS OR rTolPct < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rDensityGCm3 < 0.9 OR rDensityGCm3 > 1.6 THEN
    bBad := TRUE;   // 胶料密度物理区间；超出多为比重计口径错
    RETURN;
END_IF;
IF rSpeedMpm < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜米重：mm·mm·g/cm³ 数值上即 g/m
rMeterGm := rWidthMm * rThickMm * rDensityGCm3;

// 段 5｜产量
rKgH := rMeterGm * rSpeedMpm * 60.0 / 1000.0;
IF NOT (rKgH > -DL_BIG AND rKgH < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 6｜分级：超允差预警、超两倍允差超限
rDevPct := ((rMeterGm - rTargetGm) / rTargetGm) * 100.0;
rAbsDev := rDevPct;
IF rAbsDev < 0.0 THEN
    rAbsDev := -rAbsDev;
END_IF;
IF rAbsDev >= 2.0 * rTolPct THEN
    nLevel := 2;
ELSIF rAbsDev >= rTolPct THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_TireTreadMeterWeight := rMeterGm;
END_FUNCTION
