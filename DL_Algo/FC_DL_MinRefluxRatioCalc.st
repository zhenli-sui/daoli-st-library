(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MinRefluxRatioCalc
 * 中文功能 (Summary)    : 二元精馏 Underwood 最小回流比与操作回流比
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Algo ｜ 族 F3 精馏塔
 * 复杂度   (Complexity) : C2 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : 摩尔分数无量纲; 挥发度无量纲; 回流比无量纲; 操作回流比取 1.3 倍最小
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_MinRefluxRatioCalc : REAL
VAR_INPUT
    fXdist : REAL := 0.0;   // 塔顶轻组分摩尔分数 [-] / distillate light mole fraction
    fXfeed : REAL := 0.0;   // 进料轻组分摩尔分数 [-] / feed light mole fraction
    fAlpha : REAL := 0.0;   // 相对挥发度 [-] / relative volatility
END_VAR
VAR_OUTPUT
    fRmin : REAL;   // 最小回流比 [-] / minimum reflux ratio
    fRoper : REAL;   // 操作回流比 [-] / operating reflux ratio
    fTermA : REAL;   // Underwood 式首项 [-] / first Underwood term
    fTermB : REAL;   // Underwood 式次项 [-] / second Underwood term
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cEps : REAL := 1.0E-9;   // 除零判据下限 / divide-by-zero floor
    cOne : REAL := 1.0;   // 单位 1 / unity
    cRFactor : REAL := 1.3;   // 操作回流比倍数 / operating reflux multiplier
    cAlphaMin : REAL := 1.0001;   // 挥发度须大于 1 / volatility must exceed unity
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fRmin := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fRoper := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fTermA := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fTermB := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fXdist = fXdist) AND ((fXdist - fXdist) = 0.0) AND (fXfeed = fXfeed) AND ((fXfeed - fXfeed) = 0.0) AND (fAlpha = fAlpha) AND ((fAlpha - fAlpha) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fRmin := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRoper := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTermA := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTermB := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fXdist <= 0.0) OR (fXdist >= cOne) OR (fXdist <= fXfeed) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fRmin := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRoper := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTermA := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTermB := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fXfeed <= 0.0) OR (fXfeed >= cOne) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fRmin := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRoper := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTermA := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTermB := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fAlpha <= cAlphaMin) OR (fAlpha > 100.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fRmin := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRoper := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTermA := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTermB := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fTermA := fXdist / fXfeed;                      // xD / xF / ratio of mole fractions
fTermB := (fAlpha * (cOne - fXdist)) / (cOne - fXfeed);   // α(1-xD)/(1-xF)
fRmin  := (fTermA - fTermB) / (fAlpha - cOne);   // Rmin = (A - B)/(α - 1) / Underwood binary form
IF fRmin < 0.0 THEN
    fRmin := 0.0;                                // 负值归零，物理下界 / physical lower bound
END_IF
fRoper := fRmin * cRFactor;                      // 操作回流比 = 1.3 Rmin / operating reflux

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fRmin = fRmin) AND ((fRmin - fRmin) = 0.0) AND (fRoper = fRoper) AND ((fRoper - fRoper) = 0.0) AND (fTermA = fTermA) AND ((fTermA - fTermA) = 0.0) AND (fTermB = fTermB) AND ((fTermB - fTermB) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fRmin := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRoper := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTermA := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTermB := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_MinRefluxRatioCalc := fRmin;                            // 返回值 / return value
END_FUNCTION
