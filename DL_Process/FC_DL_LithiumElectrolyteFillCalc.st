(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumElectrolyteFillCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电（电芯装配 / 注液）
 * 功能 (Function)       : 理论注液量核算（按孔隙容积）。电解液不是"装满壳体"，
 *                         而是恰好填满正极、负极、隔膜三者的孔隙——多注会顶死
 *                         安全阀、增加产气与内压，少注则浸润不全、容量与循环
 *                         双降、且局部干区会析锂。所以注液量的物理上限由孔隙
 *                         容积决定，工艺上再加 5~15% 过量（补偿化成消耗与浸润
 *                         不充分）。
 *                         计算必须按三层分别求体积再乘各自孔隙率，不能用一个
 *                         "平均孔隙率"糊过去：正极孔隙率 20~25%、负极 25~35%、
 *                         隔膜 40~50%，三者差一倍，用平均值会让注液量偏差
 *                         10% 以上，而这个偏差在注液机上完全看不出来（机器只
 *                         执行给定值）。
 *                         单位链是主要风险点：面积 cm²、厚度 µm、密度 g/cm³。
 *                         µm→cm 需乘 1e-4，cm³×g/cm³ 直接得 g。这里若把 µm
 *                         当 mm 处理，注液量会差 10 倍，且数值仍在"看起来合理"
 *                         的几十克范围内，只有称重核对才暴露。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《锂离子电池制造工艺》
 *                         注液与浸润章、极片孔隙率测定（压汞/比重法）；
 *                         三层分行求和与过量系数为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 面积 cm²（双面已折算），厚度 µm，孔隙率 %，密度 g/cm³，注液 g。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCoatAreaCm2   : REAL ｜ 单极片有效面积 cm²（双面涂布面积已折算）
// [IN   ] rCathThkUm     : REAL ｜ 正极涂层总厚度 µm（双面之和）
// [IN   ] rAnodeThkUm    : REAL ｜ 负极涂层总厚度 µm（双面之和）
// [IN   ] rSepThkUm      : REAL ｜ 隔膜厚度 µm（单层，按两层计由调用方折算）
// [IN   ] rCathPorPct    : REAL ｜ 正极孔隙率 %
// [IN   ] rAnodePorPct   : REAL ｜ 负极孔隙率 %
// [IN   ] rSepPorPct     : REAL ｜ 隔膜孔隙率 %
// [IN   ] rExcessPct     : REAL ｜ 工艺过量 %
// [IN   ] rDensityGcm3   : REAL ｜ 电解液密度 g/cm³（常 1.20~1.25）
// [OUT  ] rPoreVolCm3   : REAL ｜ 孔隙总容积 cm³
// [OUT  ] rFillG        : REAL ｜ 理论注液量 g
// [OUT  ] rFillMl       : REAL ｜ 理论注液量 mL
// [OUT  ] nLevel        : INT  ｜ 0 正常 1 过量系数偏大 2 入参非法
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 理论注液 g    : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   单层孔隙容积 cm³ = 面积 cm² × 厚度 µm × 1e-4 × 孔隙率
//   总容积 = 正极 + 负极 + 隔膜；注液 g = 总容积 ×(1+过量/100)× 密度
// 调用示例 / usage:
//   rG := FC_DL_LithiumElectrolyteFillCalc(rCoatAreaCm2 := 120.0, rCathThkUm := 130.0,
//           rAnodeThkUm := 140.0, rSepThkUm := 24.0, rCathPorPct := 22.0,
//           rAnodePorPct := 30.0, rSepPorPct := 45.0, rExcessPct := 8.0,
//           rDensityGcm3 := 1.22, rPoreVolCm3 => rPv, rFillG => rFg,
//           rFillMl => rFm, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（换型或配方变更时；不参与周期扫描）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  纯四则，µm→cm 用 1e-4 显式常数
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumElectrolyteFillCalc : REAL
VAR_INPUT
    rCoatAreaCm2 : REAL;   // 极片面积 [cm2] / Electrode area [cm2]
    rCathThkUm   : REAL;   // 正极涂层总厚 [um] / Cathode coat thickness [um]
    rAnodeThkUm  : REAL;   // 负极涂层总厚 [um] / Anode coat thickness [um]
    rSepThkUm    : REAL;   // 隔膜厚度 [um] / Separator thickness [um]
    rCathPorPct  : REAL;   // 正极孔隙率 [%] / Cathode porosity [%]
    rAnodePorPct : REAL;   // 负极孔隙率 [%] / Anode porosity [%]
    rSepPorPct   : REAL;   // 隔膜孔隙率 [%] / Separator porosity [%]
    rExcessPct   : REAL;   // 过量系数 [%] / Excess ratio [%]
    rDensityGcm3 : REAL;   // 电解液密度 [g/cm3] / Electrolyte density [g/cm3]
END_VAR
VAR_OUTPUT
    rPoreVolCm3 : REAL;   // 孔隙容积 [cm3] / Pore volume [cm3]
    rFillG      : REAL;   // 理论注液 [g] / Fill mass [g]
    rFillMl     : REAL;   // 理论注液 [mL] / Fill volume [mL]
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 非法 / Bad
END_VAR
VAR
    rVc : REAL;   // 正极孔隙容积 [cm3] / Cathode pore volume
    rVa : REAL;   // 负极孔隙容积 [cm3] / Anode pore volume
    rVs : REAL;   // 隔膜孔隙容积 [cm3] / Separator pore volume
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_UM2CM : REAL := 1.0E-4;   // µm→cm [-] / Micron to cm
    DL_EX_HI : REAL := 15.0;     // 过量上限 [%] / Excess upper limit [%]
END_VAR

// 段 1｜预置
FC_DL_LithiumElectrolyteFillCalc := -1.0;
rPoreVolCm3 := 0.0;
rFillG := 0.0;
rFillMl := 0.0;
nLevel := 0;
bBad := FALSE;
rVc := 0.0;
rVa := 0.0;
rVs := 0.0;

// 段 2｜非有限拦截
IF NOT (rCoatAreaCm2 > -DL_BIG AND rCoatAreaCm2 < DL_BIG)
   OR NOT (rCathThkUm > -DL_BIG AND rCathThkUm < DL_BIG)
   OR NOT (rAnodeThkUm > -DL_BIG AND rAnodeThkUm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rSepThkUm > -DL_BIG AND rSepThkUm < DL_BIG)
   OR NOT (rCathPorPct > -DL_BIG AND rCathPorPct < DL_BIG)
   OR NOT (rAnodePorPct > -DL_BIG AND rAnodePorPct < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rSepPorPct > -DL_BIG AND rSepPorPct < DL_BIG)
   OR NOT (rExcessPct > -DL_BIG AND rExcessPct < DL_BIG)
   OR NOT (rDensityGcm3 > -DL_BIG AND rDensityGcm3 < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rCoatAreaCm2 <= DL_EPS) OR (rCathThkUm <= 0.0) OR (rAnodeThkUm <= 0.0) THEN
    bBad := TRUE;   // 面积或涂层厚度为零，孔隙容积为零
    nLevel := 2;
    RETURN;
END_IF;
IF rSepThkUm < 0.0 THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rCathPorPct <= 0.0) OR (rCathPorPct > 100.0)
   OR (rAnodePorPct <= 0.0) OR (rAnodePorPct > 100.0)
   OR (rSepPorPct <= 0.0) OR (rSepPorPct > 100.0) THEN
    bBad := TRUE;   // 孔隙率越界，多为小数当百分比
    nLevel := 2;
    RETURN;
