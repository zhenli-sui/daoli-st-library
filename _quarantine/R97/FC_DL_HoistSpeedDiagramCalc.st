(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HoistSpeedDiagramCalc
 * 中文功能 (Summary)    : 提升机梯形速度图分段计算
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Motion ｜ 族 F5 提升机
 * 复杂度   (Complexity) : C2 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : m 米; m/s; m/s²; s 秒
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_HoistSpeedDiagramCalc : REAL
VAR_INPUT
    fDistM : REAL := 0.0;   // 提升行程 [m] / hoist travel [m]
    fVmaxMps : REAL := 0.0;   // 最大提升速度 [m/s] / maximum hoist speed [m/s]
    fAccMps2 : REAL := 0.0;   // 加减速度 [m/s²] / acceleration [m/s²]
END_VAR
VAR_OUTPUT
    fVpeakMps : REAL;   // 实际峰值速度 [m/s] / achieved peak speed [m/s]
    fTaccSec : REAL;   // 加速段时长 [s] / acceleration time [s]
    fTflatSec : REAL;   // 匀速段时长 [s] / constant-speed time [s]
    fTtotSec : REAL;   // 单程总时长 [s] / single trip total time [s]
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cEps : REAL := 1.0E-6;   // 除零与退化判据下限 / divide and degenerate floor
    cTwo : REAL := 2.0;   // 梯形系数 2 / trapezoid coefficient
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    fSaccM : REAL := 0.0;   // 单段加速行程 [m] / acceleration distance [m]
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fVpeakMps := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fTaccSec := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fTflatSec := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fTtotSec := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fDistM = fDistM) AND ((fDistM - fDistM) = 0.0) AND (fVmaxMps = fVmaxMps) AND ((fVmaxMps - fVmaxMps) = 0.0) AND (fAccMps2 = fAccMps2) AND ((fAccMps2 - fAccMps2) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fVpeakMps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTaccSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTflatSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTtotSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fDistM <= 0.0) OR (fDistM > 10000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fVpeakMps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTaccSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTflatSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTtotSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fVmaxMps <= cEps) OR (fVmaxMps > 30.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fVpeakMps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTaccSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTflatSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTtotSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fAccMps2 <= cEps) OR (fAccMps2 > 20.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fVpeakMps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTaccSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTflatSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTtotSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fSaccM := (fVmaxMps * fVmaxMps) / (cTwo * fAccMps2);   // v²/(2a) 得 m / acceleration distance
fTaccSec := fVmaxMps / fAccMps2;                 // v/a 得 s / acceleration time
IF (cTwo * fSaccM) >= fDistM THEN
    fVpeakMps := SQRT(fAccMps2 * fDistM);        // 三角曲线峰速 [m/s] / triangular peak
    fTaccSec  := fVpeakMps / fAccMps2;           // 三角曲线加速段 [s] / triangular accel time
    fTflatSec := 0.0;                            // 无匀速段 / no flat phase
    fTtotSec  := cTwo * fTaccSec;                // 加速加减速两段 / two acceleration legs
ELSE
    fVpeakMps := fVmaxMps;                       // 梯形达到设定峰速 / trapezoid peak
    fTflatSec := (fDistM - (cTwo * fSaccM)) / fVmaxMps;   // 余程除峰速 / remainder over peak
    fTtotSec  := (cTwo * fTaccSec) + fTflatSec;  // 三段合计 / sum of three phases
END_IF

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fVpeakMps = fVpeakMps) AND ((fVpeakMps - fVpeakMps) = 0.0) AND (fTaccSec = fTaccSec) AND ((fTaccSec - fTaccSec) = 0.0) AND (fTflatSec = fTflatSec) AND ((fTflatSec - fTflatSec) = 0.0) AND (fTtotSec = fTtotSec) AND ((fTtotSec - fTtotSec) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fVpeakMps := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTaccSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTflatSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTtotSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_HoistSpeedDiagramCalc := fTtotSec;                            // 返回值 / return value
END_FUNCTION
