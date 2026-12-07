(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvCellSheetResistanceCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏（电池片湿法 / 扩散）
 * 功能 (Function)       : 扩散方阻的均值、片内均匀性与判级。方阻是扩散工序唯一
 *                         的关键过程量，它同时决定结深与表面浓度：方阻偏低（掺杂
 *                         过重）会增大 Auger 复合、短波响应变差；方阻偏高（掺杂
 *                         不足）则接触电阻上升、填充因子掉。工艺窗口通常只有
 *                         ±8%，所以"均值合格但片内不均"照样是废片——印刷栅线
 *                         处的接触在低方阻区、发射极钝化在高方阻区，同一片两头
 *                         吃亏。
 *                         均匀性严格讲要用（最大值−最小值）/（2×均值），这是
 *                         光伏行业惯例的"半极差"口径（half range），不是标准
 *                         差，也不是 CV。用 CV 会因五点样本太小而系统性偏小
 *                         （五点 CV 分母是均值，但样本标准差在小样本下偏窄），
 *                         报出去比客户复测好看，属于自欺。本件两个口径都出：
 *                         半极差给验收，CV 给趋势（趋势看相对波动，不受口径
 *                         绝对值影响）。
 *                         取样点固定五点（中心 + 四角内缩），点号与探针台坐标的
 *                         对应由调用方保证，本件不做空间插值。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《晶体硅太阳电池制造技术》
 *                         扩散章（方阻与结深关系）、SEMI PV 系列片内均匀性口径；
 *                         五点半极差与 CV 双口径为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；用 SQRT 标准内建。
 * 接口约定 (Contract)   : 方阻 Ω/sq，均匀性 %，温度与时间不参与本件。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rRs1..rRs5  : REAL ｜ 五点方阻 Ω/sq（中心 + 四角内缩）
// [IN   ] rTargetRs   : REAL ｜ 目标方阻 Ω/sq
// [IN   ] rUnifLimit  : REAL ｜ 片内均匀性限值 %（半极差口径）
// [OUT  ] rMeanRs     : REAL ｜ 均值 Ω/sq
// [OUT  ] rHalfRange  : REAL ｜ 半极差均匀性 %
// [OUT  ] rCvPct      : REAL ｜ 变异系数 %（趋势用）
// [OUT  ] rMinRs      : REAL ｜ 最小值
// [OUT  ] rMaxRs      : REAL ｜ 最大值
// [OUT  ] nLevel      : INT  ｜ 0 合格 1 均值或均匀性边缘 2 超差或入参非法
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] 均值 Ω/sq   : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   均值 = Σ/5；半极差 % = (max−min)/(2×均值)×100
//   CV % = √(Σ(x−均值)²/5)/均值×100（总体口径，五点样本不用 n−1）
// 调用示例 / usage:
//   rM := FC_DL_PvCellSheetResistanceCalc(rRs1 := 108.0, rRs2 := 112.0, rRs3 := 105.0,
//           rRs4 := 110.0, rRs5 := 115.0, rTargetRs := 110.0, rUnifLimit := 6.0,
//           rMeanRs => rMn, rHalfRange => rHr, rCvPct => rCv, rMinRs => rMi,
//           rMaxRs => rMx, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每批抽测；不参与周期扫描）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  SQRT 为标准内建；五点固定展开，未用数组形参
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvCellSheetResistanceCalc : REAL
VAR_INPUT
    rRs1       : REAL;   // 点 1 方阻 [ohm/sq] / Point 1 [ohm/sq]
    rRs2       : REAL;   // 点 2 方阻 [ohm/sq] / Point 2 [ohm/sq]
    rRs3       : REAL;   // 点 3 方阻 [ohm/sq] / Point 3 [ohm/sq]
    rRs4       : REAL;   // 点 4 方阻 [ohm/sq] / Point 4 [ohm/sq]
    rRs5       : REAL;   // 点 5 方阻 [ohm/sq] / Point 5 [ohm/sq]
    rTargetRs  : REAL;   // 目标方阻 [ohm/sq] / Target [ohm/sq]
    rUnifLimit : REAL;   // 均匀性限值 [%] / Uniformity limit [%]
END_VAR
VAR_OUTPUT
    rMeanRs    : REAL;   // 均值 [ohm/sq] / Mean [ohm/sq]
    rHalfRange : REAL;   // 半极差 [%] / Half-range uniformity [%]
    rCvPct     : REAL;   // 变异系数 [%] / Coefficient of variation [%]
    rMinRs     : REAL;   // 最小 [ohm/sq] / Minimum [ohm/sq]
    rMaxRs     : REAL;   // 最大 [ohm/sq] / Maximum [ohm/sq]
    nLevel     : INT;    // 等级 / Level
    bBad       : BOOL;   // 非法 / Bad
