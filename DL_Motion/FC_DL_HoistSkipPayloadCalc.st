(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HoistSkipPayloadCalc
 * 中文功能 (Summary)    : 箕斗有效载荷扣除绳重与钩重的净载计算
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Motion ｜ 族 F5 提升机
 * 复杂度   (Complexity) : C2 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : kg 千克; m 米; 绳线密度 kg/m; 净载 = 额定 - 绳重 - 钩重
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_HoistSkipPayloadCalc : REAL
VAR_INPUT
    fRatedKg : REAL := 0.0;   // 额定载荷 [kg] / rated payload [kg]
    fRopeLenM : REAL := 0.0;   // 悬垂绳长 [m] / suspended rope length [m]
    fRopeKgM : REAL := 0.0;   // 钢丝绳线密度 [kg/m] / rope linear density [kg/m]
    fHookKg : REAL := 0.0;   // 吊钩自重 [kg] / hook dead weight [kg]
END_VAR
VAR_OUTPUT
    fRopeKg : REAL;   // 绳总重 [kg] / total rope weight [kg]
    fNetKg : REAL;   // 净有效载荷 [kg] / net payload [kg]
    fUtilPct : REAL;   // 载荷利用率 [%] / payload utilisation [%]
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cHundred : REAL := 100.0;   // 百分比基准 / percent base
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
    fRopeKg := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fNetKg := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fUtilPct := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fRatedKg = fRatedKg) AND ((fRatedKg - fRatedKg) = 0.0) AND (fRopeLenM = fRopeLenM) AND ((fRopeLenM - fRopeLenM) = 0.0) AND (fRopeKgM = fRopeKgM) AND ((fRopeKgM - fRopeKgM) = 0.0) AND (fHookKg = fHookKg) AND ((fHookKg - fHookKg) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fRopeKg := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fNetKg := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fUtilPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fRatedKg <= 0.0) OR (fRatedKg > 1000000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fRopeKg := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fNetKg := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fUtilPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fRopeLenM < 0.0) OR (fRopeLenM > 10000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fRopeKg := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fNetKg := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fUtilPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fRopeKgM < 0.0) OR (fRopeKgM > 200.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fRopeKg := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fNetKg := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fUtilPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fHookKg < 0.0) OR (fHookKg >= fRatedKg) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fRopeKg := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fNetKg := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fUtilPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fRopeKg := fRopeLenM * fRopeKgM;                // 绳长乘线密度得绳重 [kg] / rope length times density
fNetKg  := fRatedKg - fRopeKg - fHookKg;         // 额定减绳重减钩重 [kg] / rated less rope and hook
IF fNetKg < 0.0 THEN
    fNetKg := 0.0;                               // 负净载归零，物理下界 / physical lower bound
END_IF
fUtilPct := (fNetKg / fRatedKg) * cHundred;      // 分母已判正 / denominator proven positive

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fRopeKg = fRopeKg) AND ((fRopeKg - fRopeKg) = 0.0) AND (fNetKg = fNetKg) AND ((fNetKg - fNetKg) = 0.0) AND (fUtilPct = fUtilPct) AND ((fUtilPct - fUtilPct) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fRopeKg := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fNetKg := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fUtilPct := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_HoistSkipPayloadCalc := fNetKg;                            // 返回值 / return value
END_FUNCTION
