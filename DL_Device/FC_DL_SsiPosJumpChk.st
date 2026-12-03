(* ============ DL_Device / FC_DL_SsiPosJumpChk ============
   功能：相邻帧位置增量与跳变阈值判定，环域按 uCountsPerRev 归一(差值先归一再比阈)
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：位置 [计数]，增量 [计数]，阈值 [计数]
   归一顺序：先算原始差值，再把差值折算到 (-半圈, +半圈] 的最短弧，最后比阈值；
        顺序颠倒会把过零跳变误判为满量程突变(历史同源缺陷)
   手算回代：每圈 4096 计数，上帧 4000，本帧 100 → 原始 -3900
        -3900 < -2048 → 加一圈得 +196，|196| <= 阈值 500 → 不跳变(过零正确)
        上帧 100，本帧 3000 → 原始 2900 > 2048 → 减一圈得 -1196，|-1196| > 500
        → 判跳变(真实反转)
   红线：先归一再比阈；半圈由整型除法得(无浮点)；阈值非负闸
   错误码：0C01 每圈计数越域 / 0C02 位置超出每圈计数 / 0C03 阈值为负
   ============================================================ *)
FUNCTION FC_DL_SsiPosJumpChk : BOOL
VAR_INPUT
    udPosPrev     : DWORD := DWORD#16#0000_0000;    // 上帧位置 [计数] / previous position
    udPosNow      : DWORD := DWORD#16#0000_0000;    // 本帧位置 [计数] / current position
    udCountsPerRev : DWORD := DWORD#16#0000_1000;   // 每圈计数 [计数/圈] / counts per revolution
    nJumpThr      : DINT := 500;                    // 跳变阈值 [计数] / jump threshold
END_VAR
VAR_OUTPUT
    diDelta  : DINT;    // 环域归一后增量 [计数] / normalized increment
    bOk      : BOOL;    // TRUE=判定结果可用 / TRUE when the judgement is usable
    bBad     : BOOL;    // TRUE=本拍报错 / TRUE when rejected this scan
    eErr     : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    DI_PER_REV_MAX : DINT := 2147483647;    // 每圈计数可表上限 [计数] / representable limit
END_VAR
VAR
    diRaw   : DINT;    // 原始差值 [计数] / raw difference
    diPer   : DINT;    // 每圈计数整型副本 [计数] / counts per revolution as integer
    diHalf  : DINT;    // 半圈计数 [计数] / half revolution counts
    bJump   : BOOL;    // 跳变判据结果 / jump criterion result
END_VAR
FC_DL_SsiPosJumpChk := FALSE;    // 返回值预置不跳变 / preset no jump
diDelta := 0;        // 增量出口预置 / preset zero increment
bOk := FALSE;        // 可用标志预置 / preset usable flag
bBad := FALSE;       // 报错标志预置 / preset reject flag
eErr := 16#0000_0000;    // 码字预置正常 / preset normal code
(* 每圈计数闸：必须正且不超出 DINT 可表范围，否则整型折算会翻转 *)
IF (udCountsPerRev < DWORD#16#0000_0001) THEN
    eErr := 16#0003_0C01;    // 每圈计数越域码 / counts per revolution out of range
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
diPer := DWORD_TO_DINT(udCountsPerRev);
IF diPer > DI_PER_REV_MAX THEN
    eErr := 16#0003_0C01;    // 每圈计数越域码 / counts per revolution out of range
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
IF (udPosPrev >= udCountsPerRev) OR (udPosNow >= udCountsPerRev) THEN
    eErr := 16#0003_0C02;    // 位置超出每圈计数码 / position beyond one revolution
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
IF nJumpThr < 0 THEN
    eErr := 16#0003_0C03;    // 阈值为负码 / negative threshold
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
diRaw := DWORD_TO_DINT(udPosNow) - DWORD_TO_DINT(udPosPrev);    // 原始差值 / raw delta
diHalf := diPer / 2;                                            // 半圈计数 / half revolution
(* 先归一：折到最短弧，再与阈值比较，顺序不可颠倒 *)
IF diRaw > diHalf THEN
    diRaw := diRaw - diPer;     // 正越过半圈折算 / fold positive wrap
ELSIF diRaw < -diHalf THEN
    diRaw := diRaw + diPer;     // 负越过半圈折算 / fold negative wrap
END_IF
diDelta := diRaw;                          // 归一增量出口 / normalized delta output
bJump := ABS(diRaw) > nJumpThr;            // 归一后比阈值 / compare after normalization
bOk := TRUE;                               // 判定可用 / judgement usable
FC_DL_SsiPosJumpChk := bJump;              // 统一出口返回跳变判定 / single exit
END_FUNCTION
