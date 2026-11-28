(* ============ DL_Base / FC_DL_OneHotMultiChk ============
   功能：掩码内独热数校验，返回实际置位数并与期望数比对，掩码取反闸
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：计数 [个]
   口径：只统计 (wWord AND wMask) 内的置位数，掩码外位置位一律不计；
        掩码全 0 不可用(取反后全 1，检查域为空)，掩码全 1 亦判取反闸命中
   手算回代：wWord=16#0005，wMask=16#000F → 域内 2 个，期望 2 → bMatch=TRUE
        wWord=16#0005，wMask=16#0001 → 域内 1 个，期望 2 → bMatch=FALSE
        期望 1 时同样 bMatch=FALSE，故需按期望数配比配置
   红线：SHL 首参先赋 WORD 变量；循环升序 16 次；掩码反序独立码位
   错误码：0A01 掩码为 0 / 0A02 掩码全 1 取反为空 / 0A03 期望数与域容量矛盾
   ============================================================ *)
FUNCTION FC_DL_OneHotMultiChk : INT
VAR_INPUT
    wWord   : WORD := WORD#16#0000;   // 待检查字 [位图] / word under check
    wMask   : WORD := WORD#16#FFFF;   // 检查掩码 [位图] / inspection mask
    nExpect : INT := 1;               // 期望置位数 [个] / expected hot count
END_VAR
VAR_OUTPUT
    bMatch   : BOOL;    // TRUE=实际数等于期望数 / TRUE when counts match
    bMaskBad : BOOL;    // TRUE=掩码取反闸命中 / TRUE when mask inverted gate hit
    bOk      : BOOL;    // TRUE=校验结果可用 / TRUE when check usable
    bBad     : BOOL;    // TRUE=本拍报错 / TRUE when rejected this scan
    eErr     : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    W_MASK_ALL : WORD := WORD#16#FFFF;    // 全置位掩码 [位图] / all ones mask
END_VAR
VAR
    nI     : INT;     // 升序循环索引 [索引] / ascending loop index
    nCnt   : INT;     // 域内置位数 [个] / hot count inside the mask
    wProbe : WORD;    // 逐位探针变量，SHL 首参 [位图] / shifting probe variable
END_VAR
FC_DL_OneHotMultiChk := 0;    // 返回值预置 0 / preset zero count
bMatch := FALSE;      // 比对标志预置 / preset match flag
bMaskBad := FALSE;    // 掩码闸标志预置 / preset mask gate flag
bOk := FALSE;         // 可用标志预置 / preset usable flag
bBad := FALSE;        // 报错标志预置 / preset reject flag
eErr := 16#0000_0000;    // 码字预置正常 / preset normal code
(* 掩码取反闸：全 0 掩码检查域为空，全 1 掩码取反为空，两者均无检查意义 *)
IF wMask = WORD#16#0000 THEN
    bMaskBad := TRUE;        // 置掩码闸标志 / set mask gate flag
    eErr := 16#0001_0A01;    // 掩码为 0 码 / zero mask code
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
IF wMask = W_MASK_ALL THEN
    bMaskBad := TRUE;        // 置掩码闸标志 / set mask gate flag
    eErr := 16#0001_0A02;    // 掩码全 1 码 / all ones mask code
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
(* 期望数闸：负期望无意义，超过域容量永远不可能匹配 *)
IF (nExpect < 0) OR (nExpect > 16) THEN
    eErr := 16#0001_0A03;    // 期望数矛盾码 / expectation contradictory
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
nCnt := 0;                   // 域内计数清零 / clear count
wProbe := WORD#16#0001;      // 首参先赋变量 / assign probe to variable first
FOR nI := 0 TO 15 DO
    IF ((wWord AND wMask) AND wProbe) <> WORD#16#0000 THEN
        nCnt := nCnt + 1;    // 域内置位计数 / count hot bit inside mask
    END_IF
    wProbe := SHL(wProbe, 1);    // 探针左移一位 / advance probe by one bit
END_FOR;
bMatch := (nCnt = nExpect);      // 实际数与期望数比对 / compare counts
FC_DL_OneHotMultiChk := nCnt;    // 统一出口返回实际置位数 / single exit count
bOk := TRUE;                     // 校验可用 / check usable
END_FUNCTION
