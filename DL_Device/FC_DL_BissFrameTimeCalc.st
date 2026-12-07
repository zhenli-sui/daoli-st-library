(* ============ DL_Device / FC_DL_BissFrameTimeCalc ============
   功能：由时钟频率与位长算帧时长与超时预算(TIME 域饱和闸)，频率 0 闸
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：时钟 [Hz]，位长 [位]，时长 [s]/[µs]，预算 [ms]
   换算链：秒 = 位长 / 频率；毫秒 = 秒 * 1000；微秒 = 秒 * 1e6
   分辨率声明：TIME 出口按平台毫秒基取整，亚毫秒帧(如 1 MHz 下 40 位 = 40 µs)
        在 tFrame 上截为 T#0MS，亚毫秒精度由 fFrameUs 出口承担，不得据此判超时
   饱和闸：毫秒量超过 2.0e9 时 TIME 域将溢出，按上限饱和并置 bSat
   手算回代：1 MHz，40 位 → 40 µs = 4.0e-5 s；fFrameUs = 40.0，tFrame = T#0MS
        1 MHz，40 位，预算系数 1.5 → 60 µs，即 fTimeUs = 60.0
   红线：频率双端合法区间闸防除零与微秒链溢出；饱和前后同源判据；出口每分支均有安全值
   错误码：0E01 非有限入参或非有限中间量 / 0E02 频率或位长越域 / 0E03 TIME 域饱和
   ============================================================ *)
FUNCTION FC_DL_BissFrameTimeCalc : REAL
VAR_INPUT
    fClockHz   : REAL := 1000000.0;    // 帧时钟频率 [Hz] / frame clock frequency
    nBitLen    : INT := 40;            // 帧位数 [位] / bits per frame
    fTimeRatio : REAL := 1.5;          // 超时预算系数 [无量纲] / timeout budget factor
END_VAR
VAR_OUTPUT
    tFrame   : TIME;    // 帧时长(毫秒基)[ms] / frame time on the millisecond base
    fFrameUs : REAL;    // 帧时长微秒值 [µs] / frame time in microseconds
    fTimeUs  : REAL;    // 超时预算微秒值 [µs] / timeout budget in microseconds
    tTimeout : TIME;    // 超时预算(毫秒基)[ms] / timeout budget on the millisecond base
    bSat     : BOOL;    // TRUE=TIME 域饱和 / TRUE when the TIME domain saturated
    bOk      : BOOL;    // TRUE=结果可用 / TRUE when results usable
    bBad     : BOOL;    // TRUE=本拍报错 / TRUE when rejected this scan
    eErr     : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    K_MS_MAX : REAL := 2.0E+09;    // TIME 毫秒基可表上限 [ms] / millisecond base limit
    K_S_TO_US : REAL := 1000000.0; // 秒转微秒系数 [µs/s] / seconds to microseconds
    K_S_TO_MS : REAL := 1000.0;    // 秒转毫秒系数 [ms/s] / seconds to milliseconds
    N_BIT_MAX : INT := 4096;       // 帧位数上限 [位] / maximum frame bits
    K_HZ_MIN : REAL := 1.0E+03;    // 时钟频率合法下界 [Hz] / lower legal clock bound
    K_HZ_MAX : REAL := 1.0E+09;    // 时钟频率合法上界 [Hz] / upper legal clock bound
END_VAR
VAR
    _fSec  : REAL;    // 帧时长秒值 [s] / frame time in seconds
    _fUs   : REAL;    // 帧时长微秒值 [µs] / frame time in microseconds
    _fMs   : REAL;    // 帧时长毫秒值 [ms] / frame time in milliseconds
    _fTUs  : REAL;    // 预算微秒值 [µs] / budget in microseconds
    _fTMs  : REAL;    // 预算毫秒值 [ms] / budget in milliseconds
    diMs   : DINT;    // 毫秒取整值 [ms] / rounded milliseconds
    diTMs  : DINT;    // 预算毫秒取整值 [ms] / rounded budget milliseconds
