(* ============ DL_Base / FB_DL_OneHotSelectorSeq ============
   功能：独热单点选择顺控(起止位号 / 驻留时间 / 方向)，边界回绕或饱和可配
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：位号 [号](0 基)，驻留 [s]，步数 [步]
   边界策略：bWrap=TRUE 到边界回绕到区间另一端继续(bAtBound 单拍脉冲)；
        bWrap=FALSE 到边界饱和保持(eOhsHold 驻留，bAtBound 与 bDone 为电平)
   出口语义：bDone 为锁存式(饱和模式达成)，bFault 为锁存式，bAtBound 饱和时电平、
        回绕时单拍脉冲(由统一出口按模式映射，禁在相内同拍两次赋值)
   红线：R14 零属性封装，出口全走 VAR_OUTPUT；R7 定时器与沿检测无条件刷新；R20 撤使能清步数与输出；
        R22 使能门与出口闸置于最后；SHL 首参恒为变量
   枚举归属 Ownership：E_DL_OneHotSelPhase 归属本文件，全库唯一
   ============================================================ *)
TYPE E_DL_OneHotSelPhase :
(
    eOhsIdle  := 0,     // 空闲待启 / idle waiting for start
    eOhsDwell := 10,    // 驻留相：本位保持 tDwell / dwell at the current bit
    eOhsStep  := 20,    // 移位拍：推进一位 / single step advance
    eOhsHold  := 30,    // 边界保持：饱和模式终点 / boundary hold in saturate mode
    eOhsFault := 40     // 故障相：输出归零 / fault phase, outputs zeroed
);
END_TYPE
FUNCTION_BLOCK FB_DL_OneHotSelectorSeq
VAR_INPUT
    bEnable   : BOOL;            // TRUE=允许扫描 / enables the scanner
    bStart    : BOOL;            // 启动沿触发 / rising edge starts the scan
    bReset    : BOOL;            // 复位沿清锁存 / rising edge clears latches
    nStartBit : INT := 0;        // 起始位号 0 基 [号] / start bit index
    nEndBit   : INT := 7;        // 终止位号 0 基 [号] / end bit index
    nWidth    : INT := 16;       // 有效宽度 [位] / effective width in bits
    tDwell    : TIME := T#500MS; // 每位驻留时间 [s] / dwell time per bit
    bWrap     : BOOL := TRUE;    // TRUE=边界回绕 / TRUE wraps at the boundary
    bDirUp    : BOOL := TRUE;    // TRUE=向高位扫描 / TRUE scans toward MSB
END_VAR
VAR_OUTPUT
    wOneHot  : WORD;                    // 当前独热字 [位图] / current one hot word
    nBitIdx  : INT;                     // 当前位号 [号] / current bit index
    bRunning : BOOL;                    // TRUE=扫描进行中 / TRUE while scanning
    bDone    : BOOL;                    // TRUE=饱和模式达成锁存 / latched completion
    bFault   : BOOL;                    // TRUE=故障锁存 / latched fault
    bAtBound : BOOL;                    // TRUE=到边界 / TRUE at the boundary
    nStepCnt : INT;                     // 已完成步数 [步] / completed steps
    ePhase   : E_DL_OneHotSelPhase;     // 当前相 / current phase
    uCode    : UDINT;                   // 信息/故障码，0=正常 / status code
END_VAR
VAR
    _ePhase  : E_DL_OneHotSelPhase := eOhsIdle;    // 内部相 / internal phase
    _bFault  : BOOL := FALSE;          // 故障锁存 / fault latch
    _uCode   : UDINT := 16#0000_0000;  // 内部码字 / internal code word
    _bDone   : BOOL := FALSE;          // 完成锁存 / done latch
    _nIdx    : INT := -1;              // 内部位号 [号] / internal bit index
    _nStep   : INT := 0;               // 步数累计 [步] / accumulated steps
    _bBoundP : BOOL := FALSE;          // 回绕边界单拍脉冲 / wrap boundary pulse
    _bBoundL : BOOL := FALSE;          // 饱和边界电平 / saturate boundary level
    _bRing   : BOOL := FALSE;          // 跨零环形区间标志 / cross zero ring range flag
    _wWord   : WORD := WORD#16#0000;   // 内部独热字 [位图] / internal one hot word
    wBase    : WORD;                   // 移位基值变量，SHL 首参 [位图] / shifting base variable
END_VAR
VAR
    rtStart : R_TRIG;    // 启动沿检测 / start edge detector
    rtReset : R_TRIG;    // 复位沿检测 / reset edge detector
    tonDwell : TON;      // 驻留计时 / dwell timer
END_VAR
VAR CONSTANT
    N_WIDTH_MIN : INT := 1;     // 允许最小宽度 [位] / minimum allowed width
    N_WIDTH_MAX : INT := 16;    // 允许最大宽度 [位] / maximum allowed width
    N_BIT_MIN   : INT := 0;     // 0 基位号下界 [号] / zero based lower bit index
    N_STEP_ONE  : INT := 1;     // 单步步长(恒 1)[号] / single step length
