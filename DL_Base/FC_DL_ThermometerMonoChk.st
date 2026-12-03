(* ============ DL_Base / FC_DL_ThermometerMonoChk ============
   功能：温度计码单调性校验，返回首个错误位号与跳变计数
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：位号 [号](0 基)，跳变次数 [次]
   判据：合法温度计码 = 低位起连续 n 个 1 后全 0；以置位总数反推期望位图，
        首个不一致位即首错位号；返回 -1 表示整段单调合法
   手算回代：16#0007，宽度 16，置位 3 → 期望位 0..2 置位，实际一致 → 返回 -1，
        跳变 1 次(位 2 与位 3 之间)
        16#000B，置位 3(位 0/1/3)→ 位 2 应为 1 实为 0 → 首错位号 2，
        跳变 3 次(1→2、2→3、3→4)
   红线：SHL 首参先赋 WORD 变量；单趟升序循环；首错位号与跳变分开计数 R190
   错误码：0D01 宽度越域 / 0D02 首错位定位(信息级)
   ============================================================ *)
FUNCTION FC_DL_ThermometerMonoChk : INT
VAR_INPUT
    wCode  : WORD := WORD#16#0000;    // 待校验温度计码 [位图] / thermometer code
    nWidth : INT := 16;               // 有效宽度 [位] / effective width in bits
END_VAR
VAR_OUTPUT
    nTransCnt : INT;    // 相邻位跳变次数 [次] / adjacent transition count
    nOnBits   : INT;    // 置位总数 [个] / total set bits
    bMono     : BOOL;   // TRUE=整段单调合法 / TRUE when monotonic and legal
    bOk       : BOOL;   // TRUE=校验结果可用 / TRUE when result usable
    bBad      : BOOL;   // TRUE=本拍报错 / TRUE when rejected this scan
    eErr      : UDINT;  // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    N_WIDTH_MIN : INT := 1;     // 允许最小宽度 [位] / minimum allowed width
    N_WIDTH_MAX : INT := 16;    // 允许最大宽度 [位] / maximum allowed width
END_VAR
VAR
    nI      : INT;     // 升序循环索引 [索引] / ascending loop index
    nFirst  : INT;     // 首个错误位号 [号] / first error bit index
    nTot    : INT;     // 置位总数 [个] / total set bits
    bPrev   : BOOL;    // 相邻判用的上一位值 / previous bit value
    bCur    : BOOL;    // 相邻判用的本位值 / current bit value
    bExpect : BOOL;    // 位图期望值 / expected bit value
    wBit    : WORD;    // 逐位掩码变量，SHL 首参 [位图] / shifting mask variable
END_VAR
FC_DL_ThermometerMonoChk := -1;    // 返回值预置合法 -1 / preset legal index
nTransCnt := 0;      // 跳变计数预置 / preset transition count
nOnBits := 0;        // 置位总数预置 / preset ones count
bMono := FALSE;      // 单调标志预置 / preset monotonic flag
bOk := FALSE;        // 可用标志预置 / preset usable flag
bBad := FALSE;       // 报错标志预置 / preset reject flag
eErr := 16#0000_0000;    // 码字预置正常 / preset normal code
IF (nWidth < N_WIDTH_MIN) OR (nWidth > N_WIDTH_MAX) THEN
    eErr := 16#0001_0D01;    // 宽度越域码 / width out of range code
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
nFirst := -1;                // 首错位号初始化 / init first error index
nTot := 0;                   // 总数清零 / clear total
bPrev := FALSE;              // 上一位初值 / init previous bit
wBit := WORD#16#0001;        // 首参先赋变量 / assign bit to variable first
(* 第一趟：统计置位总数，为期望位图提供依据 *)
FOR nI := 0 TO 15 DO
    IF (wCode AND wBit) <> WORD#16#0000 THEN
        nTot := nTot + 1;    // 置位总数自增 / increment total
    END_IF
    wBit := SHL(wBit, 1);    // 掩码左移 / advance mask
END_FOR;
nOnBits := nTot;             // 置位总数出口 / ones count output
(* 第二趟：逐位比对期望位图并统计相邻跳变，两趟均为升序单层循环 *)
wBit := WORD#16#0001;        // 复位掩码基值 / reset mask base
FOR nI := 0 TO 15 DO
    bCur := FALSE;           // 本位默认 0 / default current bit
    IF (wCode AND wBit) <> WORD#16#0000 THEN
        bCur := TRUE;        // 本位实际为 1 / actual bit is one
    END_IF
    bExpect := (nI < nTot);  // 期望：前 nTot 位为 1 / expected low run of ones
    IF bCur <> bExpect THEN
        IF nFirst < 0 THEN
            nFirst := nI;    // 记录首个错误位号 / record first error index
        END_IF
    END_IF
    IF nI > 0 THEN
        IF bCur <> bPrev THEN
            nTransCnt := nTransCnt + 1;    // 相邻跳变计数 / count transition
        END_IF
    END_IF
    bPrev := bCur;           // 推进上一位 / advance previous bit
    wBit := SHL(wBit, 1);    // 掩码左移 / advance mask
END_FOR;
bMono := (nFirst < 0);       // 无首错位即单调合法 / legal when no error bit
IF bMono THEN
    bOk := TRUE;             // 结果可用 / result usable
    FC_DL_ThermometerMonoChk := -1;    // 返回合法哨兵 / return legal sentinel
    RETURN;
END_IF
eErr := 16#0001_0D02;        // 首错位定位信息码 / first error located info code
bOk := TRUE;                 // 结果可用(位号有效)/ result usable
FC_DL_ThermometerMonoChk := nFirst;    // 统一出口返回首错位 / single exit first error
END_FUNCTION
