(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FloodingVelocityCalc
 * 中文功能 (Summary)    : Souders-Brown 液泛气速与设计气速
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Algo ｜ 族 F3 精馏塔
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : kg/m³ 密度; m/s 气速; 载荷因子 K 单位 m/s
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_FloodingVelocityCalc : REAL
VAR_INPUT
    fK : REAL := 0.0;   // 载荷因子 [m/s] / capacity factor [m/s]
    fRhoL : REAL := 0.0;   // 液相密度 [kg/m³] / liquid density [kg/m³]
    fRhoV : REAL := 0.0;   // 汽相密度 [kg/m³] / vapour density [kg/m³]
END_VAR
VAR_OUTPUT
    fUflood : REAL;   // 液泛气速 [m/s] / flooding velocity [m/s]
    fUdesign : REAL;   // 设计气速「80% 液泛」[m/s] / design velocity at 80 percent [m/s]
    fRhoRatio : REAL;   // 密度比 (ρL-ρV)/ρV [-] / density ratio
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cEps : REAL := 1.0E-9;   // 除零判据下限 / divide-by-zero floor
    cDesignFrac : REAL := 0.8;   // 设计气速取液泛 80% / design fraction of flooding
    cTwo : REAL := 2.0;   // 开方保护系数 / sqrt guard factor
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fUflood := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fUdesign := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fRhoRatio := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fK = fK) AND ((fK - fK) = 0.0) AND (fRhoL = fRhoL) AND ((fRhoL - fRhoL) = 0.0) AND (fRhoV = fRhoV) AND ((fRhoV - fRhoV) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fUflood := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fUdesign := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRhoRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fK <= 0.0) OR (fK > 5.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fUflood := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fUdesign := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRhoRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fRhoL <= 0.0) OR (fRhoL > 20000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fUflood := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fUdesign := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRhoRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fRhoV <= 0.0) OR (fRhoV > 2000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fUflood := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fUdesign := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRhoRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fRhoL <= fRhoV) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fUflood := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fUdesign := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRhoRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fRhoRatio := (fRhoL - fRhoV) / fRhoV;           // 密度比无量纲 / density ratio dimensionless
fUflood   := fK * SQRT(fRhoRatio);               // Souders-Brown：u = K·√(Δρ/ρV) [m/s]
fUdesign  := fUflood * cDesignFrac;              // 设计气速取液泛 80% / 80 percent of flooding

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fUflood = fUflood) AND ((fUflood - fUflood) = 0.0) AND (fUdesign = fUdesign) AND ((fUdesign - fUdesign) = 0.0) AND (fRhoRatio = fRhoRatio) AND ((fRhoRatio - fRhoRatio) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fUflood := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fUdesign := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRhoRatio := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_FloodingVelocityCalc := fUflood;                            // 返回值 / return value
END_FUNCTION
