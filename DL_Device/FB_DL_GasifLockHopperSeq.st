(*
  Component : FB_DL_GasifLockHopperSeq
  Category  : DL_Device ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 锁斗煤粉加压输送时序：泄压 → 装料 → 加压 → 均压 → 排料，多罐轮换（1~2 罐）；
              每步含阀位反馈校验与超时兜底；两罐交替作业，R190 逐罐独立成因码。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : nPotCnt=2、tVent=20s、tFill=60s、tPress=30s、tEq=15s、tDisch=90s
              → 1# 罐完成泄压/装料/加压/均压/排料共 215 s 后切 2# 罐，两罐轮换；
              → 若 1# 加压步 30 s 内 bPressFb 未到位 → eGasifLockPressTo 锁存并停在故障相
  边界安全  : 五个 TON 全在 CASE 外无条件刷新且 IN 含 NOT .Q 自复位（R7/R188）；
              时限参数零窗即组态故障；阀位反馈与罐号仅作 BOOL/INT（无浮点下标）；
              故障侧 all 阀命令 FALSE（常量安全侧），罐号输出保持（不伪造换罐）。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_GasifLockPhase :
(
    eGasifLockIdle   := 0,    // 空闲：全阀关闭 / Idle, all valves closed
    eGasifLockVent   := 10,   // 泄压 / Venting
    eGasifLockFill   := 20,   // 装料 / Filling
    eGasifLockPress  := 30,   // 加压 / Pressurising
    eGasifLockEq     := 40,   // 均压 / Equalising
    eGasifLockDisch  := 50,   // 排料 / Discharging
    eGasifLockFault  := 90    // 故障安全相 / Fault safe phase
);
END_TYPE
TYPE E_DL_GasifLockCause :
(
    eGasifLockNone      := 0,    // 信息级：无事件 / Info: no event
    eGasifLockVenting   := 1,    // 信息级：泄压中 / Info: venting
    eGasifLockFilling   := 2,    // 信息级：装料中 / Info: filling
    eGasifLockPressing  := 3,    // 信息级：加压中 / Info: pressurising
    eGasifLockEqualing  := 4,    // 信息级：均压中 / Info: equalising
    eGasifLockDischarg  := 5,    // 信息级：排料中 / Info: discharging
    eGasifLockBadCfg    := 10,   // 故障级：罐数或时限越域 / Fault: pot count or time limits invalid
    eGasifLockVentTo    := 11,   // 故障级：泄压超时 / Fault: vent timeout
    eGasifLockFillTo    := 12,   // 故障级：装料超时 / Fault: fill timeout
    eGasifLockPressTo   := 13,   // 故障级：加压超时 / Fault: pressurise timeout
    eGasifLockEqTo      := 14,   // 故障级：均压超时 / Fault: equalise timeout
    eGasifLockDischTo   := 15,   // 故障级：排料超时 / Fault: discharge timeout
    eGasifLockValveDev  := 16,   // 故障级：阀位校验失败 / Fault: valve position mismatch
    eGasifLockIllegal   := 17    // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_GasifLockHopperSeq
VAR_INPUT
    bEnable    : BOOL := FALSE;      // 使能 [-] / Enable
    bStart     : BOOL := FALSE;      // 启动（上升沿）[-] / Start rising edge
    bReset     : BOOL := FALSE;      // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    bVentFb    : BOOL := FALSE;      // 泄压完成反馈 [-] / Vent feedback
    bFillFb    : BOOL := FALSE;      // 装料完成反馈 [-] / Fill feedback
    bPressFb   : BOOL := FALSE;      // 加压完成反馈 [-] / Pressurise feedback
    bEqFb      : BOOL := FALSE;      // 均压完成反馈 [-] / Equalise feedback
    bDischFb   : BOOL := FALSE;      // 排料完成反馈 [-] / Discharge feedback
    bValveFault: BOOL := FALSE;      // 阀位校验失败反馈 [-] / Valve mismatch feedback
    nPotCnt    : INT := 2;           // 罐数（有效 1..2）[罐] / Pot count
    tVent      : TIME := T#20S;      // 泄压限时窗 [s] / Vent window
    tFill      : TIME := T#60S;      // 装料限时窗 [s] / Fill window
    tPress     : TIME := T#30S;      // 加压限时窗 [s] / Pressurise window
    tEq        : TIME := T#15S;      // 均压限时窗 [s] / Equalise window
    tDisch     : TIME := T#90S;      // 排料限时窗 [s] / Discharge window
END_VAR
VAR_OUTPUT
    bVentValve  : BOOL;                     // 泄压阀命令 [-] / Vent valve command
    bFillValve  : BOOL;                     // 装料阀命令 [-] / Fill valve command
    bPressValve : BOOL;                     // 加压阀命令 [-] / Pressurise valve command
    bEqValve    : BOOL;                     // 均压阀命令 [-] / Equalise valve command
    bDischValve : BOOL;                     // 排料阀命令 [-] / Discharge valve command
    nActivePot  : INT;                      // 当前作业罐号 [罐] / Active pot index
    nCycleCnt   : INT;                      // 完成批次数 [批] / Completed batch count
    eState      : E_DL_GasifLockPhase;      // 相位出口 [-] / Phase outlet
    eCause      : E_DL_GasifLockCause;      // 成因码出口 [-] / Cause outlet
    bError      : BOOL;                     // 故障锁存标志 [-] / Fault latch flag
    bValid      : BOOL;                     // 时序有效回执 [-] / Sequence validity receipt
END_VAR
VAR
    _eState      : E_DL_GasifLockPhase := E_DL_GasifLockPhase.eGasifLockIdle;   // 内部相位 [-]
    _eCause      : E_DL_GasifLockCause := E_DL_GasifLockCause.eGasifLockNone;   // 内部成因 [-]
    _eCauseLatch : E_DL_GasifLockCause := E_DL_GasifLockCause.eGasifLockNone;   // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;    // 故障锁存位 [-] / Fault latch
    _bCfgOk      : BOOL := TRUE;     // 组态域闸 [-] / Configuration gate
    _nPot        : INT := 1;         // 当前罐号 [-] / Current pot
    _nCnt        : INT := 0;         // 批次计数 [-] / Batch counter
    _bStartPrev  : BOOL := FALSE;    // 启动上一拍快照 [-] / Start previous snapshot
END_VAR
VAR
    tonVent  : TON;    // 泄压限时窗 / Vent window
    tonFill  : TON;    // 装料限时窗 / Fill window
    tonPress : TON;    // 加压限时窗 / Pressurise window
    tonEq    : TON;    // 均压限时窗 / Equalise window
    tonDisch : TON;    // 排料限时窗 / Discharge window
    rtRst    : R_TRIG; // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · 五个 TON 与 R_TRIG 无条件刷新（CASE 外，IN 自复位）=== *)
rtRst(CLK := bReset);
tonVent (IN := (_eState = E_DL_GasifLockPhase.eGasifLockVent)  AND (NOT tonVent.Q),  PT := tVent);
tonFill (IN := (_eState = E_DL_GasifLockPhase.eGasifLockFill)  AND (NOT tonFill.Q),  PT := tFill);
tonPress(IN := (_eState = E_DL_GasifLockPhase.eGasifLockPress) AND (NOT tonPress.Q), PT := tPress);
tonEq   (IN := (_eState = E_DL_GasifLockPhase.eGasifLockEq)    AND (NOT tonEq.Q),    PT := tEq);
tonDisch(IN := (_eState = E_DL_GasifLockPhase.eGasifLockDisch) AND (NOT tonDisch.Q), PT := tDisch);

(* === 段 1 · 组态域闸（罐数与五个时限，零窗即故障）=== *)
_bCfgOk := (nPotCnt >= 1) AND (nPotCnt <= 2) AND (tVent > T#0S) AND (tFill > T#0S)
           AND (tPress > T#0S) AND (tEq > T#0S) AND (tDisch > T#0S);
IF NOT _bCfgOk THEN
    _eCause := E_DL_GasifLockCause.eGasifLockBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF
(* 阀位校验失败（硬件反馈与命令不符）独立成因 *)
IF bValveFault AND (_eState <> E_DL_GasifLockPhase.eGasifLockIdle) THEN
    _eCause := E_DL_GasifLockCause.eGasifLockValveDev;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 2 · 复位沿 === *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _eCauseLatch := E_DL_GasifLockCause.eGasifLockNone;
    _eState := E_DL_GasifLockPhase.eGasifLockIdle;
    _nPot := 1;
    _nCnt := 0;
END_IF

(* === 段 3 · 状态机（逐罐轮换：当前罐完成排料后切下一罐）=== *)
CASE _eState OF
E_DL_GasifLockPhase.eGasifLockIdle:
    _eCause := E_DL_GasifLockCause.eGasifLockNone;
    IF bEnable AND bStart AND (NOT _bStartPrev) AND (NOT _bFaultLatch) AND _bCfgOk THEN
        _eState := E_DL_GasifLockPhase.eGasifLockVent;
    END_IF

E_DL_GasifLockPhase.eGasifLockVent:
    _eCause := E_DL_GasifLockCause.eGasifLockVenting;
    IF bVentFb THEN
        _eState := E_DL_GasifLockPhase.eGasifLockFill;
    ELSIF tonVent.Q THEN
        _eCause := E_DL_GasifLockCause.eGasifLockVentTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_GasifLockPhase.eGasifLockFill:
    _eCause := E_DL_GasifLockCause.eGasifLockFilling;
    IF bFillFb THEN
        _eState := E_DL_GasifLockPhase.eGasifLockPress;
    ELSIF tonFill.Q THEN
        _eCause := E_DL_GasifLockCause.eGasifLockFillTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_GasifLockPhase.eGasifLockPress:
    _eCause := E_DL_GasifLockCause.eGasifLockPressing;
    IF bPressFb THEN
        _eState := E_DL_GasifLockPhase.eGasifLockEq;
    ELSIF tonPress.Q THEN
        _eCause := E_DL_GasifLockCause.eGasifLockPressTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_GasifLockPhase.eGasifLockEq:
    _eCause := E_DL_GasifLockCause.eGasifLockEqualing;
    IF bEqFb THEN
        _eState := E_DL_GasifLockPhase.eGasifLockDisch;
    ELSIF tonEq.Q THEN
        _eCause := E_DL_GasifLockCause.eGasifLockEqTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_GasifLockPhase.eGasifLockDisch:
    _eCause := E_DL_GasifLockCause.eGasifLockDischarg;
    IF bDischFb THEN
        (* 换罐与计数：单点写入，罐号在 1..nPotCnt 内轮换 *)
        IF _nCnt < 30000 THEN
            _nCnt := _nCnt + 1;
        END_IF
        IF _nPot >= nPotCnt THEN
            _nPot := 1;
        ELSE
            _nPot := _nPot + 1;
        END_IF
        _eState := E_DL_GasifLockPhase.eGasifLockVent;
    ELSIF tonDisch.Q THEN
        _eCause := E_DL_GasifLockCause.eGasifLockDischTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_GasifLockPhase.eGasifLockFault:
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_GasifLockPhase.eGasifLockIdle;
    END_IF
ELSE
    _eState := E_DL_GasifLockPhase.eGasifLockFault;      // 非法枚举兜底
    _eCause := E_DL_GasifLockCause.eGasifLockIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_CASE
_bStartPrev := bStart;

(* === 段 4 · 撤使能（R20：全阀关 + 迁空闲）=== *)
IF NOT bEnable THEN
    _eState := E_DL_GasifLockPhase.eGasifLockIdle;
    _eCause := E_DL_GasifLockCause.eGasifLockNone;
END_IF

(* === 段 5 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_GasifLockPhase.eGasifLockFault) THEN
    _eState := E_DL_GasifLockPhase.eGasifLockFault;
END_IF

(* === 段 6 · 唯一最终出口段（阀命令逐相单点映射，故障侧全 FALSE）=== *)
IF _bFaultLatch THEN
    bVentValve := FALSE;
    bFillValve := FALSE;
    bPressValve := FALSE;
    bEqValve := FALSE;
    bDischValve := FALSE;
    bValid := FALSE;
ELSE
    bVentValve := (_eState = E_DL_GasifLockPhase.eGasifLockVent);
    bFillValve := (_eState = E_DL_GasifLockPhase.eGasifLockFill);
    bPressValve := (_eState = E_DL_GasifLockPhase.eGasifLockPress);
    bEqValve := (_eState = E_DL_GasifLockPhase.eGasifLockEq);
    bDischValve := (_eState = E_DL_GasifLockPhase.eGasifLockDisch);
    bValid := (_eState <> E_DL_GasifLockPhase.eGasifLockIdle);
END_IF
nActivePot := _nPot;
nCycleCnt := _nCnt;
eState := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError := _bFaultLatch;
END_FUNCTION_BLOCK
