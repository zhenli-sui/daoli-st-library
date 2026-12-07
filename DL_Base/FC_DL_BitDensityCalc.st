(* ============ DL_Base / FC_DL_BitDensityCalc ============
   功能：置位密度 = popcount / 有效宽度，宽度 0 闸防除零
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：计数 [个]，宽度 [位]，密度 [无量纲 0..1]
   非有限不可达声明：分子为整数计数、分母为已闸为正的整数宽度，
        实数除法不可能产生 NaN 或 Inf；仍保留一次结果有限性复检作为兜底，
        以覆盖未来平台实现差异(不宣称"绝不可能")
   手算回代：16#00FF，宽度 16 → 8/16 = 0.5
        16#FFFF，宽度 16 → 1.0；16#0000，宽度 16 → 0.0
        宽度 0 → 除零闸命中，密度回 0.0 并报组态码
   红线：SHL 首参先赋 WORD 变量；R10 用 INT_TO_REAL 显式转换
   错误码：1001 宽度越域 / 1002 密度非有限兜底
   ============================================================ *)
FUNCTION FC_DL_BitDensityCalc : REAL
VAR_INPUT
    wWord  : WORD := WORD#16#0000;    // 待统计字 [位图] / word under inspection
    nWidth : INT := 16;               // 有效宽度 [位] / effective width in bits
END_VAR
VAR_OUTPUT
    nPopCnt : INT;     // 置位个数 [个] / population count
    bOk     : BOOL;    // TRUE=密度可用 / TRUE when density usable
    bBad    : BOOL;    // TRUE=本拍报错 / TRUE when rejected this scan
    eErr    : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    N_WIDTH_MIN : INT := 1;     // 允许最小宽度 [位] / minimum allowed width
    N_WIDTH_MAX : INT := 16;    // 允许最大宽度 [位] / maximum allowed width
END_VAR
VAR
    nI    : INT;     // 升序循环索引 [索引] / ascending loop index
    nCnt  : INT;     // 置位计数 [个] / set bit count
    wProbe : WORD;   // 逐位探针变量，SHL 首参 [位图] / shifting probe variable
    _fDen : REAL;    // 宽度实数化分母 [位] / width as real denominator
    _fDen2 : REAL;   // 密度结果 [无量纲] / density value
END_VAR
FC_DL_BitDensityCalc := 0.0;    // 返回值预置安全零 / preset safe zero
nPopCnt := 0;        // 计数出口预置 / preset population count
bOk := FALSE;        // 可用标志预置 / preset usable flag
bBad := FALSE;       // 报错标志预置 / preset reject flag
eErr := 16#0000_0000;    // 码字预置正常 / preset normal code
(* 宽度闸：宽度 0 直接判组态错，不做 0/0 运算 R4 *)
IF (nWidth < N_WIDTH_MIN) OR (nWidth > N_WIDTH_MAX) THEN
    eErr := 16#0001_1001;    // 宽度越域码 / width out of range code
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;                  // 出口保持 0.0 / keep safe zero
END_IF
nCnt := 0;                   // 计数清零 / clear count
wProbe := WORD#16#0001;      // 首参先赋变量 / assign probe to variable first
FOR nI := 0 TO 15 DO
    IF (wWord AND wProbe) <> WORD#16#0000 THEN
        nCnt := nCnt + 1;    // 置位计数自增 / increment count
    END_IF
    wProbe := SHL(wProbe, 1);    // 探针左移 / advance probe
END_FOR;
nPopCnt := nCnt;                        // 计数出口 / population count output
_fDen := INT_TO_REAL(nWidth);           // 分母实数化 / denominator as real
_fDen2 := INT_TO_REAL(nCnt) / _fDen;    // 密度 [无量纲] / density
IF (_fDen2 <> _fDen2) OR ((_fDen2 - _fDen2) <> 0.0)
   OR (_fDen2 < 0.0) OR (_fDen2 > 1.0) THEN
    eErr := 16#0001_1002;    // 密度非有限或越域兜底码 / non-finite density fallback
    bBad := TRUE;            // 置报错标志 / set reject flag
    FC_DL_BitDensityCalc := 0.0;    // 出口写安全值 / write safe value
    RETURN;
END_IF
FC_DL_BitDensityCalc := _fDen2;    // 统一出口唯一裁定 / single final exit
bOk := TRUE;                       // 密度可用 / density usable
END_FUNCTION
