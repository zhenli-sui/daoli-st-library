(* ============ DL_Base / FC_DL_OneHotEncodeWord ============
   功能：0 基位号 → 独热字(有效宽度 1..16)，越界置 bOk=FALSE 并返回 0
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：位号 [号]，位宽 [位]
   口径：位号 0 基(与 FC_DL_PriorityEncodeWord 的 1 基口径相反，不可混用)
   手算回代：nBitIdx=0,nWidth=16 → 16#0001；nBitIdx=15 → 16#8000
        nBitIdx=3,nWidth=4 → 16#0008；nBitIdx=4,nWidth=4 → 越界返回 0
   红线：SHL 首参先赋 WORD 变量(禁字面量，防推成 DINT 报 E062/E067)；
        宽度越界与位号越界分别独立码位，不静默取 0 号位
   错误码：0801 宽度越域 / 0802 位号越域
   ============================================================ *)
FUNCTION FC_DL_OneHotEncodeWord : WORD
VAR_INPUT
    nBitIdx : INT := 0;      // 0 基位号 [号] / zero based bit index
    nWidth  : INT := 16;     // 有效宽度 [位] / effective width in bits
END_VAR
VAR_OUTPUT
    bOk  : BOOL;    // TRUE=独热字有效 / TRUE when one hot word valid
    bBad : BOOL;    // TRUE=本拍报错 / TRUE when rejected this scan
    eErr : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    N_WIDTH_MIN : INT := 1;     // 允许最小宽度 [位] / minimum allowed width
    N_WIDTH_MAX : INT := 16;    // 允许最大宽度 [位] / maximum allowed width
END_VAR
VAR
    wTmp : WORD;    // 移位首参变量 [位图] / shift argument variable, never a literal
END_VAR
FC_DL_OneHotEncodeWord := WORD#16#0000;    // 返回值预置 0 / preset zero word
bOk := FALSE;      // 可用标志预置 / preset usable flag
bBad := FALSE;      // 报错标志预置 / preset reject flag
eErr := 16#0000_0000;    // 码字预置正常 / preset normal code
(* 宽度闸：1..16 才有意义，0 宽与超宽都是组态错误 *)
IF (nWidth < N_WIDTH_MIN) OR (nWidth > N_WIDTH_MAX) THEN
    eErr := 16#0001_0801;    // 宽度越域码 / width out of range code
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;                  // 返回 0 / return zero
END_IF
(* 位号闸：0 基且必须落在有效宽度内，禁止静默夹取 *)
IF (nBitIdx < 0) OR (nBitIdx >= nWidth) THEN
    eErr := 16#0001_0802;    // 位号越域码 / index out of range code
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;                  // 返回 0 / return zero
END_IF
wTmp := WORD#16#0001;                // 首参先赋变量 R[S] / assign base to variable first
wTmp := SHL(wTmp, nBitIdx);          // 位号 < 16 结构性安全 / shift amount below 16
FC_DL_OneHotEncodeWord := wTmp;      // 统一出口唯一裁定 / single final exit
bOk := TRUE;                         // 结果有效 / result valid
END_FUNCTION
