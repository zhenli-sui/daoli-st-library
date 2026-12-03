(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumCellEnergyDensityCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电（电芯装配 / 成组指标）
 * 功能 (Function)       : 电芯质量/体积能量密度核算与达标判定。这两个指标是电芯
 *                         对外交付的核心参数，也是装配段所有"省料/多注/超重"问题
 *                         的最终暴露点。算法是两次除，但三处口径必须一致：
 *                         一是单位，容量 Ah × 电压 V = Wh，若容量给的是 mAh 就
 *                            要除 1000，差 1000 倍；重量给 g 要除 1000 才是 kg；
 *                            两者同时漏除，结果反而"看起来对"（比值不变），所以
 *                            必须同时输出绝对 Wh 供核对。
 *                         二是体积口径，软包用"含气袋"外形体积，硬壳用"含极柱"
 *                            外形体积，用裸壳体积会高估 5~8%，对外报数时属于虚标。
 *                         三是评判方式，质量能量密度与体积能量密度是两条独立的
 *                         达标线，不能只报其一；而且"达标"应给出距目标与距下限
 *                         两个方向，只判下限会让"刚好压线"的批次看不出风险。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 31484 / GB/T 31486
 *                         动力电池电性能与能量密度口径、QC/T 743 电动汽车用
 *                         锂离子电池；双指标与双向判定为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 容量 Ah，电压 V，重量 g，体积 mL，能量密度 Wh/kg 与 Wh/L。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCapacityAh  : REAL ｜ 额定容量 Ah
// [IN   ] rNominalV    : REAL ｜ 标称电压 V
// [IN   ] rWeightG     : REAL ｜ 电芯重量 g
// [IN   ] rVolumeMl    : REAL ｜ 电芯外形体积 mL（含极柱/气袋）
// [IN   ] rMinWhKg     : REAL ｜ 质量能量密度下限 Wh/kg
// [IN   ] rTargetWhKg  : REAL ｜ 质量能量密度目标 Wh/kg
// [IN   ] rMinWhL      : REAL ｜ 体积能量密度下限 Wh/L
// [OUT  ] rEnergyWh   : REAL ｜ 总能量 Wh
// [OUT  ] rWhPerKg    : REAL ｜ 质量能量密度 Wh/kg
// [OUT  ] rWhPerL     : REAL ｜ 体积能量密度 Wh/L
// [OUT  ] rDevPct     : REAL ｜ 质量能量密度相对目标偏差 %
// [OUT  ] nLevel      : INT  ｜ 0 达标 1 仅达下限 2 不达标或入参非法
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] Wh/kg       : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   能量 Wh = 容量 Ah × 标称电压 V
//   Wh/kg = Wh/(重量 g/1000)；Wh/L = Wh/(体积 mL/1000)
// 调用示例 / usage:
//   rD := FC_DL_LithiumCellEnergyDensityCalc(rCapacityAh := 50.0, rNominalV := 3.68,
//           rWeightG := 880.0, rVolumeMl := 355.0, rMinWhKg := 200.0,
//           rTargetWhKg := 215.0, rMinWhL := 480.0, rEnergyWh => rEw,
//           rWhPerKg => rWk, rWhPerL => rWl, rDevPct => rDv, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每批终检抽测；不参与周期扫描）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  纯四则；g→kg、mL→L 均显式除 1000
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumCellEnergyDensityCalc : REAL
VAR_INPUT
    rCapacityAh : REAL;   // 容量 [Ah] / Capacity [Ah]
    rNominalV   : REAL;   // 标称电压 [V] / Nominal voltage [V]
    rWeightG    : REAL;   // 重量 [g] / Weight [g]
    rVolumeMl   : REAL;   // 体积 [mL] / Volume [mL]
    rMinWhKg    : REAL;   // Wh/kg 下限 / Min gravimetric density
    rTargetWhKg : REAL;   // Wh/kg 目标 / Target gravimetric density
    rMinWhL     : REAL;   // Wh/L 下限 / Min volumetric density
END_VAR
VAR_OUTPUT
    rEnergyWh : REAL;   // 总能量 [Wh] / Energy [Wh]
    rWhPerKg  : REAL;   // 质量能量密度 [Wh/kg] / Gravimetric density [Wh/kg]
    rWhPerL   : REAL;   // 体积能量密度 [Wh/L] / Volumetric density [Wh/L]
    rDevPct   : REAL;   // 相对目标偏差 [%] / Deviation [%]
    nLevel    : INT;    // 等级 / Level
    bBad      : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG  : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS  : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_KG   : REAL := 1000.0;   // g→kg, mL→L [-]
END_VAR

// 段 1｜预置
FC_DL_LithiumCellEnergyDensityCalc := -1.0;
rEnergyWh := 0.0;
rWhPerKg := 0.0;
rWhPerL := 0.0;
rDevPct := 0.0;
nLevel := 0;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rCapacityAh > -DL_BIG AND rCapacityAh < DL_BIG)
   OR NOT (rNominalV > -DL_BIG AND rNominalV < DL_BIG)
   OR NOT (rWeightG > -DL_BIG AND rWeightG < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rVolumeMl > -DL_BIG AND rVolumeMl < DL_BIG)
   OR NOT (rMinWhKg > -DL_BIG AND rMinWhKg < DL_BIG)
   OR NOT (rTargetWhKg > -DL_BIG AND rTargetWhKg < DL_BIG)
   OR NOT (rMinWhL > -DL_BIG AND rMinWhL < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rCapacityAh <= 0.0) OR (rNominalV <= 0.0) THEN
    bBad := TRUE;   // 容量或电压非正，能量无意义
    nLevel := 2;
    RETURN;
END_IF;
IF (rWeightG <= DL_EPS) OR (rVolumeMl <= DL_EPS) THEN
    bBad := TRUE;   // 重量/体积为零，密度发散
    nLevel := 2;
    RETURN;
END_IF;
IF (rMinWhKg <= 0.0) OR (rMinWhL <= 0.0) OR (rTargetWhKg <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF rTargetWhKg < rMinWhKg THEN
    bBad := TRUE;   // 目标低于下限：指标表填错
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜能量与双密度（g→kg、mL→L 显式除 1000）
rEnergyWh := rCapacityAh * rNominalV;
rWhPerKg := rEnergyWh / (rWeightG / DL_KG);
rWhPerL := rEnergyWh / (rVolumeMl / DL_KG);

// 段 5｜偏差与判级（质量密度达标分两级，体积密度只判下限）
rDevPct := (rWhPerKg - rTargetWhKg) / rTargetWhKg * 100.0;
IF (rWhPerKg < rMinWhKg) OR (rWhPerL < rMinWhL) THEN
    nLevel := 2;
ELSIF rWhPerKg < rTargetWhKg THEN
    nLevel := 1;    // 仅过下限未达目标，压线批次需跟踪
END_IF;

FC_DL_LithiumCellEnergyDensityCalc := rWhPerKg;
END_FUNCTION
