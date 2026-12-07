(* ============ DL_Device / FC_DL_BissAckBitChk ============
   功能：BiSS 起始位/应答位/超时位三判据合法性判定(位位置入参，不写死)
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：位位置 [位](0 基)
   位语义约定：起始位应为 0；应答位应为 0；超时位为 0 表示链路正常、
        为 1 表示本帧已超时失效(与公开 BiSS-C 帧口径一致，写死在此不留歧义)
   手算回代：帧 16#0000，起始位 0、应答位 1、超时位 2 → 三位全 0 → 帧合法
        帧 16#0004，超时位 2 为 1 → bTimeout=TRUE，帧非法
        帧 16#0001，起始位 0 为 1 → bStartBad=TRUE，帧非法
   红线：SHL 首参先赋 DWORD 变量；三判据独立标志与独立码位，不共用同一成员
   错误码：1001 位位置越域 / 1002 位位置重复 / 1003 起始位错 / 1004 应答位错
           1005 超时位置起
   ============================================================ *)
FUNCTION FC_DL_BissAckBitChk : BOOL
VAR_INPUT
    udFrame      : DWORD := DWORD#16#0000_0000;    // 帧原始位串 [位图] / raw frame word
    uStartBitPos : UINT := 0;                      // 起始位位置 [位] / start bit position
    uAckBitPos   : UINT := 1;                      // 应答位位置 [位] / acknowledge bit position
    uTimeoutPos  : UINT := 2;                      // 超时位位置 [位] / timeout bit position
    uBits        : UINT := 32;                     // 帧有效位数 [位] / significant frame bits
END_VAR
VAR_OUTPUT
    bStartBad : BOOL;    // TRUE=起始位不为 0 / TRUE when the start bit is not zero
    bAckBad   : BOOL;    // TRUE=应答位不为 0 / TRUE when the acknowledge bit is not zero
    bTimeout  : BOOL;    // TRUE=超时位置起 / TRUE when the timeout bit is raised
    bOk       : BOOL;    // TRUE=判定结果可用 / TRUE when the judgement is usable
    bBad      : BOOL;    // TRUE=本拍报错 / TRUE when rejected this scan
    eErr      : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    N_BITS_MAX : INT := 32;    // 容器位宽上限 [位] / container width limit
END_VAR
VAR
    bStart : BOOL;    // 起始位值 [位] / start bit value
    bAck   : BOOL;    // 应答位值 [位] / acknowledge bit value
    bTmo   : BOOL;    // 超时位值 [位] / timeout bit value
    dwBit  : DWORD;   // 逐位探针变量，SHL 首参 [位图] / shifting probe variable
    bFrameOk : BOOL;  // 三判据汇总结果 / combined criterion result
END_VAR
FC_DL_BissAckBitChk := FALSE;    // 返回值预置非法 / preset invalid frame
bStartBad := FALSE;   // 起始位标志预置 / preset start flag
bAckBad := FALSE;     // 应答位标志预置 / preset acknowledge flag
bTimeout := FALSE;    // 超时标志预置 / preset timeout flag
bOk := FALSE;         // 可用标志预置 / preset usable flag
bBad := FALSE;        // 报错标志预置 / preset reject flag
eErr := 16#0000_0000; // 码字预置正常 / preset normal code
(* 位置闸：三个位位置均须小于有效位数且小于 32 *)
IF (uBits < 1) OR (uBits > 32) THEN
    eErr := 16#0003_1001;    // 有效位越域码 / significant bits out of range
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;                  // 返回非法 / return invalid
END_IF
IF (uStartBitPos >= uBits) OR (uAckBitPos >= uBits) OR (uTimeoutPos >= uBits) THEN
    eErr := 16#0003_1001;    // 位位置越域码 / bit position out of range
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;                  // 返回非法 / return invalid
END_IF
(* 位位置重复闸：三位必须是三个不同位置，否则判据互相顶替 *)
IF (uStartBitPos = uAckBitPos) OR (uStartBitPos = uTimeoutPos) OR (uAckBitPos = uTimeoutPos) THEN
    eErr := 16#0003_1002;    // 位位置重复码 / duplicated bit positions
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;                  // 返回非法 / return invalid
END_IF
(* 取起始位：探针先赋变量再移位 R[S] *)
dwBit := DWORD#16#0000_0001;             // 首参先赋变量 / assign probe to variable first
dwBit := SHL(dwBit, uStartBitPos);       // 定位起始位 / locate start bit
bStart := ((udFrame AND dwBit) <> DWORD#16#0000_0000);
(* 取应答位 *)
dwBit := DWORD#16#0000_0001;             // 探针复位 / reset probe
dwBit := SHL(dwBit, uAckBitPos);         // 定位应答位 / locate acknowledge bit
bAck := ((udFrame AND dwBit) <> DWORD#16#0000_0000);
(* 取超时位 *)
dwBit := DWORD#16#0000_0001;             // 探针复位 / reset probe
dwBit := SHL(dwBit, uTimeoutPos);        // 定位超时位 / locate timeout bit
bTmo := ((udFrame AND dwBit) <> DWORD#16#0000_0000);
(* 三判据独立置位：任一不符各自独立码位，不共用枚举成员 R190 *)
bStartBad := bStart;                     // 起始位应为 0 / start bit must be zero
IF bStartBad THEN
    eErr := 16#0003_1003;                // 起始位错码 / start bit error
END_IF
bAckBad := bAck;                         // 应答位应为 0 / acknowledge bit must be zero
IF bAckBad THEN
    eErr := 16#0003_1004;                // 应答位错码 / acknowledge bit error
END_IF
bTimeout := bTmo;                        // 超时位为 1 即失效 / timeout when raised
IF bTimeout THEN
    eErr := 16#0003_1005;                // 超时位置起码 / timeout bit raised
END_IF
(* 统一汇总出口：三判据全过才算合法帧 *)
bFrameOk := (NOT bStartBad) AND (NOT bAckBad) AND (NOT bTimeout);
bOk := TRUE;                             // 判定可用 / judgement usable
FC_DL_BissAckBitChk := bFrameOk;         // 统一出口返回合法性 / single exit
END_FUNCTION
