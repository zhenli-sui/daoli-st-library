(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BearingFaultFreqCalc
 * 中文功能 (Summary)    : 滚动轴承四类特征频率计算
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Algo ｜ 族 F1 旋转机械振动
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : Hz 次每秒; 直径同取 mm 相除成无量纲; 接触角以度输入按 π/180 转弧度
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_BearingFaultFreqCalc : REAL
VAR_INPUT
    fShaftHz : REAL := 0.0;   // 轴转频 [Hz] / shaft frequency [Hz]
    fNb : REAL := 0.0;   // 滚动体个数 [pcs] / number of rolling elements
    fBallMm : REAL := 0.0;   // 滚动体直径 [mm] / rolling element diameter [mm]
    fPitchMm : REAL := 0.0;   // 节圆直径 [mm] / pitch diameter [mm]
    fAngleDeg : REAL := 0.0;   // 接触角 [deg] / contact angle [deg]
END_VAR
VAR_OUTPUT
    fBpfoHz : REAL;   // 外圈通过频率 [Hz] / ball pass frequency outer [Hz]
    fBpfiHz : REAL;   // 内圈通过频率 [Hz] / ball pass frequency inner [Hz]
    fFtfHz : REAL;   // 保持架频率 [Hz] / fundamental train frequency [Hz]
    fBsfHz : REAL;   // 滚动体自转频率 [Hz] / ball spin frequency [Hz]
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cPi : REAL := 3.14159265;   // 圆周率 π / pi
    cDegRad : REAL := 57.2957795;   // 1 rad = 57.2957795 deg / degree-radian conversion
    cNbMin : REAL := 3.0;   // 滚动体个数下限 / minimum rolling element count
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    fRatio : REAL := 0.0;   // 滚动体/节圆直径比 [-] / diameter ratio
    fCos : REAL := 0.0;   // 接触角余弦 [-] / cosine of contact angle
    fHalf : REAL := 0.0;   // 滚动体数之半 [-] / half the element count
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fBpfoHz := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fBpfiHz := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fFtfHz := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fBsfHz := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fShaftHz = fShaftHz) AND ((fShaftHz - fShaftHz) = 0.0) AND (fNb = fNb) AND ((fNb - fNb) = 0.0) AND (fBallMm = fBallMm) AND ((fBallMm - fBallMm) = 0.0) AND (fPitchMm = fPitchMm) AND ((fPitchMm - fPitchMm) = 0.0) AND (fAngleDeg = fAngleDeg) AND ((fAngleDeg - fAngleDeg) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fBpfoHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fBpfiHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fFtfHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fBsfHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fShaftHz <= 0.0) OR (fShaftHz > 1000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fBpfoHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fBpfiHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fFtfHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fBsfHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fNb < cNbMin) OR (fNb > 100.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fBpfoHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fBpfiHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fFtfHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fBsfHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fBallMm <= 0.0) OR (fPitchMm <= 0.0) OR (fBallMm >= fPitchMm) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fBpfoHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fBpfiHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fFtfHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fBsfHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fAngleDeg < 0.0) OR (fAngleDeg > 90.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fBpfoHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fBpfiHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fFtfHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fBsfHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fRatio := fBallMm / fPitchMm;                    // 直径比，mm 相除成无量纲 / mm over mm is dimensionless
fCos   := COS(fAngleDeg / cDegRad);              // 度转弧度后取余弦 / degrees to radians then cosine
fHalf  := fNb / 2.0;                             // 滚动体数之半 / half element count
fBpfoHz := fHalf * fShaftHz * (1.0 - (fRatio * fCos));                  // 外圈特征
fBpfiHz := fHalf * fShaftHz * (1.0 + (fRatio * fCos));                  // 内圈特征
fFtfHz  := 0.5 * fShaftHz * (1.0 - (fRatio * fCos));                    // 保持架特征
fBsfHz  := (fPitchMm / (2.0 * fBallMm)) * fShaftHz * (1.0 - (fRatio * fRatio * fCos * fCos)); // 滚动体自转

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fBpfoHz = fBpfoHz) AND ((fBpfoHz - fBpfoHz) = 0.0) AND (fBpfiHz = fBpfiHz) AND ((fBpfiHz - fBpfiHz) = 0.0) AND (fFtfHz = fFtfHz) AND ((fFtfHz - fFtfHz) = 0.0) AND (fBsfHz = fBsfHz) AND ((fBsfHz - fBsfHz) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fBpfoHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fBpfiHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fFtfHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fBsfHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_BearingFaultFreqCalc := fBpfoHz;                            // 返回值 / return value
END_FUNCTION
