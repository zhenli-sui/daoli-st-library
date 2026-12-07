(* ============ DL_Base / FC_DL_OneHotDecodeWord ============
   功能：独热字 → 0 基位号；零热与多热双出口显式报错(不静默取优先位)
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：位号 [号]，位宽 [位]
   口径：位号 0 基；零热与多热均返回 -1 并置独立标志，绝不返回优先位
        (FC_DL_PriorityEncodeWord 才是"多热取一"语义，本件与之分工不同)
   手算回代：16#0001 → 0；16#8000 → 15；16#0020 → 5
        16#0000 → bZeroHot=TRUE，返回 -1；16#0003 → bMultiHot=TRUE，返回 -1
   红线：SHL 首参先赋 WORD 变量；循环升序 16 次封顶无死循环；越宽位独立报错
   错误码：0901 宽度越域 / 0902 零热 / 0903 多热 / 0904 置位越出有效宽度
   ============================================================ *)
FUNCTION FC_DL_OneHotDecodeWord : INT
VAR_INPUT
    wWord  : WORD := WORD#16#0000;    // 待解码字 [位图] / word to decode
    nWidth : INT := 16;               // 有效宽度 [位] / effective width in bits
END_VAR
VAR_OUTPUT
    nHotCnt  : INT;     // 置位个数 [个] / number of set bits
    bZeroHot : BOOL;    // TRUE=零热 / TRUE when no bit set
    bMultiHot : BOOL;   // TRUE=多热 / TRUE when more than one bit set
    bOk      : BOOL;    // TRUE=位号有效 / TRUE when index valid
    bBad     : BOOL;    // TRUE=本拍报错 / TRUE when rejected this scan
    eErr     : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    N_WIDTH_MIN : INT := 1;     // 允许最小宽度 [位] / minimum allowed width
    N_WIDTH_MAX : INT := 16;    // 允许最大宽度 [位] / maximum allowed width
END_VAR
VAR
    nI      : INT;     // 升序循环索引 [索引] / ascending loop index
    nFirst  : INT;     // 首个置位位号 [号] / first set bit index
    wMask   : WORD;    // 逐位掩码变量，SHL 首参 [位图] / shifting mask variable
END_VAR
FC_DL_OneHotDecodeWord := -1;    // 返回值预置无效 -1 / preset invalid index
nHotCnt := 0;        // 置位个数预置 / preset hot count
bZeroHot := FALSE;   // 零热标志预置 / preset zero hot flag
bMultiHot := FALSE;  // 多热标志预置 / preset multi hot flag
bOk := FALSE;        // 可用标志预置 / preset usable flag
bBad := FALSE;       // 报错标志预置 / preset reject flag
eErr := 16#0000_0000;    // 码字预置正常 / preset normal code
(* 宽度闸：越域直接报错，不按 16 位硬解 *)
IF (nWidth < N_WIDTH_MIN) OR (nWidth > N_WIDTH_MAX) THEN
    eErr := 16#0001_0901;    // 宽度越域码 / width out of range code
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;                  // 返回 -1 / return invalid
END_IF
nFirst := -1;                // 首位置号初始化 / init first index
wMask := WORD#16#0001;       // 首参先赋变量 / assign mask to variable first
(* 单趟升序 16 次：统计置位数并记录首个置位位号，无嵌套循环 *)
FOR nI := 0 TO 15 DO
    IF (wWord AND wMask) <> WORD#16#0000 THEN
        nHotCnt := nHotCnt + 1;    // 置位计数 / count set bit
        IF nFirst < 0 THEN
            nFirst := nI;          // 记录首个置位 / record first set bit
        END_IF
    END_IF
    wMask := SHL(wMask, 1);        // 掩码左移一位 / advance mask by one bit
END_FOR;
(* 三分支互斥：零热、多热、恰好单热，各自独立码位 R190 *)
IF nHotCnt = 0 THEN
    bZeroHot := TRUE;        // 零热标志 / zero hot flag
    eErr := 16#0001_0902;    // 零热码 / zero hot code
    bBad := TRUE;            // 置报错标志 / set reject flag
    FC_DL_OneHotDecodeWord := -1;    // 返回无效位号 / return invalid index
    RETURN;
END_IF
IF nHotCnt > 1 THEN
    bMultiHot := TRUE;       // 多热标志 / multi hot flag
    eErr := 16#0001_0903;    // 多热码 / multi hot code
    bBad := TRUE;            // 置报错标志 / set reject flag
    FC_DL_OneHotDecodeWord := -1;    // 返回无效位号 / return invalid index
    RETURN;
END_IF
(* 单热：置位必须落在有效宽度内，越宽说明掩码与宽度不一致 *)
IF nFirst >= nWidth THEN
    eErr := 16#0001_0904;    // 越宽置位码 / bit beyond effective width
    bBad := TRUE;            // 置报错标志 / set reject flag
    FC_DL_OneHotDecodeWord := -1;    // 返回无效位号 / return invalid index
    RETURN;
END_IF
bOk := TRUE;                             // 位号有效 / index valid
FC_DL_OneHotDecodeWord := nFirst;        // 统一出口返回位号 / single exit index
END_FUNCTION
