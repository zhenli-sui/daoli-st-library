(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FeedThermalCondCalc
 * 中文功能 (Summary)    : 进料热状况参数 q 及进料状态分类
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Algo ｜ 族 F3 精馏塔
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : kJ/kmol 焓; q 无量纲; q>1 过冷液, 0<q<1 两相, q<0 过热汽
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_FeedThermalCondCalc : REAL
VAR_INPUT
    fHfeed : REAL := 0.0;   // 进料焓 [kJ/kmol] / feed enthalpy [kJ/kmol]
    fHvap : REAL := 0.0;   // 饱和蒸汽焓 [kJ/kmol] / saturated vapour enthalpy [kJ/kmol]
    fHliq : REAL := 0.0;   // 饱和液体焓 [kJ/kmol] / saturated liquid enthalpy [kJ/kmol]
END_VAR
VAR_OUTPUT
    fQ : REAL;   // 进料热状况参数 q [-] / feed thermal condition q
    fVapFrac : REAL;   // 进料汽化分率 1-q [-] / feed vapour fraction
    nClass : INT;   // 状态分类码 1..4，0 表示未判定 / class code
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cOne : REAL := 1.0;   // 单位 1 / unity
    cEps : REAL := 1.0E-9;   // 除零判据下限 / divide-by-zero floor
    cQMax : REAL := 10.0;   // q 可表上限 / q representable ceiling
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    fDen : REAL := 0.0;   // 分母 = 汽化潜热 [kJ/kmol] / latent heat denominator
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fQ := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fVapFrac := 0.0;                                 // 实值出口安全预置 / real output safe preset
    nClass := 0;                                     // 计数出口清零 / counter output zeroed
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fHfeed = fHfeed) AND ((fHfeed - fHfeed) = 0.0) AND (fHvap = fHvap) AND ((fHvap - fHvap) = 0.0) AND (fHliq = fHliq) AND ((fHliq - fHliq) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fQ := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fVapFrac := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    nClass := 0;                                     // 计数出口改写安全值 / counter output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fHvap <= fHliq) OR (fHvap > 1000000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fQ := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fVapFrac := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    nClass := 0;                                     // 计数出口改写安全值 / counter output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fHfeed < -1000000.0) OR (fHfeed > 1000000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fQ := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fVapFrac := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    nClass := 0;                                     // 计数出口改写安全值 / counter output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fDen := fHvap - fHliq;                          // 汽化潜热，须判正 / latent heat must be positive
fQ   := (fHvap - fHfeed) / fDen;                 // q = (Hv - Hf)/(Hv - Hl) / thermal condition
fVapFrac := cOne - fQ;                           // 汽化分率 / vapour fraction
IF fQ > cOne THEN
    nClass := 1;                                 // 过冷液体 / subcooled liquid
ELSIF (fQ > 0.0) AND (fQ <= cOne) THEN
    nClass := 2;                                 // 两相进料 / two-phase feed
ELSIF ABS(fQ) <= cEps THEN
    nClass := 3;                                 // 饱和液体 / saturated liquid
ELSE
    nClass := 4;                                 // 过热蒸汽 / superheated vapour
END_IF

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fQ = fQ) AND ((fQ - fQ) = 0.0) AND (fVapFrac = fVapFrac) AND ((fVapFrac - fVapFrac) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fQ := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fVapFrac := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    nClass := 0;                                     // 计数出口改写安全值 / counter output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_FeedThermalCondCalc := fQ;                            // 返回值 / return value
END_FUNCTION