END_VAR
FC_DL_BissFrameTimeCalc := 0.0;    // 返回值预置安全零 / preset safe zero
tFrame := T#0MS;         // 时长出口安全值 / safe frame time
fFrameUs := 0.0;         // 微秒出口安全值 / safe microseconds
fTimeUs := 0.0;          // 预算出口安全值 / safe budget
tTimeout := T#0MS;       // 预算时长安全值 / safe timeout
bSat := FALSE;           // 饱和标志预置 / preset saturation flag
bOk := FALSE;            // 可用标志预置 / preset usable flag
bBad := FALSE;           // 报错标志预置 / preset reject flag
eErr := 16#0000_0000;    // 码字预置正常 / preset normal code
(* 非有限闸：NaN 自反 + Inf 差值双判，判据取原始入参 R19 *)
IF (fClockHz <> fClockHz) OR ((fClockHz - fClockHz) <> 0.0)
   OR (fTimeRatio <> fTimeRatio) OR ((fTimeRatio - fTimeRatio) <> 0.0) THEN
    eErr := 16#0003_0E01;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;                  // 出口保持安全值 / keep safe outputs
END_IF
(* 频率双端合法区间闸：1 kHz~1 GHz 覆盖 Biss 实际 100 kHz~10 MHz 量级并留宽，
   仅判正数会让 1e-32 Hz 这类畸形频率把换算链推到 Inf；位长在 1..4096 *)
IF (fClockHz < K_HZ_MIN) OR (fClockHz > K_HZ_MAX)
   OR (nBitLen < 1) OR (nBitLen > N_BIT_MAX) OR (fTimeRatio <= 0.0) THEN
    eErr := 16#0003_0E02;    // 频率或位长越域码 / frequency or bit length invalid
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;                  // 出口保持安全值 / keep safe outputs
END_IF
_fSec := INT_TO_REAL(nBitLen) / fClockHz;        // 帧时长 [s] / frame time in seconds
_fUs := _fSec * K_S_TO_US;                       // 帧时长 [µs] / frame time in microseconds
_fMs := _fSec * K_S_TO_MS;                       // 帧时长 [ms] / frame time in milliseconds
_fTUs := _fUs * fTimeRatio;                      // 预算 [µs] / budget in microseconds
_fTMs := _fMs * fTimeRatio;                      // 预算 [ms] / budget in milliseconds
(* 中间量非有限闸：秒级之外微秒/毫秒量同样会溢出，五个中间量逐个双判 R19 *)
IF (_fSec <> _fSec) OR ((_fSec - _fSec) <> 0.0)
   OR (_fUs <> _fUs) OR ((_fUs - _fUs) <> 0.0)
   OR (_fMs <> _fMs) OR ((_fMs - _fMs) <> 0.0)
   OR (_fTUs <> _fTUs) OR ((_fTUs - _fTUs) <> 0.0)
   OR (_fTMs <> _fTMs) OR ((_fTMs - _fTMs) <> 0.0) THEN
    eErr := 16#0003_0E01;    // 换算结果非有限码 / non-finite converted value
    bBad := TRUE;            // 置报错标志 / set reject flag
    tFrame := T#0MS;         // 时长出口安全值 / safe frame time
    fFrameUs := 0.0;         // 微秒出口安全值 / safe microseconds
    fTimeUs := 0.0;          // 预算出口安全值 / safe budget
    tTimeout := T#0MS;       // 预算时长安全值 / safe timeout
    RETURN;                  // 出口持安全值 / keep safe outputs
END_IF
(* TIME 域饱和闸：毫秒量越上限则饱和，判据与出口同源 *)
IF _fMs > K_MS_MAX THEN
    _fMs := K_MS_MAX;        // 时长饱和 / saturate frame time
    bSat := TRUE;            // 置饱和标志 / set saturation flag
    eErr := 16#0003_0E03;    // TIME 域饱和信息码 / TIME domain saturated
END_IF
IF _fTMs > K_MS_MAX THEN
    _fTMs := K_MS_MAX;       // 预算饱和 / saturate budget
    bSat := TRUE;            // 置饱和标志 / set saturation flag
    eErr := 16#0003_0E03;    // TIME 域饱和信息码 / TIME domain saturated
END_IF
diMs := REAL_TO_DINT(_fMs);        // 毫秒取整 / rounded milliseconds
diTMs := REAL_TO_DINT(_fTMs);      // 预算毫秒取整 / rounded budget
tFrame := DINT_TO_TIME(diMs);      // TIME 出口 / frame time output
tTimeout := DINT_TO_TIME(diTMs);   // TIME 出口 / budget output
fFrameUs := _fUs;                  // 微秒出口 / microseconds output
fTimeUs := _fTUs;                  // 预算微秒出口 / budget microseconds output
bOk := TRUE;                       // 结果可用 / results usable
FC_DL_BissFrameTimeCalc := _fSec;  // 统一出口返回秒值 / single exit seconds
END_FUNCTION
