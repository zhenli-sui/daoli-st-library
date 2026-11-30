(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CarDecelDistanceCalc
 * 中文功能 (Summary)    : 轿厢制动距离与含反应时间总停车距离
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Motion ｜ 族 F2 电梯门机
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : m/s; m/s²; s 秒; m 米; mm = 1000 × m
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_CarDecelDistanceCalc : REAL
VAR_INPUT
    fSpeedMps : REAL := 0.0;   // 当前速度 [m/s] / current speed [m/s]
    fDecelMps2 : REAL := 0.0;   // 制动减速度 [m/s²] / braking deceleration [m/s²]
    fReactSec : REAL := 0.0;   // 系统反应时间 [s] / system reaction time [s]
END_VAR
VAR_OUTPUT
    fBrkM : REAL;   // 纯制动距离 [m] / pure braking distance [m]
    fTotalM : REAL;   // 含反应时间总距离 [m] / total stopping distance [m]
    fTotalMm : REAL;   // 总距离 [mm] / total distance [mm]
    fStopSec : REAL;   // 制动时长 [s] / braking duration [s]
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cTwo : REAL := 2.0;   // 制动距离系数 2 / braking distance factor
    cMmPerM : REAL := 1000.0;   // 1 m = 1000 mm / millimetre per metre
    cEps : REAL := 1.0E-6;   // 除零判据下限 / divide-by-zero floor
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fBrkM := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fTotalM := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fTotalMm := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fStopSec := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fSpeedMps = fSpeedMps) AND ((fSpeedMps - fSpeedMps) = 0.0) AND (fDecelMps2 = fDecelMps2) AND ((fDecelMps2 - fDecelMps2) = 0.0) AND (fReactSec = fReactSec) AND ((fReactSec - fReactSec) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fBrkM := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTotalM := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTotalMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fStopSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fSpeedMps < 0.0) OR (fSpeedMps > 20.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fBrkM := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTotalM := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTotalMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fStopSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fDecelMps2 <= cEps) OR (fDecelMps2 > 50.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fBrkM := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTotalM := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTotalMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fStopSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fReactSec < 0.0) OR (fReactSec > 10.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fBrkM := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTotalM := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTotalMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fStopSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fStopSec := fSpeedMps / fDecelMps2;             // v/a 得 s / speed over deceleration
fBrkM    := (fSpeedMps * fSpeedMps) / (cTwo * fDecelMps2);   // v²/(2a) 得 m / braking distance
fTotalM  := fBrkM + (fSpeedMps * fReactSec);      // 加反应段行程 / plus reaction travel
fTotalMm := fTotalM * cMmPerM;                    // m 乘 1000 得 mm / metre to millimetre

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fBrkM = fBrkM) AND ((fBrkM - fBrkM) = 0.0) AND (fTotalM = fTotalM) AND ((fTotalM - fTotalM) = 0.0) AND (fTotalMm = fTotalMm) AND ((fTotalMm - fTotalMm) = 0.0) AND (fStopSec = fStopSec) AND ((fStopSec - fStopSec) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fBrkM := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTotalM := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTotalMm := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fStopSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_CarDecelDistanceCalc := fTotalM;                            // 返回值 / return value
END_FUNCTION
