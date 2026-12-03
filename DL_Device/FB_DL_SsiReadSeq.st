(* ============ DL_Device / FB_DL_SsiReadSeq ============
   功能：SSI 读取时序顺控(触发→时钟等待→校验→重试→超时)，错误计数 + 位置安全值回写
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：帧位 [位]，超时 [s]，计数 [次]，位置 [计数]
   出口语义：bValid 为"本帧已校验通过"的电平量；bLatch 为单拍脉冲(统一出口按
        完成沿映射)；bFault 为锁存式；位置出口 udPosOut 在校验通过时更新，
        在故障相与空闲相回写安全值 0(禁止把未校验帧或 Inf 类污染值外送)
   相驻留配比：tClockTimeout 必须大于编码器启动时间且小于上位扫描看门限，
        否则重试永远抢不到时钟就绪
   红线：R14 零属性封装，出口全走 VAR_OUTPUT；R7 定时器与沿检测无条件刷新；R20 复位清错误计数与输出；
        R22 使能门与出口闸置于最后
   枚举归属 Ownership：E_DL_SsiReadPhase 归属本文件，全库唯一
   ============================================================ *)
TYPE E_DL_SsiReadPhase :
(
    eSsiIdle      := 0,     // 空闲待启 / idle waiting for start
    eSsiTrigger   := 10,    // 触发相：抬时钟使能 / raise the clock enable
    eSsiClockWait := 20,    // 时钟等待相：等帧就绪或超时 / wait for frame or timeout
    eSsiVerify    := 30,    // 校验相：位长与校验位判定 / verify bit length and parity
    eSsiRetry     := 40,    // 重试相：计数并回到触发 / count the failure and retry
    eSsiFault     := 50     // 故障相：位置回写安全值 / fault phase, safe position
);
END_TYPE
FUNCTION_BLOCK FB_DL_SsiReadSeq
VAR_INPUT
    bEnable        : BOOL;            // TRUE=允许读取 / enables the read sequence
    bStart         : BOOL;            // 启动沿触发一次读取 / rising edge starts a read
    bReset         : BOOL;            // 复位沿清锁存 / rising edge clears latches
    bFrameReady    : BOOL;            // TRUE=编码器已送完一帧 / TRUE when a frame arrived
    udFrameRaw     : DWORD := DWORD#16#0000_0000;    // 帧原始位串 [位图] / raw frame word
    uFrameBits     : UINT := 25;                     // 帧有效位数 [位] / significant bits
    bParityOk      : BOOL := FALSE;                  // TRUE=外部校验位比对通过 / TRUE when parity passed
    tClockTimeout  : TIME := T#10MS;   // 时钟等待超时 [s] / clock wait timeout
    nRetryMax      : INT := 3;         // 最大重试次数 [次] / maximum retries
END_VAR
VAR_OUTPUT
    bClockEn : BOOL;                     // TRUE=请求时钟脉冲串 / TRUE requests the clock burst
    bLatch   : BOOL;                     // TRUE=本拍锁存新位置 / TRUE latches a new position
    bValid   : BOOL;                     // TRUE=当前位置已校验 / TRUE when the position verified
    bFault   : BOOL;                     // TRUE=故障锁存 / latched fault
    udPosOut : DWORD;                    // 位置出口 [计数] / position output
    nErrCnt  : INT;                      // 读取错误累计 [次] / read error count
    ePhase   : E_DL_SsiReadPhase;        // 当前相 / current phase
    uCode    : UDINT;                    // 信息/故障码，0=正常 / status code
END_VAR
VAR
    _ePhase   : E_DL_SsiReadPhase := eSsiIdle;    // 内部相 / internal phase
    _bFault   : BOOL := FALSE;          // 故障锁存 / fault latch
    _uCode    : UDINT := 16#0000_0000;  // 内部码字 / internal code word
    _bClk     : BOOL := FALSE;          // 内部时钟使能 / internal clock enable
    _bLatch   : BOOL := FALSE;          // 锁存脉冲(段前预清零)/ latch pulse, precleared
    _bValid   : BOOL := FALSE;          // 位置有效电平 / position valid level
    _udPos    : DWORD := DWORD#16#0000_0000;    // 内部位置 [计数] / internal position
    _nErr     : INT := 0;               // 错误累计 [次] / error count
    _nTry     : INT := 0;               // 本帧已重试次数 [次] / retries for this frame
    _bTmoEn   : BOOL := FALSE;          // 超时看门狗使能 / timeout watchdog enable
    dwMask    : DWORD;                  // 位长掩码 [位图] / bit length mask
    dwBit     : DWORD;                  // 逐位变量，SHL 首参 [位图] / shifting bit variable
    uI        : UINT;                   // 升序循环索引 [索引] / ascending loop index
