(* ============ DL_Device / FC_DL_SsiPosFieldExtract ============
   功能：从帧按起始位/长度提取位置字段，移位量与掩码恒 < 32(结构性无越界)
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：位 [位]
   口径：字段 = (udFrame >> uStartBit) AND (2^uLen - 1)；起始位 + 长度 <= 32
        由闸保证，故移位量与掩码宽度结构性小于 32，不需要运行时再夹
   手算回代：帧 16#5234，起始 12，长度 5 → (16#5234 >> 12) AND 16#1F = 16#05
        帧 16#5234，起始 0，长度 12 → 16#5234 AND 16#0FFF = 16#0234
   红线：SHL/SHR 首参先赋 DWORD 变量；掩码用循环构造规避 SHL(x,32)
   错误码：0A01 起始位越界 / 0A02 长度越界 / 0A03 起始加长度超 32
   ============================================================ *)
FUNCTION FC_DL_SsiPosFieldExtract : DWORD
VAR_INPUT
    udFrame   : DWORD := DWORD#16#0000_0000;    // 帧原始位串 [位图] / raw frame word
    uStartBit : UINT := 0;                      // 起始位(0 基)[位] / zero based start bit
    uLen      : UINT := 1;                      // 字段长度 [位] / field length
END_VAR
VAR_OUTPUT
    bOk  : BOOL;    // TRUE=字段可用 / TRUE when the field is usable
    bBad : BOOL;    // TRUE=本拍报错 / TRUE when rejected this scan
    eErr : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    N_BITS_MAX : UINT := 32;    // 容器位宽上限 [位] / container width limit
END_VAR
VAR
    uI      : UINT;    // 升序循环索引 [索引] / ascending loop index
    dwBit   : DWORD;   // 逐位变量，SHL 首参 [位图] / shifting bit variable
    dwMask  : DWORD;   // 字段掩码 [位图] / field mask
    dwFld   : DWORD;   // 右移后的字段 [位图] / shifted field
END_VAR
FC_DL_SsiPosFieldExtract := DWORD#16#0000_0000;    // 返回值预置 0 / preset zero field
bOk := FALSE;        // 可用标志预置 / preset usable flag
bBad := FALSE;       // 报错标志预置 / preset reject flag
eErr := 16#0000_0000;    // 码字预置正常 / preset normal code
(* 三个闸：起始位与长度均在 1..32，且起始 + 长度不越过容器 *)
IF uStartBit > 31 THEN
    eErr := 16#0003_0A01;    // 起始位越界码 / start bit out of range
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
IF (uLen < 1) OR (uLen > 32) THEN
    eErr := 16#0003_0A02;    // 长度越界码 / field length out of range
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
IF (uStartBit + uLen) > N_BITS_MAX THEN
    eErr := 16#0003_0A03;    // 起始加长度越界码 / start plus length overflow
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
(* 掩码逐位构造：长度可达 32，故不用 SHL(x,32) *)
dwMask := DWORD#16#0000_0000;    // 掩码清零 / clear mask
dwBit := DWORD#16#0000_0001;     // 首参先赋变量 / assign bit to variable first
FOR uI := 0 TO 31 DO
    IF uI < uLen THEN
        dwMask := dwMask OR dwBit;    // 掩码铺满字段宽度 / fill field width
    END_IF
    dwBit := SHL(dwBit, 1);           // 逐位左移 / advance bit
END_FOR;
dwFld := udFrame;                        // 帧入移位变量 / load frame into variable
dwFld := SHR(dwFld, uStartBit);          // 右移到字段起点，首参变量 R[S]
FC_DL_SsiPosFieldExtract := dwFld AND dwMask;    // 统一出口唯一裁定 / single exit
bOk := TRUE;                                    // 字段可用 / field usable
END_FUNCTION
