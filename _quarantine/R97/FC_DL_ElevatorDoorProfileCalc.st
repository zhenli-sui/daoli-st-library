(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ElevatorDoorProfileCalc
 * 中文功能 (Summary)    : 电梯门梯形速度曲线分段与总时间计算
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Motion ｜ 族 F2 电梯门机
 * 复杂度   (Complexity) : C2 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : mm 毫米; mm/s; mm/s²; s 秒; 位移 s = v·t 同量纲
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_ElevatorDoorProfileCalc : REAL
VAR_INPUT
    fTravelMm : REAL := 0.0;   // 门行程 [mm] / door travel [mm]
    fVmaxMmps : REAL := 0.0;   // 最大门速 [mm/s] / maximum door speed [mm/s]
    fAccMmps2 : REAL := 0.0;   // 加减速度 [mm/s²] / acceleration [mm/s²]
END_VAR
VAR_OUTPUT
    fVpeakMmps : REAL;   // 实际峰值速度 [mm/s] / achieved peak speed [mm/s]
    fTaccSec : REAL;   // 加速段时长 [s] / acceleration time [s]
    fTflatSec : REAL;   // 匀速段时长 [s] / constant-speed time [s]
    fTotalSec : REAL;   // 总行程时间 [s] / total travel time [s]
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cEps : REAL := 1.0E-6;   // 除零与退化判据下限 / divide and degenerate floor
    cTwo : REAL := 2.0;   // 梯形曲线系数 2 / trapezoid coefficient two
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    fSaccMm : REAL := 0.0;   // 单段加速行程 [mm] / acceleration distance [mm]
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fVpeakMmps := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fTaccSec := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fTflatSec := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fTotalSec := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fTravelMm = fTravelMm) AND ((fTravelMm - fTravelMm) = 0.0) AND (fVmaxMmps = fVmaxMmps) AND ((fVmaxMmps - fVmaxMmps) = 0.0) AND (fAccMmps2 = fAccMmps2) AND ((fAccMmps2 - fAccMmps2) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fVpeakMmps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTaccSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTflatSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTotalSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fTravelMm <= 0.0) OR (fTravelMm > 100000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fVpeakMmps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTaccSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTflatSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTotalSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fVmaxMmps <= cEps) OR (fVmaxMmps > 5000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fVpeakMmps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTaccSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTflatSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTotalSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fAccMmps2 <= cEps) OR (fAccMmps2 > 50000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fVpeakMmps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTaccSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTflatSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTotalSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fSaccMm := (fVmaxMmps * fVmaxMmps) / (cTwo * fAccMmps2);   // v²/(2a)，量纲 mm / acceleration distance
fTaccSec := fVmaxMmps / fAccMmps2;               // v/a 得 s / v over a gives seconds
IF (cTwo * fSaccMm) >= fTravelMm THEN
    fVpeakMmps := SQRT(fAccMmps2 * fTravelMm);   // 三角曲线：峰速 = SQRT(a·s) / triangular peak
    fTaccSec   := fVpeakMmps / fAccMmps2;        // 三角曲线加速段 / triangular accel time
    fTflatSec  := 0.0;                           // 无匀速段 / no constant phase
    fTotalSec  := cTwo * fTaccSec;               // 往返加速两段 / two accel segments
ELSE
    fVpeakMmps := fVmaxMmps;                     // 梯形：达到设定峰速 / trapezoid reaches set peak
    fTflatSec  := (fTravelMm - (cTwo * fSaccMm)) / fVmaxMmps;  // 余程/峰速 / remainder over peak
    fTotalSec  := (cTwo * fTaccSec) + fTflatSec; // 两段加速 + 匀速 / two accel plus flat
END_IF

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fVpeakMmps = fVpeakMmps) AND ((fVpeakMmps - fVpeakMmps) = 0.0) AND (fTaccSec = fTaccSec) AND ((fTaccSec - fTaccSec) = 0.0) AND (fTflatSec = fTflatSec) AND ((fTflatSec - fTflatSec) = 0.0) AND (fTotalSec = fTotalSec) AND ((fTotalSec - fTotalSec) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fVpeakMmps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTaccSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTflatSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTotalSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_ElevatorDoorProfileCalc := fTotalSec;                            // 返回值 / return value
END_FUNCTION
