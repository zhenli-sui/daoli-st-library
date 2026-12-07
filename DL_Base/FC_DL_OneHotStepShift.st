(* ============ DL_Base / FC_DL_OneHotStepShift ============
   功能：独热位单步移(可回绕/可饱和)，边界标志
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：位号 [号](0 基)，位宽 [位]
   口径：单步量恒 1，先赋给变量 nStep 再参与位号运算；
        移出 [0, nWidth-1] 时按 bWrap 二选一：回绕到对端或饱和在边界位
   手算回代：16#0008(位 3)，宽 8，向上 → 位 4 = 16#0010，未到边界
        16#0080(位 7)，宽 8，向上且饱和 → 保持位 7，bAtBound=TRUE
        16#0080(位 7)，宽 8，向上且回绕 → 位 0 = 16#0001，bWrapped=TRUE
   红线：SHL 首参先赋 WORD 变量；位号与移位量均为 INT；回绕与饱和分别置标志
   错误码：0F01 宽度越域 / 0F02 零热或多热
   ============================================================ *)
FUNCTION FC_DL_OneHotStepShift : WORD
VAR_INPUT
    wOneHot : WORD := WORD#16#0001;    // 当前独热位字 [位图] / current one hot word
    bDirUp  : BOOL := TRUE;            // TRUE=向高位移动 / TRUE moves toward MSB
    bWrap   : BOOL := FALSE;           // TRUE=到边界回绕 / TRUE wraps at the boundary
    nWidth  : INT := 16;               // 有效宽度 [位] / effective width in bits
END_VAR
VAR_OUTPUT
    nBitIdx  : INT;     // 移位后位号 [号] / bit index after the step
    bAtBound : BOOL;    // TRUE=饱和在边界位 / TRUE when saturated at the boundary
    bWrapped : BOOL;    // TRUE=发生回绕 / TRUE when wrapped around
    bOk      : BOOL;    // TRUE=输出字可用 / TRUE when output word valid
    bBad     : BOOL;    // TRUE=本拍报错 / TRUE when rejected this scan
    eErr     : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    N_WIDTH_MIN : INT := 1;     // 允许最小宽度 [位] / minimum allowed width
    N_WIDTH_MAX : INT := 16;    // 允许最大宽度 [位] / maximum allowed width
    N_STEP_ONE  : INT := 1;     // 单步步长(恒 1)[号] / single step length
END_VAR
VAR
    nI     : INT;     // 升序循环索引 [索引] / ascending loop index
    nCnt   : INT;     // 置位个数 [个] / number of set bits
    nIdx   : INT;     // 当前位号 [号] / current bit index
    nNext  : INT;     // 移位后位号 [号] / next bit index
    nStep  : INT;     // 单步量变量，先赋值再运算 [号] / step variable, assigned first
    wProbe : WORD;    // 逐位探针变量，SHL 首参 [位图] / shifting probe variable
    wOut   : WORD;    // 移位后独热字 [位图] / shifted one hot word
END_VAR
FC_DL_OneHotStepShift := WORD#16#0001;    // 返回值预置最低位 / preset lowest bit
nBitIdx := -1;       // 位号预置无效 / preset invalid index
bAtBound := FALSE;   // 边界饱和标志预置 / preset boundary flag
bWrapped := FALSE;   // 回绕标志预置 / preset wrap flag
bOk := FALSE;        // 可用标志预置 / preset usable flag
bBad := FALSE;       // 报错标志预置 / preset reject flag
eErr := 16#0000_0000;    // 码字预置正常 / preset normal code
IF (nWidth < N_WIDTH_MIN) OR (nWidth > N_WIDTH_MAX) THEN
    eErr := 16#0001_0F01;    // 宽度越域码 / width out of range code
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
(* 解出当前位号并判定零热/多热 *)
nCnt := 0;                   // 计数清零 / clear count
nIdx := -1;                  // 位号初始化 / init index
wProbe := WORD#16#0001;      // 首参先赋变量 / assign probe to variable first
FOR nI := 0 TO 15 DO
    IF (wOneHot AND wProbe) <> WORD#16#0000 THEN
        nCnt := nCnt + 1;    // 置位计数 / count set bit
        nIdx := nI;          // 记录位号 / record index
    END_IF
    wProbe := SHL(wProbe, 1);    // 探针左移 / advance probe
END_FOR;
IF (nCnt <> 1) OR (nIdx < 0) OR (nIdx >= nWidth) THEN
    eErr := 16#0001_0F02;    // 零热或多热码 / zero or multi hot code
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
(* 单步推进：步长先赋变量，再按方向求新位号 *)
nStep := N_STEP_ONE;             // 步长赋变量 / assign step to variable
IF bDirUp THEN
    nNext := nIdx + nStep;       // 向高位一步 / step toward MSB
ELSE
    nNext := nIdx - nStep;       // 向低位一步 / step toward LSB
END_IF
(* 边界处理：先判越界再二选一回绕或饱和，判据与出口同源 *)
IF (nNext < 0) OR (nNext > (nWidth - 1)) THEN
    IF bWrap THEN
        IF nNext < 0 THEN
            nNext := nWidth - 1;     // 低端回绕到高端 / wrap to high end
        ELSE
            nNext := 0;              // 高端回绕到低端 / wrap to low end
        END_IF
        bWrapped := TRUE;            // 置回绕标志 / set wrap flag
    ELSE
        IF nNext < 0 THEN
            nNext := 0;              // 饱和在低端 / saturate at low end
        ELSE
            nNext := nWidth - 1;     // 饱和在高端 / saturate at high end
        END_IF
        bAtBound := TRUE;            // 置边界标志 / set boundary flag
        eErr := 16#0001_0F03;        // 边界饱和信息码 / boundary saturation info
    END_IF
END_IF
wOut := WORD#16#0001;                // 输出基值 / output base value
wOut := SHL(wOut, nNext);            // 重建独热字，移位量 < 16 / rebuild one hot word
FC_DL_OneHotStepShift := wOut;       // 统一出口唯一裁定 / single final exit
nBitIdx := nNext;                    // 位号出口 / index output
bOk := TRUE;                         // 输出可用 / output valid
END_FUNCTION
