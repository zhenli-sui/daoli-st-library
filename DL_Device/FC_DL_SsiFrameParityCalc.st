(* ============ DL_Device / FC_DL_SsiFrameParityCalc ============
   功能：SSI 帧偶/奇校验位计算与校验(按有效位 uBits 掩蔽，uBits>32 闸)
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：位 [位]，计数 [个]
   口径：校验位覆盖帧内第 0..uBits-1 位(LSB 起)，有效位外的杂散位一律不参与；
        偶校验 = 置位总数与校验位之和为偶；奇校验 = 之和为奇
   手算回代：udFrame=16#0000_0005(两个 1)，uBits=8，偶校验 → 校验位 0(和 2 为偶)
        udFrame=16#0000_0007(三个 1)，uBits=8，偶校验 → 校验位 1(和 4 为偶)
        同一帧取奇校验 → 校验位 0(和 3 为奇)
   红线：SHL 首参先赋 DWORD 变量；uBits>32 显式闸；有效位掩蔽用循环计数非位移
   错误码：0801 有效位越域 / 0802 校验不符(信息级)
   ============================================================ *)
FUNCTION FC_DL_SsiFrameParityCalc : BOOL
VAR_INPUT
    udFrame   : DWORD := DWORD#16#0000_0000;    // 帧原始位串 [位图] / raw frame word
    uBits     : UINT := 25;                     // 有效位数 [位] / significant bit count
    bEvenPar  : BOOL := TRUE;                   // TRUE=偶校验 / TRUE selects even parity
    bParityRx : BOOL := FALSE;                  // 收到的校验位 [位] / received parity bit
END_VAR
VAR_OUTPUT
    nBitCnt   : INT;     // 有效位内 1 的个数 [个] / ones inside the significant field
    bParityErr : BOOL;   // TRUE=校验不符 / TRUE when parity mismatch
    bOk       : BOOL;    // TRUE=计算可用 / TRUE when the calculation is usable
    bBad      : BOOL;    // TRUE=本拍报错 / TRUE when rejected this scan
    eErr      : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    N_BITS_MAX : UINT := 32;    // DWORD 容器位宽上限 [位] / container width limit
END_VAR
VAR
    uI     : UINT;    // 升序循环索引 [索引] / ascending loop index
    nCnt   : INT;     // 置位计数 [个] / set bit count
    bPar   : BOOL;    // 计算出的校验位 [位] / computed parity bit
    bRx    : BOOL;    // 读入的校验位 [位] / read back parity bit
    dwBit  : DWORD;   // 逐位掩码变量，SHL 首参 [位图] / shifting mask variable
END_VAR
FC_DL_SsiFrameParityCalc := FALSE;    // 返回值预置 0 / preset zero parity
nBitCnt := 0;        // 计数出口预置 / preset bit count
bParityErr := FALSE; // 校验错标志预置 / preset parity error flag
bOk := FALSE;        // 可用标志预置 / preset usable flag
bBad := FALSE;       // 报错标志预置 / preset reject flag
eErr := 16#0000_0000;    // 码字预置正常 / preset normal code
(* 有效位闸：0 位无校验意义，超过 32 位超出 DWORD 容器 *)
IF (uBits < 1) OR (uBits > N_BITS_MAX) THEN
    eErr := 16#0003_0801;    // 有效位越域码 / significant bits out of range
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;                  // 返回 0 / return zero
END_IF
nCnt := 0;                   // 计数清零 / clear count
dwBit := DWORD#16#0000_0001; // 首参先赋变量 / assign bit to variable first
(* 单趟升序 32 次：只在有效位内累计，有效位外不计 R[S] *)
FOR uI := 0 TO 31 DO
    IF uI < uBits THEN
        IF (udFrame AND dwBit) <> DWORD#16#0000_0000 THEN
            nCnt := nCnt + 1;    // 有效位内置位计数 / count ones inside field
        END_IF
    END_IF
    dwBit := SHL(dwBit, 1);      // 掩码左移一位 / advance mask
END_FOR;
nBitCnt := nCnt;             // 计数出口 / bit count output
(* 偶校验：置位数为奇则校验位取 1；奇校验取反 *)
IF bEvenPar THEN
    bPar := ((nCnt MOD 2) <> 0);    // 偶校验位 / even parity bit
ELSE
    bPar := ((nCnt MOD 2) = 0);     // 奇校验位 / odd parity bit
END_IF
bRx := bParityRx;            // 读入校验位 / read parity input
bParityErr := (bPar <> bRx); // 比对结果 / comparison result
IF bParityErr THEN
    eErr := 16#0003_0802;    // 校验不符信息码 / parity mismatch info code
END_IF
bOk := TRUE;                      // 计算可用 / calculation usable
FC_DL_SsiFrameParityCalc := bPar; // 统一出口返回校验位 / single exit parity bit
END_FUNCTION
