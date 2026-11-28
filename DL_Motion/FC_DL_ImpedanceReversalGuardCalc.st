(* ============================================================
   DL_Motion / FC_DL_ImpedanceReversalGuardCalc
   功能：力反冲/超调判定：力斜率符号翻转 + 反向幅值双判，跳闸沿计数
   版本：v1.0.0   日期：2026-11-29   轮次：R96
   依赖：仅 IEC 61131-3 标准，零跨件引用
   单位：力 [N]，斜率 [N/s]，周期 [s]，跳变阈值 [N]
   判据：条件一 斜率符号翻转(上拍与本周期的斜率异号且均非零)
         条件二 反向幅值 |dF| >= 反向阈值；两条件同时成立才判跳闸
   手算回代：F 由 2.0 升 8.0，上拍斜率 +600 N/s；本拍 F 落 5.0，dt=0.01
             本拍斜率 = (5.0-8.0)/0.01 = -300 N/s → 符号翻转成立
             |dF| = 3.0 N >= 阈值 2.0 N → 跳闸成立，计数 +1
   红线：R19 非有限双判 + 出口写安全值；阈值不可判时按保守侧跳闸，禁静默放行；
         R4 除零由 dt>0 闸前置；浮点比较全部带容差或用符号判定，禁止裸等号
   错误码：1101 非有限入参 / 1102 组态域越界或阈值非有限 / 1103 跳闸沿(信息级)
   ============================================================ *)
FUNCTION FC_DL_ImpedanceReversalGuardCalc : BOOL
VAR_INPUT
    bReset     : BOOL;    // TRUE=跳闸计数复位 / TRUE clears the trip counter
    fForceNow  : REAL := 0.0;    // 本周期力 [N] / force at this scan
    fForcePrev : REAL := 0.0;    // 上一周期力 [N] / force one scan earlier
    fSlopePrev : REAL := 0.0;    // 上一拍力斜率 [N/s] / previous force slope
    fDtSec     : REAL := 0.001;  // 采样周期 [s] / sample period
    fRevThr    : REAL := 2.0;    // 反向跳变幅值阈值 [N] / reversal amplitude threshold
    nTripPrev  : INT := 0;       // 上一拍跳闸计数 [次] / previous trip count
END_VAR
VAR_OUTPUT
    bTrip     : BOOL;    // TRUE=本拍判为反冲跳闸 / TRUE when reversal trip active
    bTripEdge : BOOL;    // TRUE=本拍出现跳闸上升沿 / TRUE on trip rising edge
    nTripCnt  : INT;     // 跳闸沿累计计数 [次] / trip edge count
    fSlope    : REAL;    // 本拍力斜率 [N/s] / force slope this scan
    bOk       : BOOL;    // TRUE=结果可用 / TRUE when result usable
    bBad      : BOOL;    // TRUE=本拍故障 / TRUE when fault this scan
    eErr      : UDINT;   // 信息/故障码，0=正常 / status code, zero is normal
END_VAR
VAR
    _fSlope   : REAL;    // 内部斜率 [N/s] / internal slope
    _fDf      : REAL;    // 力增量 [N] / force increment
    _bFlip    : BOOL;    // 符号翻转判据 / sign flip criterion
    _bTrip    : BOOL;    // 跳闸判据 / trip criterion
    _nTripCnt : INT;     // 内部计数 [次] / internal trip counter
END_VAR

FC_DL_ImpedanceReversalGuardCalc := FALSE;    // 返回值预置安全值 / preset safe FALSE
bTrip := FALSE;                               // 跳闸出口安全值 / safe trip state
bTripEdge := FALSE;                           // 沿标志预置 / preset edge FALSE
nTripCnt := 0;                                // 计数出口安全值 / safe counter
fSlope := 0.0;                                // 斜率出口安全值 / safe slope
bOk := FALSE;                                 // 结果可用标志预置 / preset usable FALSE
bBad := FALSE;                                // 本拍故障标志预置 / preset fault FALSE
eErr := 16#0000_0000;                         // 状态码预置正常 / preset normal code

