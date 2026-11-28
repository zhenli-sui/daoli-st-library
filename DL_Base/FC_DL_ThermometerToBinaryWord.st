(* ============ DL_Base / FC_DL_ThermometerToBinaryWord ============
   功能：温度计码 → 序号；断码(非连续)报 bBroken 并回最后一个连续位
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：序号 [号]，位宽 [位]
   口径：序号 0 基，等于"从 LSB 起连续 1 的个数减一"；低位起连续 1 由 LSB 向 MSB 判
        断码定义为"出现 0 之后又出现 1"，此时返回最后连续位号并置 bBroken，
        禁止取最高置位位号冒充(那是 FC_DL_PriorityEncodeWord 的语义)
   手算回代：16#0007 → 连续 3 个 1 → 序号 2，bBroken=FALSE
        16#000B(位 0/1/3 置位)→ 序号 1，bBroken=TRUE
        16#0000 → 无不连续之外的问题，序号 -1 并报零热码
   红线：SHL 首参先赋 WORD 变量；循环升序 16 次封顶；位宽越域独立码位
   错误码：0C01 宽度越域 / 0C02 零热无可换算 / 0C03 断码(信息级)
   ============================================================ *)
FUNCTION FC_DL_ThermometerToBinaryWord : INT
VAR_INPUT
    wCode  : WORD := WORD#16#0000;    // 温度计码 [位图] / thermometer code word
    nWidth : INT := 16;               // 有效宽度 [位] / effective width in bits
END_VAR
VAR_OUTPUT
    bBroken : BOOL;    // TRUE=非连续断码 / TRUE when the code is not contiguous
    nOnBits : INT;     // 置位总数 [个] / total number of set bits
    bOk     : BOOL;    // TRUE=序号有效 / TRUE when index valid
    bBad    : BOOL;    // TRUE=本拍报错 / TRUE when rejected this scan
    eErr    : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    N_WIDTH_MIN : INT := 1;     // 允许最小宽度 [位] / minimum allowed width
    N_WIDTH_MAX : INT := 16;    // 允许最大宽度 [位] / maximum allowed width
END_VAR
VAR
    nI     : INT;     // 升序循环索引 [索引] / ascending loop index
    nIdx   : INT;     // 最后连续位号 [号] / last contiguous bit index
    nTot   : INT;     // 置位总数 [个] / total set bits
    bGap   : BOOL;    // 已出现 0 的断区标志 / gap flag after the first zero
    wBit   : WORD;    // 逐位掩码变量，SHL 首参 [位图] / shifting mask variable
END_VAR
FC_DL_ThermometerToBinaryWord := -1;    // 返回值预置无效 / preset invalid index
bBroken := FALSE;    // 断码标志预置 / preset broken flag
nOnBits := 0;        // 置位总数预置 / preset ones count
bOk := FALSE;        // 可用标志预置 / preset usable flag
bBad := FALSE;       // 报错标志预置 / preset reject flag
eErr := 16#0000_0000;    // 码字预置正常 / preset normal code
(* 宽度闸 *)
IF (nWidth < N_WIDTH_MIN) OR (nWidth > N_WIDTH_MAX) THEN
    eErr := 16#0001_0C01;    // 宽度越域码 / width out of range code
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
nIdx := -1;                  // 最后连续位号初始化 / init last contiguous index
nTot := 0;                   // 总数清零 / clear total
bGap := FALSE;               // 断区标志清零 / clear gap flag
wBit := WORD#16#0001;        // 首参先赋变量 / assign bit to variable first
(* 单趟升序 16 次：先判断区，再判置位，最后左移掩码 *)
FOR nI := 0 TO 15 DO
    IF (wCode AND wBit) <> WORD#16#0000 THEN
        nTot := nTot + 1;            // 置位总数自增 / increment total
        IF nIdx < 0 THEN
            nIdx := nI;              // 首个置位即位号 / first set bit defines index
        ELSIF NOT bGap THEN
            nIdx := nI;              // 连续段内继续推进 / advance inside contiguous run
        ELSE
            bBroken := TRUE;         // 断区后再置位即断码 / set bit after gap is broken
        END_IF
    ELSE
        IF nIdx >= 0 THEN
            bGap := TRUE;            // 连续段结束，进入断区 / contiguous run ended
        END_IF
    END_IF
    wBit := SHL(wBit, 1);            // 掩码左移一位 / advance mask by one bit
END_FOR;
nOnBits := nTot;                     // 置位总数出口 / ones count output
IF nTot = 0 THEN
    eErr := 16#0001_0C02;            // 零热码 / zero hot code
    bBad := TRUE;                    // 置报错标志 / set reject flag
    FC_DL_ThermometerToBinaryWord := -1;    // 返回无效序号 / return invalid index
    RETURN;
END_IF
IF bBroken THEN
    eErr := 16#0001_0C03;            // 断码信息码，仍返回最后连续位 / broken info code
END_IF
bOk := TRUE;                             // 序号有效 / index valid
FC_DL_ThermometerToBinaryWord := nIdx;   // 统一出口返回序号 / single exit index
END_FUNCTION
