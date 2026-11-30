(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrayPressureDropCalc
 * 中文功能 (Summary)    : 塔板干板与液层压降及总压降换算
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Algo ｜ 族 F3 精馏塔
 * 复杂度   (Complexity) : C2 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : Pa 帕斯卡; kPa = 1000 Pa; 1 bar = 100 kPa = 100000 Pa; 1 mm 液柱按 ρ·g·h
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_TrayPressureDropCalc : REAL
VAR_INPUT
    fK : REAL := 0.0;   // 干板阻力系数 [-] / dry tray resistance coefficient
    fRhoV : REAL := 0.0;   // 汽相密度 [kg/m³] / vapour density [kg/m³]
    fUholeMps : REAL := 0.0;   // 筛孔气速 [m/s] / hole velocity [m/s]
    fHliqMm : REAL := 0.0;   // 板上清液层高度 [mm] / clear liquid height [mm]
    fRhoL : REAL := 0.0;   // 液相密度 [kg/m³] / liquid density [kg/m³]
END_VAR
VAR_OUTPUT
    fDpDryPa : REAL;   // 干板压降 [Pa] / dry tray pressure drop [Pa]
    fDpLiqPa : REAL;   // 液层压降 [Pa] / liquid head pressure drop [Pa]
    fDpTotPa : REAL;   // 总压降 [Pa] / total pressure drop [Pa]
    fDpTotKpa : REAL;   // 总压降 [kPa] / total drop in kPa
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cG : REAL := 9.80665;   // 重力加速度 [m/s²] / gravitational acceleration
    cMmToM : REAL := 0.001;   // 1 mm = 0.001 m / millimetre to metre
    cPaPerKpa : REAL := 1000.0;   // 1 kPa = 1000 Pa / pascal per kilopascal
    cHalf : REAL := 0.5;   // 动压系数 1/2 / dynamic pressure factor
    cEps : REAL := 1.0E-9;   // 判据下限 / floor
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    fHliqM : REAL := 0.0;   // 液层高度 [m] / clear liquid height [m]
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fDpDryPa := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fDpLiqPa := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fDpTotPa := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fDpTotKpa := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fK = fK) AND ((fK - fK) = 0.0) AND (fRhoV = fRhoV) AND ((fRhoV - fRhoV) = 0.0) AND (fUholeMps = fUholeMps) AND ((fUholeMps - fUholeMps) = 0.0) AND (fHliqMm = fHliqMm) AND ((fHliqMm - fHliqMm) = 0.0) AND (fRhoL = fRhoL) AND ((fRhoL - fRhoL) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fDpDryPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpLiqPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpTotPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpTotKpa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fK < 0.0) OR (fK > 100.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fDpDryPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpLiqPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpTotPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpTotKpa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fRhoV <= 0.0) OR (fRhoV > 2000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fDpDryPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpLiqPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpTotPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpTotKpa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fUholeMps < 0.0) OR (fUholeMps > 100.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fDpDryPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpLiqPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpTotPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpTotKpa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fHliqMm < 0.0) OR (fHliqMm > 500.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fDpDryPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpLiqPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpTotPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpTotKpa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fRhoL <= 0.0) OR (fRhoL > 20000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fDpDryPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpLiqPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpTotPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpTotKpa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fDpDryPa := cHalf * fK * fRhoV * fUholeMps * fUholeMps;   // 干板动压降 [Pa] / dry drop from dynamic head
fHliqM   := fHliqMm * cMmToM;                    // mm 乘 0.001 得 m / millimetre to metre
fDpLiqPa := fHliqM * fRhoL * cG;                 // ρgh 得 Pa / hydrostatic head in pascal
fDpTotPa := fDpDryPa + fDpLiqPa;                 // 两项同为 Pa 相加 / both terms in pascal
fDpTotKpa := fDpTotPa / cPaPerKpa;               // 1000 Pa = 1 kPa / pascal to kilopascal

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fDpDryPa = fDpDryPa) AND ((fDpDryPa - fDpDryPa) = 0.0) AND (fDpLiqPa = fDpLiqPa) AND ((fDpLiqPa - fDpLiqPa) = 0.0) AND (fDpTotPa = fDpTotPa) AND ((fDpTotPa - fDpTotPa) = 0.0) AND (fDpTotKpa = fDpTotKpa) AND ((fDpTotKpa - fDpTotKpa) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fDpDryPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpLiqPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpTotPa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDpTotKpa := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_TrayPressureDropCalc := fDpTotPa;                            // 返回值 / return value
END_FUNCTION