(* 非有限闸：NaN 自反 + Inf 差值双判，判据取原始入参 R19 *)
IF (fForceNow <> fForceNow) OR ((fForceNow - fForceNow) <> 0.0)
   OR (fForcePrev <> fForcePrev) OR ((fForcePrev - fForcePrev) <> 0.0)
   OR (fSlopePrev <> fSlopePrev) OR ((fSlopePrev - fSlopePrev) <> 0.0) THEN
    eErr := 16#0004_1101;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置本拍故障 / set fault flag
    RETURN;                  // 出口保持安全值 / keep safe outputs
END_IF

(* 组态域闸：周期为正防除零，阈值为正才有意义；阈值 NaN/Inf 时下方
   |dF| >= fRevThr 判据恒假即保护静默失效，故按最保守侧动作直接跳闸 R146/R19 *)
IF (fDtSec <> fDtSec) OR ((fDtSec - fDtSec) <> 0.0)
   OR (fRevThr <> fRevThr) OR ((fRevThr - fRevThr) <> 0.0)
   OR (fDtSec <= 0.0) OR (fRevThr <= 0.0) THEN
    eErr := 16#0004_1102;                 // 组态域越界/阈值非有限码 / config domain code
    bBad := TRUE;                         // 置本拍故障 / set fault flag
    bOk := FALSE;                         // 结果不可用 / result not usable
    bTrip := TRUE;                        // 保守侧跳闸 / conservative trip on blind guard
    nTripCnt := nTripPrev;                // 计数保持上拍值不抹证据 / hold trip counter
    fSlope := 0.0;                        // 斜率出口安全值 / safe slope
    FC_DL_ImpedanceReversalGuardCalc := TRUE;    // 保护不可判按跳闸返回 / return trip
    RETURN;                               // 出口持保守侧值 / keep conservative outputs
END_IF

(* 复位作用域：只清计数与跳闸，不动输入 R20 *)
_nTripCnt := nTripPrev;      // 继承上拍计数 / inherit trip count
IF bReset THEN
    _nTripCnt := 0;          // 复位计数 / clear trip counter
END_IF
IF _nTripCnt < 0 THEN
    _nTripCnt := 0;          // 负计数纠偏 / clamp negative count
END_IF

_fDf := fForceNow - fForcePrev;               // 力增量 [N] / force increment
_fSlope := _fDf / fDtSec;                     // 斜率 [N/s] / slope, division gated
IF (_fSlope <> _fSlope) OR ((_fSlope - _fSlope) <> 0.0) THEN
    eErr := 16#0004_1101;                     // 斜率非有限码 / non-finite slope
    bBad := TRUE;                             // 置本拍故障 / set fault flag
    RETURN;                                   // 出口保持安全值 / keep safe outputs
END_IF

(* 符号翻转判据：两拍斜率异号且均非零，用直比替代乘积防溢出 *)
_bFlip := FALSE;
IF (fSlopePrev > 0.0) AND (_fSlope < 0.0) THEN
    _bFlip := TRUE;                           // 由正转负 / flip from positive
ELSIF (fSlopePrev < 0.0) AND (_fSlope > 0.0) THEN
    _bFlip := TRUE;                           // 由负转正 / flip from negative
END_IF

(* 反向幅值判据：取绝对值与阈值比较，二者同时成立才跳闸 *)
_bTrip := _bFlip AND (ABS(_fDf) >= fRevThr);
IF _bTrip THEN
    IF _nTripCnt < 32767 THEN
        _nTripCnt := _nTripCnt + 1;           // 跳闸沿计数 / count trip edge
    END_IF
    bTripEdge := TRUE;                        // 本拍沿 / rising edge this scan
    eErr := 16#0004_1103;                     // 跳闸信息码，不置故障 / trip info code
END_IF

bTrip := _bTrip;                              // 统一出口跳闸赋值 / single exit trip
nTripCnt := _nTripCnt;                        // 统一出口计数赋值 / single exit count
fSlope := _fSlope;                            // 统一出口斜率赋值 / single exit slope
bOk := TRUE;                                  // 结果可用 / result usable
FC_DL_ImpedanceReversalGuardCalc := _bTrip;   // 返回跳闸状态 / return trip state

END_FUNCTION
