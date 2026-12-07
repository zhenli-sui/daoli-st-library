(* ============ DL_Base / FC_DL_BinaryToThermometerWord ============
   功能：序号 → 温度计码(支持高位起反向)，宽度越界饱和并置 bSat
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：序号 [号]，位宽 [位]
   码字口径：序号 n 对应"连续 n+1 个 1"(n=0 → 只置 1 个 1)；
        低位起时 1 集中在 LSB 侧；高位起时整字 16 位镜像反序，1 集中到 MSB 侧
   手算回代：nIdx=3,nWidth=8,低位起 → 16#000F(4 个连续 1)
        nIdx=3,nWidth=8,高位起 → 16#F000(镜像后 1 落在 MSB 侧)
        nIdx=20,nWidth=8 → 饱和到 8 个 1 即 16#00FF，bSat=TRUE
   红线：SHL 首参恒为变量；用逐位累加构码，规避 SHL(x,16) 溢出未定义
   错误码：0B01 序号为负 / 0B02 宽度越域 / 0B03 序号越宽已饱和
   ============================================================ *)
FUNCTION FC_DL_BinaryToThermometerWord : WORD
VAR_INPUT
    nIdx      : INT := 0;      // 序号 [号] / binary index to expand
    nWidth    : INT := 16;     // 有效宽度 [位] / effective width in bits
    bMsbFirst : BOOL := FALSE; // TRUE=高位起反向输出 / TRUE mirrors to MSB side
END_VAR
VAR_OUTPUT
    nOnBits : INT;     // 实际置位数 [个] / number of ones emitted
    bSat    : BOOL;    // TRUE=序号越宽已饱和 / TRUE when index saturated
    bOk     : BOOL;    // TRUE=码字可用 / TRUE when code valid
    bBad    : BOOL;    // TRUE=本拍报错 / TRUE when rejected this scan
    eErr    : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    N_WIDTH_MIN : INT := 1;     // 允许最小宽度 [位] / minimum allowed width
    N_WIDTH_MAX : INT := 16;    // 允许最大宽度 [位] / maximum allowed width
END_VAR
VAR
    nI     : INT;     // 升序循环索引 [索引] / ascending loop index
    nSrc   : INT;     // 镜像源位号 [号] / mirrored source bit index
    nOn    : INT;     // 应置位数 [个] / number of ones required
    wBit   : WORD;    // 逐位变量，SHL 首参 [位图] / shifting bit variable
    wFwd   : WORD;    // 低位起码字 [位图] / low side first code
    wRev   : WORD;    // 镜像中间字 [位图] / mirrored intermediate word
END_VAR
FC_DL_BinaryToThermometerWord := WORD#16#0000;    // 返回值预置 0 / preset zero
nOnBits := 0;        // 置位数预置 / preset ones count
bSat := FALSE;       // 饱和标志预置 / preset saturation flag
bOk := FALSE;        // 可用标志预置 / preset usable flag
bBad := FALSE;       // 报错标志预置 / preset reject flag
eErr := 16#0000_0000;    // 码字预置正常 / preset normal code
(* 入参闸：序号非负、宽度在 1..16 *)
IF nIdx < 0 THEN
    eErr := 16#0001_0B01;    // 序号为负码 / negative index code
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
IF (nWidth < N_WIDTH_MIN) OR (nWidth > N_WIDTH_MAX) THEN
    eErr := 16#0001_0B02;    // 宽度越域码 / width out of range code
    bBad := TRUE;            // 置报错标志 / set reject flag
    RETURN;
END_IF
(* 先夹界再 +1：nIdx 达 INT_MAX 时 nIdx+1 回绕为负会使循环不执行、输出空掩码，
   故满量程分支直接取有效宽度，不给回绕留通道；满输入必须输出全 1 *)
IF nIdx >= nWidth THEN
    nOn := nWidth;           // 满量程取有效宽度 / full scale takes the whole width
    bSat := TRUE;            // 置饱和标志 / set saturation flag
    eErr := 16#0001_0B03;    // 序号越宽信息码 / index over width info
ELSE
    nOn := nIdx + 1;         // 此处 nIdx <= nWidth-1 <= 15，加一结构安全 / safe increment
END_IF
nOnBits := nOn;              // 置位数出口 / ones count output
(* 逐位累加构码：nOn 可达 16，故不用 SHL(x,16) 免溢出未定义 *)
wFwd := WORD#16#0000;        // 码字清零 / clear code
wBit := WORD#16#0001;        // 首参先赋变量 / assign bit to variable first
FOR nI := 0 TO 15 DO
    IF nI < nOn THEN
        wFwd := wFwd OR wBit;    // 置该位 / set this bit
    END_IF
    wBit := SHL(wBit, 1);        // 逐位左移 / advance bit
END_FOR;
(* 高位起反向：整字 16 位镜像，保证映射可逆且与宽度无关 *)
IF bMsbFirst THEN
    wRev := WORD#16#0000;        // 镜像字清零 / clear mirrored word
    FOR nI := 0 TO 15 DO
        nSrc := 15 - nI;         // 镜像源位号，升序遍历即实处理 MSB 到 LSB
        wBit := WORD#16#0001;    // 源掩码基值 / source mask base
        wBit := SHL(wBit, nSrc); // 源位掩码 / source bit mask
        IF (wFwd AND wBit) <> WORD#16#0000 THEN
            wBit := WORD#16#0001;    // 目标掩码基值 / destination mask base
            wBit := SHL(wBit, nI);   // 目标位掩码 / destination bit mask
            wRev := wRev OR wBit;    // 镜像置位 / set mirrored bit
        END_IF
    END_FOR;
    FC_DL_BinaryToThermometerWord := wRev;    // 镜像结果出口 / mirrored exit
ELSE
    FC_DL_BinaryToThermometerWord := wFwd;    // 正向结果出口 / forward exit
END_IF
bOk := TRUE;    // 码字可用 / code valid
END_FUNCTION
