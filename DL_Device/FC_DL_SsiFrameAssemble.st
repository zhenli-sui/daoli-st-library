(* ============ DL_Device / FC_DL_SsiFrameAssemble ============
   功能：单圈/多圈字段按位宽拼帧，SHL 首参先赋 DWORD 变量，溢出置 bOverflow
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：位 [位]
   帧结构：拼帧结果为 udMulti << uSingleBits OR 单圈字段(单圈占低位)
        多圈字段超过其位宽或总位宽超过 32 均判溢出，绝不静默截断
   手算回代：单圈 16#1234(12 位 → 掩蔽后 16#0234)，多圈 16#05(5 位)
        拼帧 = 05 << 12 OR 0234 = 16#5234，总位宽 17 <= 32 不溢出
        若多圈 16#25(6 位容器装 5 位字段)→ 越宽，bOverflow=TRUE
   红线：SHL 首参先赋 DWORD 变量(禁字面量)；总位宽 32 闸；掩码由循环构造
   错误码：0901 位宽越域 / 0902 总位宽溢出 / 0903 字段值超出自身位宽
   ============================================================ *)
FUNCTION FC_DL_SsiFrameAssemble : DWORD
VAR_INPUT
    udSingle    : DWORD := DWORD#16#0000_0000;    // 单圈字段 [位图] / single turn field
    uSingleBits : UINT := 12;                     // 单圈位宽 [位] / single turn width
    udMulti     : DWORD := DWORD#16#0000_0000;    // 多圈字段 [位图] / multi turn field
    uMultiBits  : UINT := 5;                      // 多圈位宽 [位] / multi turn width
END_VAR
VAR_OUTPUT
    bOverflow : BOOL;    // TRUE=字段或总位宽溢出 / TRUE when overflow detected
    bOk       : BOOL;    // TRUE=拼帧结果可用 / TRUE when the frame is usable
    bBad      : BOOL;    // TRUE=本拍报错 / TRUE when rejected this scan
    eErr      : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    N_BITS_MAX : UINT := 32;    // 容器位宽上限 [位] / container width limit
END_VAR
VAR
    uI      : UINT;    // 升序循环索引 [索引] / ascending loop index
    nTot    : UINT;    // 总位宽 [位] / total frame width
    dwBit   : DWORD;   // 逐位变量，SHL/SHR 首参 [位图] / shifting bit variable
    dwMask  : DWORD;   // 单圈字段掩码 [位图] / single turn mask
    dwHigh  : DWORD;   // 多圈上界(2^n)[位图] / multi turn upper bound
    dwUp    : DWORD;   // 移位后高位字段 [位图] / shifted high field
    dwFrame : DWORD;   // 拼帧结果 [位图] / assembled frame
END_VAR
FC_DL_SsiFrameAssemble := DWORD#16#0000_0000;    // 返回值预置 0 / preset zero frame
bOverflow := FALSE;   // 溢出标志预置 / preset overflow flag
bOk := FALSE;         // 可用标志预置 / preset usable flag
bBad := FALSE;        // 报错标志预置 / preset reject flag
eErr := 16#0000_0000; // 码字预置正常 / preset normal code
(* 位宽闸：两个字段位宽均须在 1..31，总位宽不超过 32 *)
IF (uSingleBits < 1) OR (uSingleBits > 31) OR (uMultiBits < 1) OR (uMultiBits > 31) THEN
    eErr := 16#0003_0901;    // 位宽越域码 / field width out of range
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
nTot := uSingleBits + uMultiBits;
IF nTot > N_BITS_MAX THEN
    bOverflow := TRUE;       // 总位宽溢出 / total width overflow
    eErr := 16#0003_0902;    // 总位宽溢出码 / total width overflow code
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
(* 掩码与上界由逐位循环构造，规避 SHL(x,32) 跨平台未定义 *)
dwMask := DWORD#16#0000_0000;    // 单圈掩码清零 / clear single mask
dwHigh := DWORD#16#0000_0000;    // 多圈上界清零 / clear multi bound
dwBit := DWORD#16#0000_0001;     // 首参先赋变量 / assign bit to variable first
FOR uI := 0 TO 31 DO
    IF uI < uSingleBits THEN
        dwMask := dwMask OR dwBit;    // 单圈掩码按位铺满 / fill single mask
    END_IF
    IF uI < uMultiBits THEN
        dwHigh := dwHigh OR dwBit;    // 多圈上界按位铺满 / fill multi bound
    END_IF
    dwBit := SHL(dwBit, 1);           // 逐位左移 / advance bit
END_FOR;
IF (udSingle AND (NOT dwMask)) <> DWORD#16#0000_0000 THEN
    bOverflow := TRUE;       // 单圈字段越出自身位宽 / single field overflows width
    eErr := 16#0003_0903;    // 字段越宽码 / field overflows its width
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
IF udMulti > dwHigh THEN
    bOverflow := TRUE;       // 多圈字段越出自身位宽 / multi field overflows width
    eErr := 16#0003_0903;    // 字段越宽码 / field overflows its width
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
dwUp := udMulti;                                   // 高位字段入移位变量 / load high field
dwUp := SHL(dwUp, uSingleBits);                    // 左移单圈位宽，首参变量 R[S]
dwFrame := dwUp OR (udSingle AND dwMask);          // 低位并入单圈字段 / merge low field
FC_DL_SsiFrameAssemble := dwFrame;                 // 统一出口唯一裁定 / single exit
bOk := TRUE;                                       // 拼帧可用 / frame usable
END_FUNCTION
