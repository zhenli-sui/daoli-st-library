(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RelativeVolatilityCalc
 * 中文功能 (Summary)    : 由汽液两相摩尔分数求相对挥发度
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Algo ｜ 族 F3 精馏塔
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : 摩尔分数无量纲; 挥发度无量纲，须大于 1 才有分离意义
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_RelativeVolatilityCalc : REAL
VAR_INPUT
    fYvap : REAL := 0.0;   // 汽相轻组分摩尔分数 [-] / vapour light mole fraction
    fXliq : REAL := 0.0;   // 液相轻组分摩尔分数 [-] / liquid light mole fraction
END_VAR
VAR_OUTPUT
    fAlpha : REAL;   // 相对挥发度 [-] / relative volatility
    fAlphaLn : REAL;   // 挥发度自然对数 [-] / natural log of volatility
    fSepFactor : REAL;   // 分离因子 = α - 1 [-] / separation factor
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cOne : REAL := 1.0;   // 单位 1 / unity
    cEps : REAL := 1.0E-9;   // 除零判据下限 / divide-by-zero floor
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fAlpha := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fAlphaLn := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fSepFactor := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fYvap = fYvap) AND ((fYvap - fYvap) = 0.0) AND (fXliq = fXliq) AND ((fXliq - fXliq) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fAlpha := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fAlphaLn := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSepFactor := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fYvap <= 0.0) OR (fYvap >= cOne) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fAlpha := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fAlphaLn := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSepFactor := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fXliq <= 0.0) OR (fXliq >= cOne) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fAlpha := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fAlphaLn := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSepFactor := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fAlpha   := (fYvap / (cOne - fYvap)) / (fXliq / (cOne - fXliq));   // 汽液分配比之比 / ratio of distribution ratios
fAlphaLn := LN(fAlpha);                          // 自然对数，α > 0 由域闸保证 / ln of positive alpha
fSepFactor := fAlpha - cOne;                     // 分离因子 [-] / separation factor

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fAlpha = fAlpha) AND ((fAlpha - fAlpha) = 0.0) AND (fAlphaLn = fAlphaLn) AND ((fAlphaLn - fAlphaLn) = 0.0) AND (fSepFactor = fSepFactor) AND ((fSepFactor - fSepFactor) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fAlpha := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fAlphaLn := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fSepFactor := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_RelativeVolatilityCalc := fAlpha;                            // 返回值 / return value
END_FUNCTION