END_VAR
(* 1 边沿与定时器无条件周期刷新 R7 *)
rtStart(CLK := bStart);          // 启动沿 / start edge
rtReset(CLK := bReset);          // 复位沿 / reset edge
tonDwell(IN := (_ePhase = eOhsDwell) AND NOT _bFault, PT := tDwell);    // 驻留计时
(* 2 复位沿作用域：清锁存、清步数与位号、迁空闲相 R50-2 *)
IF rtReset.Q THEN
    _bFault := FALSE;         // 清故障锁存 / clear fault latch
    _uCode := 16#0000_0000;   // 清码字 / clear code word
    _bDone := FALSE;          // 清完成锁存 / clear done latch
    _nIdx := -1;              // 位号回无效 / index back to invalid
    _nStep := 0;              // 步数清零 / clear step count
    _wWord := WORD#16#0000;   // 输出字清零 / clear output word
    _bBoundL := FALSE;        // 清边界电平 / clear boundary level
    _bBoundP := FALSE;        // 清边界脉冲 / clear boundary pulse
    _ePhase := eOhsIdle;      // 迁空闲相 / back to idle
END_IF
(* 3 组态域闸：宽度在 1..16，起止位号在宽度内且不相等，驻留为正 *)
IF (nWidth < N_WIDTH_MIN) OR (nWidth > N_WIDTH_MAX)
   OR (nStartBit < N_BIT_MIN) OR (nStartBit > (nWidth - 1))
   OR (nEndBit < N_BIT_MIN) OR (nEndBit > (nWidth - 1)) THEN
    _uCode := 16#0001_1101;    // 起止位域越界码 / bit range out of width
    _bFault := TRUE;           // 置故障锁存 / set fault latch
END_IF
IF nStartBit = nEndBit THEN
    _uCode := 16#0001_1102;    // 起止位相同码 / empty scan range
    _bFault := TRUE;           // 置故障锁存 / set fault latch
END_IF
IF tDwell <= T#0S THEN
    _uCode := 16#0001_1103;    // 驻留时间非法码 / illegal dwell time
    _bFault := TRUE;           // 置故障锁存 / set fault latch
END_IF
(* 3b 起止序与方向一致性闸：方向与起止序相反即跨零区间，仅回绕模式可走环形；
   饱和模式没有区间可走会原地打转(livelock)，判组态非法并锁存 R146 *)
_bRing := FALSE;               // 环形标志每拍重算 / recompute the ring flag each scan
IF (bDirUp AND (nStartBit > nEndBit)) OR ((NOT bDirUp) AND (nStartBit < nEndBit)) THEN
    IF bWrap THEN
        _bRing := TRUE;        // 回绕模式按环形区间推进 / ring range in wrap mode
    ELSE
        _uCode := 16#0001_1101;    // 起止序与方向相反码，复用位域越界族 / order vs direction
        _bFault := TRUE;           // 置故障锁存 / set fault latch
    END_IF
END_IF
(* 4 启动沿：仅空闲且无故障时迁入驻留相 FB51-4 *)
IF rtStart.Q AND bEnable AND (NOT _bFault) AND (_ePhase = eOhsIdle) THEN
    _nIdx := nStartBit;       // 位号从起始位起 / start from the start bit
    _nStep := 0;              // 步数清零 / clear step count
    _bDone := FALSE;          // 清新循环完成位 / clear done for new run
    _bBoundL := FALSE;        // 清边界电平 / clear boundary level
    _bBoundP := FALSE;        // 清边界脉冲 / clear boundary pulse
    _ePhase := eOhsDwell;     // 迁驻留相 / enter dwell phase
END_IF
(* 5 扫描顺控 R6：ENUM + CASE + ELSE 兜底；单拍脉冲在段前统一预清零 R256 *)
_bBoundP := FALSE;             // 边界单拍脉冲每拍预清零 / preclear one shot pulse
CASE _ePhase OF
eOhsIdle:                      // 空闲相：输出归零
    _wWord := WORD#16#0000;    // 输出字清零 / clear output word
eOhsDwell:                     // 驻留相：本位保持，计时到则推进
    IF NOT bEnable THEN
        _uCode := 16#0001_1121;    // 撤使能信息码 / enable lost info code
        _ePhase := eOhsIdle;       // 回空闲相 / back to idle
    ELSIF tonDwell.Q THEN
        _ePhase := eOhsStep;       // 驻留到点转移位拍 / dwell elapsed, step
    END_IF