END_VAR
VAR
    rtStart  : R_TRIG;    // 启动沿检测 / start edge detector
    rtReset  : R_TRIG;    // 复位沿检测 / reset edge detector
    tonClock : TON;       // 时钟等待看门狗 / clock wait watchdog
END_VAR
VAR CONSTANT
    N_BITS_MAX : INT := 32;    // 帧位上限 [位] / maximum frame bits
    N_ERR_MAX  : INT := 32767; // 错误计数上限 [次] / error counter saturation
END_VAR
(* 1 边沿与定时器无条件周期刷新 R7 *)
rtStart(CLK := bStart);          // 启动沿 / start edge
rtReset(CLK := bReset);          // 复位沿 / reset edge
_bTmoEn := (_ePhase = eSsiClockWait);
tonClock(IN := _bTmoEn AND NOT _bFault, PT := tClockTimeout);    // 时钟等待计时
_bLatch := FALSE;                // 单拍脉冲每拍预清零 R256 / preclear one shot pulse
(* 2 复位沿作用域：清锁存、清错误计数、位置回写安全值、迁空闲相 R50-2 *)
IF rtReset.Q THEN
    _bFault := FALSE;          // 清故障锁存 / clear fault latch
    _uCode := 16#0000_0000;    // 清码字 / clear code word
    _bClk := FALSE;            // 撤时钟使能 / drop clock enable
    _bValid := FALSE;          // 清位置有效位 / clear position valid
    _udPos := DWORD#16#0000_0000;    // 位置回写安全值 / write safe position
    _nErr := 0;                // 错误计数清零 / clear error count
    _nTry := 0;                // 本帧重试计数清零 / clear retry count
    _ePhase := eSsiIdle;       // 迁空闲相 / back to idle
