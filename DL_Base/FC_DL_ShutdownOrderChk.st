(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShutdownOrderChk
 * 中文功能 (Summary)    : 停机顺序合法性检查：四步时间戳须单调递增
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Base ｜ 族 F4 基础与重启
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : s 秒; 顺序违规计数为无量纲整数; 时间戳须严格递增
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_ShutdownOrderChk : REAL
VAR_INPUT
    fT1Sec : REAL := 0.0;   // 第一步完成时刻 [s] / step 1 completion time [s]
    fT2Sec : REAL := 0.0;   // 第二步完成时刻 [s] / step 2 completion time [s]
    fT3Sec : REAL := 0.0;   // 第三步完成时刻 [s] / step 3 completion time [s]
    fT4Sec : REAL := 0.0;   // 第四步完成时刻 [s] / step 4 completion time [s]
END_VAR
VAR_OUTPUT
    nViolCnt : INT;   // 顺序违规计数 / order violation count
    xOrderOk : BOOL;   // 顺序合法 / order valid
    fSpanSec : REAL;   // 全程时长 T4-T1 [s] / total span [s]
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cTol : REAL := 1.0E-6;   // 时间比较容差 [s] / time comparison tolerance
    cMaxSec : REAL := 86400.0;   // 时刻可表上限 [s] / time stamp ceiling [s]
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    nCnt : INT := 0;   // 临时违规计数 / temporary violation counter
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    nViolCnt := 0;                                     // 计数出口清零 / counter output zeroed
    xOrderOk := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    fSpanSec := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fT1Sec = fT1Sec) AND ((fT1Sec - fT1Sec) = 0.0) AND (fT2Sec = fT2Sec) AND ((fT2Sec - fT2Sec) = 0.0) AND (fT3Sec = fT3Sec) AND ((fT3Sec - fT3Sec) = 0.0) AND (fT4Sec = fT4Sec) AND ((fT4Sec - fT4Sec) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    nViolCnt := 0;                                     // 计数出口改写安全值 / counter output forced safe
    xOrderOk := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    fSpanSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fT1Sec < 0.0) OR (fT1Sec > cMaxSec) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    nViolCnt := 0;                                     // 计数出口改写安全值 / counter output forced safe
    xOrderOk := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    fSpanSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fT2Sec < 0.0) OR (fT2Sec > cMaxSec) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    nViolCnt := 0;                                     // 计数出口改写安全值 / counter output forced safe
    xOrderOk := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    fSpanSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fT3Sec < 0.0) OR (fT3Sec > cMaxSec) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    nViolCnt := 0;                                     // 计数出口改写安全值 / counter output forced safe
    xOrderOk := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    fSpanSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fT4Sec < 0.0) OR (fT4Sec > cMaxSec) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    nViolCnt := 0;                                     // 计数出口改写安全值 / counter output forced safe
    xOrderOk := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    fSpanSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
nCnt := 0;                                     // 违规计数预置 / violation counter preset
IF (fT2Sec - fT1Sec) <= cTol THEN
    nCnt := nCnt + 1;                            // 第二步未晚于第一步 / step 2 not after step 1
END_IF
IF (fT3Sec - fT2Sec) <= cTol THEN
    nCnt := nCnt + 1;                            // 第三步未晚于第二步 / step 3 not after step 2
END_IF
IF (fT4Sec - fT3Sec) <= cTol THEN
    nCnt := nCnt + 1;                            // 第四步未晚于第三步 / step 4 not after step 3
END_IF
nViolCnt := nCnt;                                // 违规计数出口 / violation count output
xOrderOk := (nCnt = 0);                          // 零违规即合法 / valid when zero violations
fSpanSec := fT4Sec - fT1Sec;                     // 全程时长 [s] / total span

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fSpanSec = fSpanSec) AND ((fSpanSec - fSpanSec) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    nViolCnt := 0;                                     // 计数出口改写安全值 / counter output forced safe
    xOrderOk := FALSE;                                 // 布尔出口改写安全值 / boolean output forced safe
    fSpanSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_ShutdownOrderChk := fSpanSec;                            // 返回值 / return value
END_FUNCTION
