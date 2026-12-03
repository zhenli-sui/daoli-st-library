(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrayMurphreeEffCalc
 * 中文功能 (Summary)    : 塔板 Murphree 气相效率
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Algo ｜ 族 F3 精馏塔
 * 复杂度   (Complexity) : C2 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : 摩尔分数无量纲; 效率无量纲，正常落在 (0, 1]
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_TrayMurphreeEffCalc : REAL
VAR_INPUT
    fYn : REAL := 0.0;   // 本板上升汽相摩尔分数 [-] / vapour leaving tray n
    fYnp1 : REAL := 0.0;   // 下板上升汽相摩尔分数 [-] / vapour entering tray n
    fXn : REAL := 0.0;   // 本板液相摩尔分数 [-] / liquid on tray n
    fAlpha : REAL := 0.0;   // 相对挥发度 [-] / relative volatility
END_VAR
VAR_OUTPUT
    fEff : REAL;   // Murphree 气相效率 [-] / Murphree vapour efficiency
    fEffPct : REAL;   // 效率百分数 [%] / efficiency percent
    fYstar : REAL;   // 与液相平衡的汽相分数 [-] / equilibrium vapour fraction
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cOne : REAL := 1.0;   // 单位 1 / unity
    cEps : REAL := 1.0E-9;   // 除零判据下限 / divide-by-zero floor
    cAlphaMin : REAL := 1.0001;   // 挥发度须大于 1 / volatility must exceed unity
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    fDen : REAL := 0.0;   // 分母 = y* - y(n+1) [-] / denominator
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fEff := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fEffPct := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fYstar := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fYn = fYn) AND ((fYn - fYn) = 0.0) AND (fYnp1 = fYnp1) AND ((fYnp1 - fYnp1) = 0.0) AND (fXn = fXn) AND ((fXn - fXn) = 0.0) AND (fAlpha = fAlpha) AND ((fAlpha - fAlpha) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fEff := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fEffPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fYstar := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fYn <= 0.0) OR (fYn >= cOne) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fEff := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fEffPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fYstar := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fYnp1 < 0.0) OR (fYnp1 >= fYn) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fEff := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fEffPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fYstar := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fXn <= 0.0) OR (fXn >= cOne) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fEff := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fEffPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fYstar := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fAlpha <= cAlphaMin) OR (fAlpha > 100.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fEff := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fEffPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fYstar := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fYstar := (fAlpha * fXn) / (cOne + ((fAlpha - cOne) * fXn));   // 平衡汽相分数 / equilibrium vapour
fDen := fYstar - fYnp1;                          // 分母，须判正 / denominator must be positive
IF fDen <= cEps THEN
    fEff := 0.0;                                 // 分母过小：效率置 0 并记录域告警 / degenerate denominator
    uCause := cDom;                              // 记录域告警 / record domain warning
ELSE
    fEff := (fYn - fYnp1) / fDen;                // Murphree 气相效率 / vapour efficiency
END_IF
IF fEff > cOne THEN
    fEff := cOne;                                // 效率上限钳位 / efficiency ceiling
END_IF
fEffPct := fEff * 100.0;                         // 转百分数 / to percent

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fEff = fEff) AND ((fEff - fEff) = 0.0) AND (fEffPct = fEffPct) AND ((fEffPct - fEffPct) = 0.0) AND (fYstar = fYstar) AND ((fYstar - fYstar) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fEff := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fEffPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fYstar := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_TrayMurphreeEffCalc := fEff;                            // 返回值 / return value
END_FUNCTION