END_IF
(* 3 组态域闸：帧位在 1..32，超时为正，重试次数非负 *)
IF (uFrameBits < 1) OR (uFrameBits > 32) OR (tClockTimeout <= T#0S) OR (nRetryMax < 0) THEN
    _uCode := 16#0003_1101;    // 组态域越界码 / configuration domain code
    _bFault := TRUE;           // 置故障锁存 / set fault latch
END_IF
(* 4 启动沿：仅空闲且无故障时开始一次读取 FB51-4 *)
IF rtStart.Q AND bEnable AND (NOT _bFault) AND (_ePhase = eSsiIdle) THEN
    _ePhase := eSsiTrigger;    // 迁触发相 / enter trigger phase
    _nTry := 0;                // 本帧重试计数清零 / clear retry count for this frame
    _bValid := FALSE;          // 新帧开始，旧有效位撤销 / revoke validity for the new frame
END_IF
(* 5 读取顺控 R6：ENUM + CASE + ELSE 兜底 *)
CASE _ePhase OF
eSsiIdle:                      // 空闲相：不请求时钟
    _bClk := FALSE;            // 撤时钟使能 / no clock request
    _bValid := FALSE;          // 位置有效性撤销 / revoke validity
eSsiTrigger:                   // 触发相：抬时钟使能并转等待
    _bClk := TRUE;             // 请求时钟脉冲串 / request the clock burst
    _ePhase := eSsiClockWait;  // 转时钟等待相 / go to clock wait
eSsiClockWait:                 // 时钟等待相：帧就绪优先于超时消化 R275
    _bClk := TRUE;             // 等待期保持时钟使能 / keep clock enabled
    IF bFrameReady THEN
        _ePhase := eSsiVerify;     // 帧到达先校验 / verify before any timeout path
    ELSIF tonClock.Q THEN
        _bClk := FALSE;            // 超时撤时钟 / drop clock on timeout
        _ePhase := eSsiRetry;      // 转重试相 / go to retry phase
    ELSIF NOT bEnable THEN
        _uCode := 16#0003_1121;    // 撤使能信息码 / enable lost info code
        _bClk := FALSE;            // 撤时钟 / drop clock
        _ePhase := eSsiIdle;       // 回空闲相 / back to idle
    END_IF
eSsiVerify:                    // 校验相：位长与校验位双判
    _bClk := FALSE;            // 校验期撤时钟 / drop clock while verifying
    IF (uFrameBits < 1) OR (uFrameBits > N_BITS_MAX) THEN
        _uCode := 16#0003_1111;    // 帧位长非法码 / illegal frame bit length
        _ePhase := eSsiRetry;      // 转重试相 / go to retry phase
    ELSIF NOT bParityOk THEN
        _uCode := 16#0003_1112;    // 校验不符码 / parity mismatch code
        _ePhase := eSsiRetry;      // 转重试相 / go to retry phase
    ELSE
        (* 掩码由位长逐位构造，规避 SHL(x,32) 未定义 *)
        dwMask := DWORD#16#0000_0000;    // 掩码清零 / clear mask
        dwBit := DWORD#16#0000_0001;     // 首参先赋变量 / assign bit to variable first
        FOR uI := 0 TO 31 DO
            IF uI < uFrameBits THEN
                dwMask := dwMask OR dwBit;    // 掩码铺满帧位 / fill frame bits
            END_IF
            dwBit := SHL(dwBit, 1);           // 逐位左移 / advance bit
        END_FOR;
        _udPos := udFrameRaw AND dwMask;    // 取有效位位置值 / masked position
        _bValid := TRUE;                    // 置位置有效 / mark position valid
        _bLatch := TRUE;                    // 本拍锁存脉冲 / latch pulse this scan
        _uCode := 16#0003_1113;             // 读取成功信息码 / read success info code
        _ePhase := eSsiIdle;                // 回空闲相待下次启动 / back to idle
    END_IF
eSsiRetry:                     // 重试相：计数并决定再试或故障
    _bClk := FALSE;            // 撤时钟使能 / drop clock enable
    IF _nErr < N_ERR_MAX THEN
        _nErr := _nErr + 1;    // 错误累计 / increment error count
    END_IF
    IF _nTry < nRetryMax THEN
        _nTry := _nTry + 1;        // 用掉一次重试 / consume one retry
        _ePhase := eSsiTrigger;    // 回触发相重试 / retry from trigger
    ELSE
        _uCode := 16#0003_1114;    // 重试耗尽故障码 / retries exhausted
        _bFault := TRUE;           // 置故障锁存 / set fault latch
    END_IF
eSsiFault:                     // 故障相：位置回写安全值
    _bClk := FALSE;            // 撤时钟使能 / drop clock enable
    _bValid := FALSE;          // 撤销位置有效性 / revoke validity
    _udPos := DWORD#16#0000_0000;    // 位置出口回写安全值 / write safe position back
ELSE                           // 非法相值兜底 R6
    _uCode := 16#0003_11FF;    // 非法相码 / illegal phase code
    _bFault := TRUE;           // 置故障锁存 / set fault latch
    _ePhase := eSsiFault;      // 迁故障相 / go to fault phase
    _bClk := FALSE;            // 撤时钟 / drop clock
END_CASE;
(* 6 撤使能闸：时钟、有效位与内部位置回安全初值 R20/R22 *)
IF NOT bEnable THEN
    _bClk := FALSE;            // 撤时钟使能 / drop clock enable
    _bValid := FALSE;          // 撤销有效性 / revoke validity
    _udPos := DWORD#16#0000_0000;    // 位置清零 / clear position
    _nTry := 0;                // 重试计数清零 / clear retry count
    IF (_ePhase <> eSsiIdle) AND (_ePhase <> eSsiFault) THEN
        _ePhase := eSsiIdle;   // 非故障态迁回空闲 / back to idle unless faulted
    END_IF
END_IF
(* 7 故障统一迁相闸：解除段之后执行 FB50-1④ *)
IF _bFault AND (_ePhase <> eSsiFault) THEN
    _ePhase := eSsiFault;      // 迁入故障相 / enter fault phase
    _bClk := FALSE;            // 故障相撤时钟 / drop clock in fault
    _udPos := DWORD#16#0000_0000;    // 故障相位置安全值 / safe position in fault
END_IF
(* 8 统一出口：单点裁定，后段不覆盖使能门 R22 *)
bClockEn := _bClk;             // 时钟使能出口 / clock enable output
bLatch := _bLatch;             // 单拍锁存出口 / one shot latch output
bFault := _bFault;             // 故障位取自锁存 / fault from latch
nErrCnt := _nErr;              // 错误计数出口 / error count output
ePhase := _ePhase;             // 相出口 / phase output
uCode := _uCode;               // 码字出口 / code output
IF (_bFault) OR (_ePhase = eSsiFault) THEN
    udPosOut := DWORD#16#0000_0000;    // 故障时位置出口写安全值 / safe value on fault
    bValid := FALSE;                   // 故障时有效性强制撤销 / force invalid on fault
ELSE
    udPosOut := _udPos;                // 正常时位置透传 / pass position through
    bValid := _bValid AND (_ePhase = eSsiIdle) AND bEnable;    // 仅空闲且使能时有效
END_IF
END_FUNCTION_BLOCK
