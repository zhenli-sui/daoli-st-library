(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RefluxDutyCalc
 * 中文功能 (Summary)    : 回流冷凝负荷与汽相流量计算
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Algo ｜ 族 F3 精馏塔
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : kmol/h; kJ/kmol; kW = kJ/s，故需除以 3600 s/h
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_RefluxDutyCalc : REAL
VAR_INPUT
    fRefluxRatio : REAL := 0.0;   // 回流比 R [-] / reflux ratio
    fDistKmolH : REAL := 0.0;   // 塔顶采出量 D [kmol/h] / distillate rate [kmol/h]
    fLatentKjKmol : REAL := 0.0;   // 汽化潜热 [kJ/kmol] / latent heat [kJ/kmol]
END_VAR
VAR_OUTPUT
    fVapKmolH : REAL;   // 塔顶汽相量 V = (R+1)·D [kmol/h] / overhead vapour rate
    fDutyKw : REAL;   // 冷凝负荷 [kW] / condenser duty [kW]
    fDutyMw : REAL;   // 冷凝负荷 [MW] / condenser duty [MW]
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cOne : REAL := 1.0;   // 单位 1 / unity
    cSecPerHour : REAL := 3600.0;   // 1 h = 3600 s / seconds per hour
    cKwPerMw : REAL := 1000.0;   // 1 MW = 1000 kW / kilowatt per megawatt
    cEps : REAL := 1.0E-9;   // 判据下限 / floor
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fVapKmolH := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fDutyKw := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fDutyMw := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fRefluxRatio = fRefluxRatio) AND ((fRefluxRatio - fRefluxRatio) = 0.0) AND (fDistKmolH = fDistKmolH) AND ((fDistKmolH - fDistKmolH) = 0.0) AND (fLatentKjKmol = fLatentKjKmol) AND ((fLatentKjKmol - fLatentKjKmol) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fVapKmolH := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDutyKw := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDutyMw := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fRefluxRatio < 0.0) OR (fRefluxRatio > 50.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fVapKmolH := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDutyKw := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDutyMw := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fDistKmolH <= 0.0) OR (fDistKmolH > 100000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fVapKmolH := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDutyKw := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDutyMw := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fLatentKjKmol <= 0.0) OR (fLatentKjKmol > 100000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fVapKmolH := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDutyKw := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDutyMw := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fVapKmolH := (fRefluxRatio + cOne) * fDistKmolH;         // V = (R+1)·D [kmol/h] / overhead vapour
fDutyKw   := (fVapKmolH * fLatentKjKmol) / cSecPerHour;  // kmol/h × kJ/kmol ÷ 3600 = kJ/s = kW
fDutyMw   := fDutyKw / cKwPerMw;                          // kW ÷ 1000 = MW / kilowatt to megawatt

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fVapKmolH = fVapKmolH) AND ((fVapKmolH - fVapKmolH) = 0.0) AND (fDutyKw = fDutyKw) AND ((fDutyKw - fDutyKw) = 0.0) AND (fDutyMw = fDutyMw) AND ((fDutyMw - fDutyMw) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fVapKmolH := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDutyKw := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDutyMw := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_RefluxDutyCalc := fDutyKw;                            // 返回值 / return value
END_FUNCTION
