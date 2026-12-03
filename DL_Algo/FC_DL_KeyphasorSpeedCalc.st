(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KeyphasorSpeedCalc
 * 中文功能 (Summary)    : 由键相脉冲周期换算转速
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Algo ｜ 族 F1 旋转机械振动
 * 复杂度   (Complexity) : C2 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : µs 微秒，1 s = 1 000 000 µs; rpm 转每分钟
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_KeyphasorSpeedCalc : REAL
VAR_INPUT
    fPulseUs : REAL := 0.0;   // 相邻键相脉冲间隔 [µs] / keyphasor pulse interval [µs]
    fPulsesRev : REAL := 1.0;   // 每转脉冲数 [pcs/rev] / pulses per revolution
END_VAR
VAR_OUTPUT
    fSpeedRpm : REAL;   // 换算转速 [rpm] / derived speed [rpm]
    fRevHz : REAL;   // 转频 [Hz] / revolution frequency [Hz]
    fRevUs : REAL;   // 每转周期 [µs] / period per revolution [µs]
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cUsPerSec : REAL := 1000000.0;   // 1 s = 1 000 000 µs / µs per second
    cSecPerMin : REAL := 60.0;   // 1 min = 60 s / seconds per minute
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fSpeedRpm := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fRevHz := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fRevUs := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fPulseUs = fPulseUs) AND ((fPulseUs - fPulseUs) = 0.0) AND (fPulsesRev = fPulsesRev) AND ((fPulsesRev - fPulsesRev) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fSpeedRpm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRevHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRevUs := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fPulseUs <= 0.0) OR (fPulseUs > 1000000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fSpeedRpm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRevHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRevUs := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fPulsesRev < 1.0) OR (fPulsesRev > 10000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fSpeedRpm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRevHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRevUs := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fRevUs    := fPulseUs * fPulsesRev;              // 每转周期 = 脉冲间隔 × 每转脉冲数 [µs]
fRevHz    := cUsPerSec / fRevUs;                 // 1e6 µs/s ÷ 周期 µs = Hz / Hz from µs period
fSpeedRpm := fRevHz * cSecPerMin;                // Hz × 60 = rpm / Hz to rpm

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fSpeedRpm = fSpeedRpm) AND ((fSpeedRpm - fSpeedRpm) = 0.0) AND (fRevHz = fRevHz) AND ((fRevHz - fRevHz) = 0.0) AND (fRevUs = fRevUs) AND ((fRevUs - fRevUs) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fSpeedRpm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRevHz := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fRevUs := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_KeyphasorSpeedCalc := fSpeedRpm;                            // 返回值 / return value
END_FUNCTION
