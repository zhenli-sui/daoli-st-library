(* ============ DL_Base / FC_DL_OneHotStairPairCalc ============
   功能：单热位 → 上/下阶梯掩码对(累加掩码 + 累减掩码)
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：位号 [号](0 基)，掩码 [位图]
   口径：上阶梯掩码 = 位 0..idx 全 1(含本位，向 LSB 累加)；
        下阶梯掩码 = 位 idx..15 全 1(含本位，向 MSB 累减)；
        两者交集恰为单热位本身，可作上下限包络的构造基元
   手算回代：16#0008(位 3)→ 上阶梯 16#000F，下阶梯 16#FFF8
        16#0001(位 0)→ 上阶梯 16#0001，下阶梯 16#FFFF
        16#8000(位 15)→ 上阶梯 16#FFFF，下阶梯 16#8000
        16#0003(多热)→ 双掩码均回 0 并报多热码
   红线：SHL 首参先赋 WORD 变量；零热与多热分别报错不静默取优先位
   错误码：0E01 零热 / 0E02 多热
   ============================================================ *)
FUNCTION FC_DL_OneHotStairPairCalc : WORD
VAR_INPUT
    wOneHot : WORD := WORD#16#0000;    // 单热位字 [位图] / single hot bit word
END_VAR
VAR_OUTPUT
    wDnMask : WORD;    // 下阶梯掩码(含本位向 MSB)[位图] / descending stair mask
    nBitIdx : INT;     // 解出的位号 [号] / decoded bit index
    bZeroHot : BOOL;   // TRUE=零热 / TRUE when no bit set
    bMultiHot : BOOL;  // TRUE=多热 / TRUE when more than one bit set
    bOk       : BOOL;  // TRUE=双掩码可用 / TRUE when both masks usable
    bBad      : BOOL;  // TRUE=本拍报错 / TRUE when rejected this scan
    eErr      : UDINT; // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR
    nI     : INT;     // 升序循环索引 [索引] / ascending loop index
    nCnt   : INT;     // 置位个数 [个] / number of set bits
    nIdx   : INT;     // 位号缓存 [号] / cached bit index
    wProbe : WORD;    // 逐位探针变量，SHL 首参 [位图] / shifting probe variable
    wUp    : WORD;    // 上阶梯掩码 [位图] / ascending stair mask
END_VAR
FC_DL_OneHotStairPairCalc := WORD#16#0000;    // 返回值(上阶梯)预置 0 / preset zero
wDnMask := WORD#16#0000;    // 下阶梯掩码预置 / preset descending mask
nBitIdx := -1;              // 位号预置无效 / preset invalid index
bZeroHot := FALSE;          // 零热标志预置 / preset zero hot flag
bMultiHot := FALSE;         // 多热标志预置 / preset multi hot flag
bOk := FALSE;               // 可用标志预置 / preset usable flag
bBad := FALSE;              // 报错标志预置 / preset reject flag
eErr := 16#0000_0000;       // 码字预置正常 / preset normal code
(* 第一趟：统计置位数并记录位号，判定零热与多热 *)
nCnt := 0;                   // 计数清零 / clear count
nIdx := -1;                  // 位号初始化 / init bit index
wProbe := WORD#16#0001;      // 首参先赋变量 / assign probe to variable first
FOR nI := 0 TO 15 DO
    IF (wOneHot AND wProbe) <> WORD#16#0000 THEN
        nCnt := nCnt + 1;    // 置位计数 / count set bit
        nIdx := nI;          // 记录位号(多热时以末位为准，但后面会报错)
    END_IF
    wProbe := SHL(wProbe, 1);    // 探针左移 / advance probe
END_FOR;
IF nCnt = 0 THEN
    bZeroHot := TRUE;        // 零热标志 / zero hot flag
    eErr := 16#0001_0E01;    // 零热码 / zero hot code
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
IF nCnt > 1 THEN
    bMultiHot := TRUE;       // 多热标志 / multi hot flag
    eErr := 16#0001_0E02;    // 多热码 / multi hot code
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
nBitIdx := nIdx;             // 位号出口 / bit index output
(* 第二趟：按位号构造两级阶梯，累加与累减同源同趟 *)
wUp := WORD#16#0000;         // 上阶梯清零 / clear ascending mask
wDnMask := WORD#16#0000;     // 下阶梯清零 / clear descending mask
wProbe := WORD#16#0001;      // 复位探针 / reset probe
FOR nI := 0 TO 15 DO
    IF nI <= nIdx THEN
        wUp := wUp OR wProbe;        // 位 0..idx 累加 / accumulate low side
    END_IF
    IF nI >= nIdx THEN
        wDnMask := wDnMask OR wProbe;    // 位 idx..15 累减 / accumulate high side
    END_IF
    wProbe := SHL(wProbe, 1);    // 探针左移 / advance probe
END_FOR;
FC_DL_OneHotStairPairCalc := wUp;    // 统一出口返回上阶梯 / single exit upper mask
bOk := TRUE;                         // 双掩码可用 / both masks usable
END_FUNCTION
