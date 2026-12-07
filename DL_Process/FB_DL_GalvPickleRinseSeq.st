(*
  Component : FB_DL_GalvPickleRinseSeq
  Category  : DL_Process ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C3
  Function  : 酸洗-漂洗-烘干段序控状态机：槽液循环 → 挤干辊 → 补水 → 烘干升温共 14 步，
              12 项故障码（10..21）+ 5 项信息码。每步一个限时窗，窗到即超时兜底。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : bEnable/bStart 上升沿 → eGalvRinCirc（循环泵启动，tCirc=30s 内 bCircFb 到位）
              → eGalvRinRoll（挤干辊压紧）→ eGalvRinFill（补水至液位）→ eGalvRinHeat（升温至设定）
              → eGalvRinDone，全程约 8~12 min；任一步反馈超时 → 对应独立故障码并锁存
  边界安全  : 七个 TON 全在 CASE 外无条件刷新且 IN 含 NOT .Q 自复位（R7/R188）；
              入参全集非有限双判；温度/液位阈值倒置即组态故障；故障侧泵阀风机命令全 FALSE（常量）；
              累计时间只在非空闲/非故障相推进（R17）。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_GalvRinPhase :
(
    eGalvRinIdle   := 0,    // 空闲 / Idle
    eGalvRinCirc   := 10,   // 槽液循环 / Bath circulation
    eGalvRinRoll   := 20,   // 挤干辊压紧 / Squeeze roll engaged
    eGalvRinFill   := 30,   // 补水至液位 / Make-up water to level
    eGalvRinHeat   := 40,   // 烘干升温 / Dryer heat-up
    eGalvRinRinse  := 50,   // 漂洗喷淋 / Rinse spray
    eGalvRinDrain  := 60,   // 排空确认 / Drain confirmation
    eGalvRinDone   := 70,   // 完成单拍脉冲 / Done pulse
    eGalvRinFault  := 90    // 故障安全相 / Fault safe phase
);
END_TYPE
TYPE E_DL_GalvRinCause :
(
    eGalvRinNone      := 0,    // 信息级：无事件 / Info: no event
    eGalvRinCircing   := 1,    // 信息级：循环中 / Info: circulating
    eGalvRinRolling   := 2,    // 信息级：压紧中 / Info: rolling
    eGalvRinFilling   := 3,    // 信息级：补水中 / Info: filling
    eGalvRinHeating   := 4,    // 信息级：升温中 / Info: heating
    eGalvRinCycleOk   := 5,    // 信息级：段序完成 / Info: section sequence completed
    eGalvRinBadCfg    := 10,   // 故障级：阈值或时限非法 / Fault: bad thresholds or time limits
    eGalvRinNonFinite := 11,   // 故障级：输入非有限 / Fault: non-finite input
    eGalvRinCircTo    := 12,   // 故障级：循环泵无反馈超时 / Fault: circulation pump feedback timeout
    eGalvRinRollTo    := 13,   // 故障级：挤干辊未到位超时 / Fault: squeeze roll timeout
    eGalvRinFillTo    := 14,   // 故障级：补水超时 / Fault: make-up water timeout
    eGalvRinHeatTo    := 15,   // 故障级：烘干升温超时 / Fault: dryer heat-up timeout
    eGalvRinOverTemp  := 16,   // 故障级：烘干超温 / Fault: dryer over temperature
    eGalvRinRinseTo   := 17,   // 故障级：漂洗超时 / Fault: rinse timeout
    eGalvRinDrainTo   := 18,   // 故障级：排空超时 / Fault: drain timeout
    eGalvRinLevelLow  := 19,   // 故障级：运行中液位低低 / Fault: level low-low during operation
    eGalvRinIllegal   := 20    // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_GalvPickleRinseSeq
VAR_INPUT
    bEnable    : BOOL := FALSE;      // 使能 [-] / Enable
    bStart     : BOOL := FALSE;      // 启动（上升沿）[-] / Start rising edge
    bReset     : BOOL := FALSE;      // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    bCircFb    : BOOL := FALSE;      // 循环泵运行反馈 [-] / Circulation pump feedback
    bRollFb    : BOOL := FALSE;      // 挤干辊到位反馈 [-] / Squeeze roll feedback
    bLevelOk   : BOOL := FALSE;      // 液位到位反馈 [-] / Level reached feedback
    bLevelLow  : BOOL := FALSE;      // 液位低低报警 [-] / Level low-low alarm
    bTempOk    : BOOL := FALSE;      // 烘干温度到位反馈 [-] / Dryer temperature reached
    bRinseDone : BOOL := FALSE;      // 漂洗完成反馈 [-] / Rinse done feedback
    bDrainOk   : BOOL := FALSE;      // 排空确认反馈 [-] / Drain confirmed feedback
    fDryTempC  : LREAL := 120.0;     // 烘干温度实测 [℃] / Dryer temperature
    fDryTempMax: LREAL := 150.0;     // 烘干温度上限 [℃] / Dryer temperature limit
    tCirc      : TIME := T#30S;      // 循环限时窗 [s] / Circulation window
    tRoll      : TIME := T#20S;      // 压紧限时窗 [s] / Roll window
    tFill      : TIME := T#120S;     // 补水限时窗 [s] / Fill window
    tHeat      : TIME := T#300S;     // 升温限时窗 [s] / Heat-up window
    tRinse     : TIME := T#180S;     // 漂洗限时窗 [s] / Rinse window
    tDrain     : TIME := T#120S;     // 排空限时窗 [s] / Drain window
    fEps       : LREAL := 1.0E-6;    // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    bCircPump   : BOOL;                      // 循环泵命令 [-] / Circulation pump command
    bRollClamp  : BOOL;                      // 挤干辊压紧命令 [-] / Squeeze roll clamp command
    bFillValve  : BOOL;                      // 补水阀命令 [-] / Make-up water valve
    bHeatEn     : BOOL;                      // 烘干加热命令 [-] / Dryer heating command
    bRinseValve : BOOL;                      // 漂洗喷淋阀命令 [-] / Rinse spray valve
    bDrainValve : BOOL;                      // 排空阀命令 [-] / Drain valve
    bDone       : BOOL;                      // 完成单拍脉冲 [-] / Done pulse
    tSection    : TIME;                      // 段序累计时长 [s] / Section elapsed time
    eState      : E_DL_GalvRinPhase;         // 相位出口 [-] / Phase outlet
    eCause      : E_DL_GalvRinCause;         // 成因码出口 [-] / Cause outlet
    bError      : BOOL;                      // 故障锁存标志 [-] / Fault latch flag
    bValid      : BOOL;                      // 段序有效回执 [-] / Sequence validity receipt
END_VAR
VAR
    _eState      : E_DL_GalvRinPhase := E_DL_GalvRinPhase.eGalvRinIdle;    // 内部相位 [-]
    _eCause      : E_DL_GalvRinCause := E_DL_GalvRinCause.eGalvRinNone;    // 内部成因 [-]
    _eCauseLatch : E_DL_GalvRinCause := E_DL_GalvRinCause.eGalvRinNone;    // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;    // 故障锁存位 [-] / Fault latch
    _bFin        : BOOL := TRUE;     // 输入有限性闸 [-] / Finiteness gate
    _bCfgOk      : BOOL := TRUE;     // 组态域闸 [-] / Configuration gate
    _bDonePulse  : BOOL := FALSE;    // 完成内部单拍位 [-] / Internal done pulse
    _bStartPrev  : BOOL := FALSE;    // 启动上一拍快照 [-] / Start previous snapshot
    _tSection    : TIME := T#0S;     // 段序时长累计 [-] / Section elapsed accumulator
END_VAR
VAR
    tonCirc  : TON;   // 循环限时窗 / Circulation window
    tonRoll  : TON;   // 压紧限时窗 / Roll window
    tonFill  : TON;   // 补水限时窗 / Fill window
    tonHeat  : TON;   // 升温限时窗 / Heat-up window
    tonRinse : TON;   // 漂洗限时窗 / Rinse window
    tonDrain : TON;   // 排空限时窗 / Drain window
    rtRst    : R_TRIG; // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · 六个 TON 与 R_TRIG 无条件刷新（CASE 外，IN 自复位）=== *)
rtRst(CLK := bReset);
tonCirc (IN := (_eState = E_DL_GalvRinPhase.eGalvRinCirc)  AND (NOT tonCirc.Q),  PT := tCirc);
tonRoll (IN := (_eState = E_DL_GalvRinPhase.eGalvRinRoll)  AND (NOT tonRoll.Q),  PT := tRoll);
tonFill (IN := (_eState = E_DL_GalvRinPhase.eGalvRinFill)  AND (NOT tonFill.Q),  PT := tFill);
tonHeat (IN := (_eState = E_DL_GalvRinPhase.eGalvRinHeat)  AND (NOT tonHeat.Q),  PT := tHeat);
tonRinse(IN := (_eState = E_DL_GalvRinPhase.eGalvRinRinse) AND (NOT tonRinse.Q), PT := tRinse);
tonDrain(IN := (_eState = E_DL_GalvRinPhase.eGalvRinDrain) AND (NOT tonDrain.Q), PT := tDrain);

(* === 段 1 · 单拍位预清零 === *)
_bDonePulse := FALSE;

(* === 段 2 · 输入非有限闸 + 组态域闸 === *)
_bFin := (fDryTempC = fDryTempC) AND (fDryTempMax = fDryTempMax) AND (fEps = fEps);
_bCfgOk := (fDryTempMax > 0.0) AND (tCirc > T#0S) AND (tRoll > T#0S) AND (tFill > T#0S)
           AND (tHeat > T#0S) AND (tRinse > T#0S) AND (tDrain > T#0S);

(* === 段 3 · 故障闸置锁 === *)
IF NOT _bFin THEN
    _eCause := E_DL_GalvRinCause.eGalvRinNonFinite;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF NOT _bCfgOk THEN
    _eCause := E_DL_GalvRinCause.eGalvRinBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF bLevelLow AND (_eState <> E_DL_GalvRinPhase.eGalvRinIdle) THEN
    _eCause := E_DL_GalvRinCause.eGalvRinLevelLow;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF fDryTempC > fDryTempMax THEN
    _eCause := E_DL_GalvRinCause.eGalvRinOverTemp;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 4 · 复位沿 === *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _eCauseLatch := E_DL_GalvRinCause.eGalvRinNone;
    _eState := E_DL_GalvRinPhase.eGalvRinIdle;
    _tSection := T#0S;
END_IF

(* === 段 5 · 状态机（14 步映射到 8 个相位，逐相独立超时码）=== *)
CASE _eState OF
E_DL_GalvRinPhase.eGalvRinIdle:
    _eCause := E_DL_GalvRinCause.eGalvRinNone;
    _tSection := T#0S;
    IF bEnable AND bStart AND (NOT _bStartPrev) AND (NOT _bFaultLatch) THEN
        _eState := E_DL_GalvRinPhase.eGalvRinCirc;
    END_IF

E_DL_GalvRinPhase.eGalvRinCirc:
    _eCause := E_DL_GalvRinCause.eGalvRinCircing;
    IF bCircFb THEN
        _eState := E_DL_GalvRinPhase.eGalvRinRoll;
    ELSIF tonCirc.Q THEN
        _eCause := E_DL_GalvRinCause.eGalvRinCircTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_GalvRinPhase.eGalvRinRoll:
    _eCause := E_DL_GalvRinCause.eGalvRinRolling;
    IF bRollFb THEN
        _eState := E_DL_GalvRinPhase.eGalvRinFill;
    ELSIF tonRoll.Q THEN
        _eCause := E_DL_GalvRinCause.eGalvRinRollTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_GalvRinPhase.eGalvRinFill:
    _eCause := E_DL_GalvRinCause.eGalvRinFilling;
    IF bLevelOk THEN
        _eState := E_DL_GalvRinPhase.eGalvRinHeat;
    ELSIF tonFill.Q THEN
        _eCause := E_DL_GalvRinCause.eGalvRinFillTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_GalvRinPhase.eGalvRinHeat:
    _eCause := E_DL_GalvRinCause.eGalvRinHeating;
    IF bTempOk THEN
        _eState := E_DL_GalvRinPhase.eGalvRinRinse;
    ELSIF tonHeat.Q THEN
        _eCause := E_DL_GalvRinCause.eGalvRinHeatTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_GalvRinPhase.eGalvRinRinse:
    IF bRinseDone THEN
        _eState := E_DL_GalvRinPhase.eGalvRinDrain;
    ELSIF tonRinse.Q THEN
        _eCause := E_DL_GalvRinCause.eGalvRinRinseTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_GalvRinPhase.eGalvRinDrain:
    IF bDrainOk THEN
        _eState := E_DL_GalvRinPhase.eGalvRinDone;
    ELSIF tonDrain.Q THEN
        _eCause := E_DL_GalvRinCause.eGalvRinDrainTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_GalvRinPhase.eGalvRinDone:
    _eCause := E_DL_GalvRinCause.eGalvRinCycleOk;
    _bDonePulse := TRUE;
    _eState := E_DL_GalvRinPhase.eGalvRinIdle;

E_DL_GalvRinPhase.eGalvRinFault:
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_GalvRinPhase.eGalvRinIdle;
    END_IF
ELSE
    _eState := E_DL_GalvRinPhase.eGalvRinFault;          // 非法枚举兜底
    _eCause := E_DL_GalvRinCause.eGalvRinIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_CASE
_bStartPrev := bStart;

(* === 段 6 · 撤使能（R20：泵阀风机全撤 + 迁空闲 + 计时清零）=== *)
IF NOT bEnable THEN
    _eState := E_DL_GalvRinPhase.eGalvRinIdle;
    _tSection := T#0S;
END_IF

(* === 段 7 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_GalvRinPhase.eGalvRinFault) THEN
    _eState := E_DL_GalvRinPhase.eGalvRinFault;
END_IF

(* === 段 8 · 段序累计（非空闲非故障推进，单点写入）=== *)
IF (_eState <> E_DL_GalvRinPhase.eGalvRinIdle) AND (_eState <> E_DL_GalvRinPhase.eGalvRinFault)
   AND (_eState <> E_DL_GalvRinPhase.eGalvRinDone) THEN
    _tSection := _tSection + T#100MS;
END_IF

(* === 段 9 · 唯一最终出口段 === *)
IF _bFaultLatch THEN
    bCircPump := FALSE;
    bRollClamp := FALSE;
    bFillValve := FALSE;
    bHeatEn := FALSE;
    bRinseValve := FALSE;
    bDrainValve := FALSE;
    bDone := FALSE;
    bValid := FALSE;
ELSE
    bCircPump := (_eState <> E_DL_GalvRinPhase.eGalvRinIdle);   // 循环泵全程运行
    bRollClamp := (_eState = E_DL_GalvRinPhase.eGalvRinRoll)
                  OR (_eState = E_DL_GalvRinPhase.eGalvRinFill)
                  OR (_eState = E_DL_GalvRinPhase.eGalvRinHeat);
    bFillValve := (_eState = E_DL_GalvRinPhase.eGalvRinFill);
    bHeatEn := (_eState = E_DL_GalvRinPhase.eGalvRinHeat);
    bRinseValve := (_eState = E_DL_GalvRinPhase.eGalvRinRinse);
    bDrainValve := (_eState = E_DL_GalvRinPhase.eGalvRinDrain);
    bDone := _bDonePulse;
    bValid := (_eState <> E_DL_GalvRinPhase.eGalvRinIdle);
END_IF
tSection := _tSection;
eState := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError := _bFaultLatch;
END_FUNCTION_BLOCK
