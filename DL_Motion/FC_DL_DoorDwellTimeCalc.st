(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DoorDwellTimeCalc
 * 中文功能 (Summary)    : 开门保持时间按客流人次计算并钳位
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Motion ｜ 族 F2 电梯门机
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : s 秒; 人次为无量纲计数; 保持时间须落在 [基准, 上限] 内
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_DoorDwellTimeCalc : REAL
VAR_INPUT
    fBaseSec : REAL := 3.0;   // 基准保持时间 [s] / base dwell time [s]
    fPerPaxSec : REAL := 0.5;   // 每乘客附加时间 [s/pax] / extra time per passenger [s/pax]
    fPaxCnt : REAL := 0.0;   // 候梯乘客数 [pax] / waiting passenger count
    fMaxSec : REAL := 30.0;   // 保持时间上限 [s] / dwell time ceiling [s]
END_VAR
VAR_OUTPUT
    fDwellSec : REAL;   // 保持时间 [s] / dwell time [s]
    fDwellMs : REAL;   // 保持时间 [ms] / dwell time [ms]
    xClamped : BOOL;   // 触发上限钳位 / ceiling clamp active
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cMsPerSec : REAL := 1000.0;   // 1 s = 1000 ms / millisecond per second
    cEps : REAL := 1.0E-6;   // 比较容差 / comparison tolerance
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    fRaw : REAL := 0.0;   // 未钳位保持时间 [s] / unclamped dwell time [s]
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fDwellSec := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fDwellMs := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xClamped := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fBaseSec = fBaseSec) AND ((fBaseSec - fBaseSec) = 0.0) AND (fPerPaxSec = fPerPaxSec) AND ((fPerPaxSec - fPerPaxSec) = 0.0) AND (fPaxCnt = fPaxCnt) AND ((fPaxCnt - fPaxCnt) = 0.0) AND (fMaxSec = fMaxSec) AND ((fMaxSec - fMaxSec) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fDwellSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDwellMs := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xClamped := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fBaseSec < 0.0) OR (fBaseSec > 60.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fDwellSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDwellMs := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xClamped := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fPerPaxSec < 0.0) OR (fPerPaxSec > 10.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fDwellSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDwellMs := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xClamped := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fPaxCnt < 0.0) OR (fPaxCnt > 100.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fDwellSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDwellMs := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xClamped := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fMaxSec <= fBaseSec) OR (fMaxSec > 120.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fDwellSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDwellMs := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xClamped := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fRaw := fBaseSec + (fPerPaxSec * fPaxCnt);      // 基准 + 人次附加 [s] / base plus per-passenger
IF fRaw > fMaxSec THEN
    fDwellSec := fMaxSec;                        // 上限钳位 [s] / clamp to ceiling
    xClamped  := TRUE;                           // 钳位标志 / clamp flag
ELSE
    fDwellSec := fRaw;                           // 域内直取 / inside domain
    xClamped  := FALSE;                          // 未钳位 / no clamp
END_IF
fDwellMs := fDwellSec * cMsPerSec;               // s 乘 1000 得 ms / second to millisecond

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fDwellSec = fDwellSec) AND ((fDwellSec - fDwellSec) = 0.0) AND (fDwellMs = fDwellMs) AND ((fDwellMs - fDwellMs) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fDwellSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fDwellMs := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xClamped := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_DoorDwellTimeCalc := fDwellSec;                            // 返回值 / return value
END_FUNCTION