END_IF;
IF (rExcessPct < 0.0) OR (rExcessPct > 100.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rDensityGcm3 < 0.8) OR (rDensityGcm3 > 1.8) THEN
    bBad := TRUE;   // 电解液密度工程区间，越界即单位错
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜三层孔隙容积分别求和（不用平均孔隙率）
rVc := rCoatAreaCm2 * rCathThkUm * DL_UM2CM * (rCathPorPct / 100.0);
rVa := rCoatAreaCm2 * rAnodeThkUm * DL_UM2CM * (rAnodePorPct / 100.0);
rVs := rCoatAreaCm2 * rSepThkUm * DL_UM2CM * (rSepPorPct / 100.0);
rPoreVolCm3 := rVc + rVa + rVs;
IF rPoreVolCm3 <= DL_EPS THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 5｜注液质量与体积
rFillG := rPoreVolCm3 * (1.0 + rExcessPct / 100.0) * rDensityGcm3;
rFillMl := rPoreVolCm3 * (1.0 + rExcessPct / 100.0);

// 段 6｜过量系数提示（过量过大顶安全阀）
IF rExcessPct > DL_EX_HI THEN
    nLevel := 1;
END_IF;

FC_DL_LithiumElectrolyteFillCalc := rFillG;
END_FUNCTION