END_VAR
VAR
    rSum  : REAL;   // 和 [-] / Sum
    rVar  : REAL;   // 方差 [-^2] / Variance
    rD    : REAL;   // 偏差 [-] / Deviation
    rDevP : REAL;   // 均值偏差 [%] / Mean deviation [%]
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_N     : REAL := 5.0;      // 采样点数 [ea] / Sample count
    DL_M_TOL : REAL := 8.0;      // 均值容差 [%] / Mean tolerance [%]
    DL_U_NEAR: REAL := 0.8;      // 接近限值系数 [-] / Near-limit factor
END_VAR

// 段 1｜预置
FC_DL_PvCellSheetResistanceCalc := -1.0;
rMeanRs := 0.0;
rHalfRange := 0.0;
rCvPct := 0.0;
rMinRs := 0.0;
rMaxRs := 0.0;
nLevel := 0;
bBad := FALSE;
rSum := 0.0;
rVar := 0.0;
rD := 0.0;
rDevP := 0.0;

// 段 2｜非有限拦截（五点逐个过闸）
IF NOT (rRs1 > -DL_BIG AND rRs1 < DL_BIG)
   OR NOT (rRs2 > -DL_BIG AND rRs2 < DL_BIG)
   OR NOT (rRs3 > -DL_BIG AND rRs3 < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rRs4 > -DL_BIG AND rRs4 < DL_BIG)
   OR NOT (rRs5 > -DL_BIG AND rRs5 < DL_BIG)
   OR NOT (rTargetRs > -DL_BIG AND rTargetRs < DL_BIG)
   OR NOT (rUnifLimit > -DL_BIG AND rUnifLimit < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸：方阻必须为正（探针未接触会读到 0 或负）
IF (rRs1 <= 0.0) OR (rRs2 <= 0.0) OR (rRs3 <= 0.0) OR (rRs4 <= 0.0) OR (rRs5 <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rTargetRs <= 0.0) OR (rUnifLimit <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜极值与均值
rMinRs := rRs1;
rMaxRs := rRs1;
IF rRs2 < rMinRs THEN
    rMinRs := rRs2;
END_IF;
IF rRs2 > rMaxRs THEN
    rMaxRs := rRs2;
END_IF;
IF rRs3 < rMinRs THEN
    rMinRs := rRs3;
END_IF;
IF rRs3 > rMaxRs THEN
    rMaxRs := rRs3;
END_IF;
IF rRs4 < rMinRs THEN
    rMinRs := rRs4;
END_IF;
IF rRs4 > rMaxRs THEN
    rMaxRs := rRs4;
END_IF;
IF rRs5 < rMinRs THEN
    rMinRs := rRs5;
END_IF;
IF rRs5 > rMaxRs THEN
    rMaxRs := rRs5;
END_IF;
rSum := rRs1 + rRs2 + rRs3 + rRs4 + rRs5;
rMeanRs := rSum / DL_N;
IF rMeanRs <= DL_EPS THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 5｜半极差（行业验收口径）与 CV（趋势口径）
rHalfRange := (rMaxRs - rMinRs) / (2.0 * rMeanRs) * 100.0;
rD := rRs1 - rMeanRs;
rVar := rD * rD;
rD := rRs2 - rMeanRs;
rVar := rVar + rD * rD;
rD := rRs3 - rMeanRs;
rVar := rVar + rD * rD;
rD := rRs4 - rMeanRs;
rVar := rVar + rD * rD;
rD := rRs5 - rMeanRs;
rVar := rVar + rD * rD;
rVar := rVar / DL_N;
rCvPct := SQRT(rVar) / rMeanRs * 100.0;

// 段 6｜判级：均值偏差与均匀性分别比，取严
rDevP := (rMeanRs - rTargetRs) / rTargetRs * 100.0;
IF (rDevP > DL_M_TOL) OR (rDevP < -DL_M_TOL) THEN
    nLevel := 2;
ELSIF (rDevP > DL_M_TOL * DL_U_NEAR) OR (rDevP < -DL_M_TOL * DL_U_NEAR) THEN
    nLevel := 1;
END_IF;
IF rHalfRange > rUnifLimit THEN
    nLevel := 2;
ELSIF (rHalfRange > rUnifLimit * DL_U_NEAR) AND (nLevel < 1) THEN
    nLevel := 1;
END_IF;

FC_DL_PvCellSheetResistanceCalc := rMeanRs;
END_FUNCTION
