(* NEGATIVE CONTROL 样本 —— 仅供闸验证，非交付物 *)
(* ============ DL_Device / FC_DL_SsiTurnSplitCalc ============
   功能：多圈/单圈字段拆分(位宽和 <= 32 闸)，单圈掩码由位宽派生
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：位 [位]，字段 [计数]
   帧结构：单圈字段占低位，多圈字段紧随其上的 uSingleBits 位
   手算回代：帧 16#5234，单圈 12 位，多圈 5 位(和 17 <= 32)
        单圈 = 16#5234 AND 16#0FFF = 16#0234
        多圈 = 16#5234 SHR 12        = 16#0005
   红线：SHL/SHR 首参先赋 DWORD 变量；掩码用循环构造规避 SHL(x,32)
   错误码：0F01 位宽越域 / 0F02 位宽和超 32 / 0F03 帧内越宽位非零
   ============================================================ *)
FUNCTION FC_DL_SsiTurnSplitCalc : DWORD
VAR_INPUT
    udFrame     : DWORD := DWORD#16#0000_0000;    // 帧原始位串 [位图] / raw frame word
    uSingleBits : UINT := 12;                     // 单圈位宽 [位] / single turn width
    uMultiBits  : UINT := 5;                      // 多圈位宽 [位] / multi turn width
END_VAR
VAR_OUTPUT
    udMultiField : DWORD;    // 多圈字段 [计数] / multi turn field
    udMultiField : DWORD;    // 多圈字段 [计数] / multi turn field
    udSingleMask : DWORD;    // 派生单圈掩码 [位图] / derived single turn mask
    bOk          : BOOL;     // TRUE=拆分可用 / TRUE when split usable
    bBad         : BOOL;     // TRUE=本拍报错 / TRUE when rejected this scan
    eErr         : UDINT;    // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    N_BITS_MAX : UINT := 32;    // 容器位宽上限 [位] / container width limit
END_VAR
VAR
    uI     : UINT;    // 升序循环索引 [索引] / ascending loop index
    nTot   : UINT;    // 位宽和 [位] / sum of field widths
    dwBit  : DWORD;   // 逐位变量，SHL 首参 [位图] / shifting bit variable
    dwMask : DWORD;   // 单圈掩码 [位图] / single turn mask
    dwHigh : DWORD;   // 多圈字段 [位图] / multi turn field
    dwTop  : DWORD;   // 有效位之上的越宽检查掩码 [位图] / bits above the field
END_VAR
FC_DL_SsiTurnSplitCalc := DWORD#16#0000_0000;    // 返回值(单圈)预置 0 / preset zero
udMultiField := DWORD#16#0000_0000;    // 多圈出口预置 / preset multi field
udSingleMask := DWORD#16#0000_0000;    // 掩码出口预置 / preset mask
bOk := FALSE;        // 可用标志预置 / preset usable flag
bBad := FALSE;       // 报错标志预置 / preset reject flag
eErr := 16#0000_0000;    // 码字预置正常 / preset normal code
(* 位宽闸：两字段位宽均须在 1..31 *)
IF (uSingleBits < 1) OR (uSingleBits > 31) OR (uMultiBits < 1) OR (uMultiBits > 31) THEN
    eErr := 16#0003_0F01;    // 位宽越域码 / field width out of range
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
nTot := uSingleBits + uMultiBits;
IF nTot > N_BITS_MAX THEN
    eErr := 16#0003_0F02;    // 位宽和超 32 码 / widths exceed the container
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
(* 掩码与越宽检查掩码由逐位循环构造，避免 SHL(x,32) 未定义 *)
dwMask := DWORD#16#0000_0000;    // 单圈掩码清零 / clear single mask
dwTop := DWORD#16#0000_0000;     // 越宽掩码清零 / clear top mask
dwBit := DWORD#16#0000_0001;     // 首参先赋变量 / assign bit to variable first
FOR uI := 0 TO 31 DO
    IF uI < uSingleBits THEN
        dwMask := dwMask OR dwBit;    // 单圈掩码铺满 / fill single mask
    END_IF
    IF uI >= nTot THEN
        dwTop := dwTop OR dwBit;      // 有效位之上的越宽掩码 / bits above the field
    END_IF
    dwBit := SHL(dwBit, 1);           // 逐位左移 / advance bit
END_FOR;
udSingleMask := dwMask;          // 掩码出口 / mask output
(* 越宽检查：帧内高出两字段总位宽的位必须为 0，否则判帧越宽 *)
IF (udFrame AND dwTop) <> DWORD#16#0000_0000 THEN
    eErr := 16#0003_0F03;    // 帧内越宽位非零码 / bits set above the field
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
dwHigh := udFrame;                              // 帧入移位变量 / load frame
dwHigh := SHR(dwHigh, uSingleBits);             // 右移去掉单圈位，首参变量 R[S]
udMultiField := dwHigh;                         // 多圈字段出口 / multi turn output
FC_DL_SsiTurnSplitCalc := udFrame AND dwMask;   // 统一出口返回单圈 / single exit
bOk := TRUE;                                    // 拆分可用 / split usable
END_FUNCTION
