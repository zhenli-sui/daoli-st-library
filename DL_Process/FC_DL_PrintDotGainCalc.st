(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintDotGainCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·印刷（网点扩大）
 * 功能 (Function)       : 网点扩大（Dot Gain）核算。用 Murray-Davies 公式把反射密度换算成
 *                         实际网点面积率：a = (1 − 10^−(D−D0)) / (1 − 10^−Ds)，其中 D 为
 *                         该网点处的实地密度、D0 为纸白密度、Ds 为实地密度。扩大值 = 实际
 *                         面积率 − 标称面积率。50% 处扩大最敏感，故以 50% 网点为主判点。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 12647-2 网点扩大限值（50% 处
 *                         胶印 14±4%）与 Murray-Davies 密度-面积公式；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；EXPT 为标准函数。
 * 接口约定 (Contract)   : 密度为无因次反射密度；面积率与标称率均为百分数。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rDensity    : REAL ｜ 该网点处实测密度
// [IN   ] rPaperDens  : REAL ｜ 纸白密度（未印处）
// [IN   ] rSolidDens  : REAL ｜ 实地密度
// [IN   ] rNominalPct : REAL ｜ 标称网点面积率 %
// [IN   ] rGainTolPct : REAL ｜ 允许扩大 %
// [OUT  ] rAreaPct    : REAL ｜ 实际面积率 %
// [OUT  ] rGainPct    : REAL ｜ 网点扩大 %
// [OUT  ] nLevel      : INT  ｜ 0 正常 1 预警 2 超限
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] 网点扩大 %  : REAL
// 计算口径 / formula: a = (1−10^−(D−D0))/(1−10^−Ds)；gain = a·100 − nominal
// 调用示例 / usage:
//   rG := FC_DL_PrintDotGainCalc(rDensity := 0.62, rPaperDens := 0.05,
//   rSolidDens := 1.45, rNominalPct := 50.0, rGainTolPct := 4.0,
//   rAreaPct => rA, rGainPct => rG, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  事件触发（每张/每批测一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；EXPT(10, x) 为实数幂，指数为负值合法
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PrintDotGainCalc : REAL
VAR_INPUT
    rDensity    : REAL;   // 实测密度 [-] / Measured density [-]
    rPaperDens  : REAL;   // 纸白密度 [-] / Paper density [-]
    rSolidDens  : REAL;   // 实地密度 [-] / Solid density [-]
    rNominalPct : REAL;   // 标称面积率 [%] / Nominal dot area [%]
    rGainTolPct : REAL;   // 允许扩大 [%] / Allowed gain [%]
END_VAR
VAR_OUTPUT
    rAreaPct    : REAL;   // 实际面积率 [%] / Actual dot area [%]
    rGainPct    : REAL;   // 扩大值 [%] / Dot gain [%]
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rNum  : REAL;         // 分子 1−10^−(D−D0) [-] / Numerator
    rDen  : REAL;         // 分母 1−10^−Ds [-] / Denominator
    rArea : REAL;         // 面积率 0~1 [-] / Area fraction
    rAbs  : REAL;         // 扩大绝对值 [%] / Absolute gain [%]
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
END_VAR

FC_DL_PrintDotGainCalc := 0.0;
rAreaPct := 0.0;
rGainPct := 0.0;
nLevel := 0;
bBad := FALSE;

IF NOT (rDensity > -DL_BIG AND rDensity < DL_BIG)
   OR NOT (rPaperDens > -DL_BIG AND rPaperDens < DL_BIG)
   OR NOT (rSolidDens > -DL_BIG AND rSolidDens < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rNominalPct <= 0.0) OR (rNominalPct >= 100.0) OR (rGainTolPct <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
// 实地密度必须明显高于纸白，否则分母趋零、面积率发散
IF (rSolidDens - rPaperDens) < 0.3 THEN
    bBad := TRUE;
    RETURN;
END_IF;
// 网点处密度不可能低于纸白（低于即测量错），也不应高于实地
IF rDensity < rPaperDens THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rDensity > rSolidDens THEN
    bBad := TRUE;
    RETURN;
END_IF;

rNum := 1.0 - EXPT(10.0, 0.0 - (rDensity - rPaperDens));
rDen := 1.0 - EXPT(10.0, 0.0 - (rSolidDens - rPaperDens));
IF rDen <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;

rArea := rNum / rDen;
// 数值噪声可能把面积率推出 0~1，钳边界（不置错，属正常量化误差）
IF rArea < 0.0 THEN
    rArea := 0.0;
ELSIF rArea > 1.0 THEN
    rArea := 1.0;
END_IF;

rAreaPct := rArea * 100.0;
rGainPct := rAreaPct - rNominalPct;
rAbs := rGainPct;
IF rAbs < 0.0 THEN
    rAbs := -rAbs;
END_IF;

IF rAbs >= 2.0 * rGainTolPct THEN
    nLevel := 2;
ELSIF rAbs >= rGainTolPct THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_PrintDotGainCalc := rGainPct;
END_FUNCTION
