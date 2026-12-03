(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvCellScreenPrintWetWeightCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏（电池片金属化 / 丝网印刷）
 * 功能 (Function)       : 丝网印刷栅线湿重与干重核算。湿重是丝网工序最直接的
 *                         过程控制量（称一片就知道，不必等 IV），但它不能直接
 *                         从"乳剂膜厚"读出来——浆料只通过网孔开口那部分转移，
 *                         而且转移后在刮刀离开时还有一部分被抽回。所以湿重
 *                         = 乳剂厚度 × 开口率 × 转移率 × 面积 × 浆料密度。
 *                         四个因子缺一个就量级错：漏开口率会高估 2~3 倍（开口率
 *                         通常 30~55%），漏转移率会再高估 1.3~1.7 倍。现场最常见
 *                         的做法是把这两个因子捏成一个"经验系数"塞进公式，那样
 *                         换了网版目数就失效——开口率随目数变，经验系数不随。
 *                         干重由湿重乘浆料固含得到，它才是与栅线高度、线宽、
 *                         银耗（成本主体）对应的量；单位从 mg/片折算成 mg/cm²
 *                         后可直接与目标比。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《晶体硅太阳电池制造技术》
 *                         丝网印刷与浆料转移章、网版开口率与乳剂厚度定义；
 *                         四因子显式拆分与干湿双口径为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 厚度 µm，开口率/转移率/固含 %，密度 g/cm³，面积 cm²，重量 mg。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rEmulsionUm     : REAL ｜ 网版乳剂（感光胶）厚度 µm
// [IN   ] rMeshOpenPct    : REAL ｜ 网孔开口率 %
// [IN   ] rTransferPct    : REAL ｜ 浆料转移率 %（实测，常 60~80）
// [IN   ] rPasteDensity   : REAL ｜ 浆料密度 g/cm³
// [IN   ] rPrintAreaCm2   : REAL ｜ 印刷图形面积 cm²
// [IN   ] rSolidsPct      : REAL ｜ 浆料固含量 %
// [IN   ] rTargetWetMg    : REAL ｜ 目标湿重 mg/片
// [OUT  ] rWetMg         : REAL ｜ 湿重 mg/片
// [OUT  ] rDryMg         : REAL ｜ 干重 mg/片
// [OUT  ] rWetMgPerCm2   : REAL ｜ 湿重面密度 mg/cm²
// [OUT  ] rDevPct        : REAL ｜ 相对目标偏差 %
// [OUT  ] nLevel         : INT  ｜ 0 合格 1 边缘 2 超差或入参非法
// [OUT  ] bBad           : BOOL ｜ 入参非法
// [RET  ] 湿重 mg/片     : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   湿体积 cm³ = 乳剂厚度 µm ×1e-4 × 开口率 × 转移率 × 面积 cm²
//   湿重 mg = 湿体积 × 浆料密度 × 1000；干重 mg = 湿重 × 固含/100
//   面密度 mg/cm² = 湿重/面积
// 调用示例 / usage:
//   rW := FC_DL_PvCellScreenPrintWetWeightCalc(rEmulsionUm := 18.0, rMeshOpenPct := 42.0,
//           rTransferPct := 72.0, rPasteDensity := 4.6, rPrintAreaCm2 := 88.0,
//           rSolidsPct := 88.0, rTargetWetMg := 88.0,
//           rWetMg => rWm, rDryMg => rDm, rWetMgPerCm2 => rWc, rDevPct => rDv,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每批称重；慢周期亦可）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  纯四则，无浮点特殊值依赖
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvCellScreenPrintWetWeightCalc : REAL
VAR_INPUT
    rEmulsionUm   : REAL;   // 乳剂厚度 [um] / Emulsion thickness [um]
    rMeshOpenPct  : REAL;   // 开口率 [%] / Mesh open area [%]
    rTransferPct  : REAL;   // 转移率 [%] / Paste transfer ratio [%]
    rPasteDensity : REAL;   // 浆料密度 [g/cm3] / Paste density [g/cm3]
    rPrintAreaCm2 : REAL;   // 印刷面积 [cm2] / Print area [cm2]
    rSolidsPct    : REAL;   // 固含量 [%] / Solids [%]
    rTargetWetMg  : REAL;   // 目标湿重 [mg] / Target wet weight [mg]
END_VAR
VAR_OUTPUT
    rWetMg       : REAL;   // 湿重 [mg] / Wet weight [mg]
    rDryMg       : REAL;   // 干重 [mg] / Dry weight [mg]
    rWetMgPerCm2 : REAL;   // 面密度 [mg/cm2] / Wet weight per area [mg/cm2]
    rDevPct      : REAL;   // 偏差 [%] / Deviation [%]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 非法 / Bad
END_VAR
VAR
    rVolCm3 : REAL;   // 湿体积 [cm3] / Wet volume [cm3]
    rThkCm  : REAL;   // 厚度 [cm] / Thickness [cm]
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_UM2CM : REAL := 1.0E-4;   // µm→cm 换算 [-] / Micron to cm
    DL_TOL_1 : REAL := 5.0;      // 一级偏差带 [%] / Level-1 band [%]
    DL_TOL_2 : REAL := 10.0;     // 二级偏差带 [%] / Level-2 band [%]
END_VAR

// 段 1｜预置
FC_DL_PvCellScreenPrintWetWeightCalc := -1.0;
rWetMg := 0.0;
rDryMg := 0.0;
rWetMgPerCm2 := 0.0;
rDevPct := 0.0;
nLevel := 0;
bBad := FALSE;
rVolCm3 := 0.0;
rThkCm := 0.0;

// 段 2｜非有限拦截
IF NOT (rEmulsionUm > -DL_BIG AND rEmulsionUm < DL_BIG)
   OR NOT (rMeshOpenPct > -DL_BIG AND rMeshOpenPct < DL_BIG)
   OR NOT (rTransferPct > -DL_BIG AND rTransferPct < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rPasteDensity > -DL_BIG AND rPasteDensity < DL_BIG)
   OR NOT (rPrintAreaCm2 > -DL_BIG AND rPrintAreaCm2 < DL_BIG)
   OR NOT (rSolidsPct > -DL_BIG AND rSolidsPct < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rTargetWetMg > -DL_BIG AND rTargetWetMg < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸（开口率、转移率、固含都在 (0,100]，密度取工程区间）
IF (rEmulsionUm <= 0.0) OR (rPrintAreaCm2 <= 0.0) OR (rTargetWetMg <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rMeshOpenPct <= 0.0) OR (rMeshOpenPct > 100.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rTransferPct <= 0.0) OR (rTransferPct > 100.0) THEN
    bBad := TRUE;   // 转移率 >100% 不可能，多为百分比与小数混用
    nLevel := 2;
    RETURN;
END_IF;
IF (rSolidsPct <= 0.0) OR (rSolidsPct > 100.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rPasteDensity < 2.0) OR (rPasteDensity > 8.0) THEN
    bBad := TRUE;   // 银浆密度多在 4~6 g/cm3，越界即单位错
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜湿体积（µm→cm 后乘面积得 cm³）
rThkCm := rEmulsionUm * DL_UM2CM;
rVolCm3 := rThkCm * (rMeshOpenPct / 100.0) * (rTransferPct / 100.0) * rPrintAreaCm2;

// 段 5｜湿重与干重
rWetMg := rVolCm3 * rPasteDensity * 1000.0;
rDryMg := rWetMg * rSolidsPct / 100.0;
rWetMgPerCm2 := rWetMg / rPrintAreaCm2;

// 段 6｜偏差判级
rDevPct := (rWetMg - rTargetWetMg) / rTargetWetMg * 100.0;
IF (rDevPct > DL_TOL_2) OR (rDevPct < -DL_TOL_2) THEN
    nLevel := 2;
ELSIF (rDevPct > DL_TOL_1) OR (rDevPct < -DL_TOL_1) THEN
    nLevel := 1;
END_IF;

FC_DL_PvCellScreenPrintWetWeightCalc := rWetMg;
END_FUNCTION