eOhsStep:                      // 移位拍：方向 + 边界策略二选一
    IF bDirUp THEN
        _nIdx := _nIdx + N_STEP_ONE;    // 向高位一步 / one step toward MSB
    ELSE
        _nIdx := _nIdx - N_STEP_ONE;    // 向低位一步 / one step toward LSB
    END_IF
    (* 环形区间单调归一：先按 nWidth 取模落回 [0, nWidth-1]，序号比较才有意义；
       否则 start>end 时序号越界后反复回绕，永不到终点也不报故障(livelock) *)
    IF _bRing AND (nWidth >= N_WIDTH_MIN) THEN
        _nIdx := _nIdx MOD nWidth;      // 取模归一，nWidth>=1 为除零前置闸 / gated modulo
        IF _nIdx < N_BIT_MIN THEN
            _nIdx := _nIdx + nWidth;    // 负模补一圈 / add one turn for negative result
        END_IF
    END_IF
    IF ((bDirUp) AND (_nIdx > nEndBit)) OR ((NOT bDirUp) AND (_nIdx < nEndBit)) THEN
        IF bWrap THEN
            _nIdx := nStartBit;        // 回绕到区间起点 / wrap to the range start
            _bBoundP := TRUE;          // 回绕单拍脉冲 / wrap one shot pulse
            _uCode := 16#0001_1104;    // 回绕信息码 / wrap info code
            _ePhase := eOhsDwell;      // 继续扫描 / continue scanning
        ELSE
            _nIdx := nEndBit;          // 饱和在终止位 / saturate at end bit
            _bBoundL := TRUE;          // 置边界电平 / set boundary level
            _bDone := TRUE;            // 置完成锁存 / latch completion
            _uCode := 16#0001_1105;    // 饱和到边界信息码 / saturate info code
            _ePhase := eOhsHold;       // 转边界保持相 / go to hold phase
        END_IF
    ELSE
        _nStep := _nStep + 1;          // 步数累计 / accumulate steps
        _ePhase := eOhsDwell;          // 继续驻留 / continue dwelling
    END_IF
eOhsHold:                      // 边界保持相：输出锁定在终止位
    _bBoundL := TRUE;          // 边界电平保持 / hold boundary level
    IF NOT bEnable THEN
        _bBoundL := FALSE;         // 撤使能清边界电平 / clear boundary level
        _ePhase := eOhsIdle;       // 回空闲相 / back to idle
    END_IF
eOhsFault:                     // 故障相：输出归零，安全侧锁定
    _wWord := WORD#16#0000;    // 输出字清零 / clear output word
    _bBoundL := FALSE;         // 清边界电平 / clear boundary level
    _bBoundP := FALSE;         // 清边界脉冲 / clear boundary pulse
ELSE                           // 非法相值兜底 R6
    _uCode := 16#0001_11FF;    // 非法相码 / illegal phase code
    _bFault := TRUE;           // 置故障锁存 / set fault latch
    _ePhase := eOhsFault;      // 迁故障相 / go to fault phase
    _wWord := WORD#16#0000;    // 输出字清零 / clear output word
END_CASE;
(* 6 独热字重建：位号上限取配置位宽 nWidth-1，不用常量 15 外送越配置位宽的唯一位 *)
wBase := WORD#16#0001;                    // 首参先赋变量 / assign base to variable
IF _nIdx > (nWidth - 1) THEN
    _nIdx := nWidth - 1;                  // 越配置位宽钳到上限 / clamp to configured width
    _uCode := 16#0001_1101;               // 位号超配置位宽码，复用位域越界族 / beyond width
    _bFault := TRUE;                      // 置故障锁存 / set fault latch
END_IF
IF (_nIdx >= N_BIT_MIN) AND (_nIdx <= (nWidth - 1)) THEN
    _wWord := SHL(wBase, _nIdx);          // 移位量 < nWidth <= 16 结构性安全 / safe shift
ELSE
    _wWord := WORD#16#0000;               // 位号非法输出零 / invalid index gives zero
END_IF
(* 7 撤使能闸：步数与输出回安全初值 R20/R22 *)
IF NOT bEnable THEN
    _nStep := 0;              // 步数清零 / clear step count
    _bDone := FALSE;          // 清完成锁存 / clear done latch
    _wWord := WORD#16#0000;   // 输出字清零 / clear output word
    IF (_ePhase <> eOhsIdle) AND (_ePhase <> eOhsFault) THEN
        _ePhase := eOhsIdle;  // 非故障态迁回空闲 / back to idle unless faulted
    END_IF
END_IF
(* 8 故障统一迁相闸：解除段之后执行 FB50-1④ *)
IF _bFault AND (_ePhase <> eOhsFault) THEN
    _ePhase := eOhsFault;     // 迁入故障相 / enter fault phase
    _wWord := WORD#16#0000;   // 故障相输出零 / zero output in fault
END_IF
(* 9 统一出口：单点裁定，后段不覆盖使能门 R22 *)
bRunning := (_ePhase = eOhsDwell) OR (_ePhase = eOhsStep);
bDone := _bDone;              // 完成位取自锁存 / done from latch
bFault := _bFault;            // 故障位取自锁存 / fault from latch
nBitIdx := _nIdx;             // 位号出口 / bit index output
nStepCnt := _nStep;           // 步数出口 / step count output
ePhase := _ePhase;            // 相出口 / phase output
uCode := _uCode;              // 码字出口 / code output
bAtBound := _bBoundL OR _bBoundP;    // 饱和电平与回绕脉冲合并 / merge level and pulse
IF (_ePhase = eOhsFault) OR (_ePhase = eOhsIdle) THEN
    wOneHot := WORD#16#0000;  // 空闲与故障相强制零输出 / zero outside scanning
ELSE
    wOneHot := _wWord;        // 扫描相透传独热字 / pass the one hot word
END_IF
END_FUNCTION_BLOCK
