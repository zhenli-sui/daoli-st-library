(*
  Component : FB_DL_GrainDustExplosionGuard
  Category  : DL_Base ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 粮食粉尘防爆联锁：除尘器压差、火花探测、泄爆阀状态、输送机运行四路联锁与分级报警。
              分级：火花探测或压差超限 → 一级警告（不停机）；泄爆阀开启或两级越限 → 二级跳车（锁存）。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : 压差 1.8 kPa（上限 2.5，正常）、bSpark=FALSE、bVentOpen=FALSE、bConvRun=TRUE
              → 越限计数 0 → 无报警；若 bSpark=TRUE → 一级 bWarn=TRUE、bTrip=FALSE
              → 同时 bVentOpen=TRUE → 二级 bTrip=TRUE、bConvPermit=FALSE
  边界安全  : 三路 TON 无条件刷新且 IN 含 NOT .Q（R7/R188）；压差阈值域闸；
              压差非有限按最不利（判越限）参与，安全侧不静默放行；
              故障/跳车侧 bConvPermit 与 bFanPermit 一律 FALSE（常量安全侧）。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_GrainDustPhase :
(
    eGrainDustIdle  := 0,    // 空闲：未投运 / Idle, not in service
    eGrainDustRun   := 10,   // 运行：四路监视 / Running, four channels watched
    eGrainDustWarn  := 20,   // 一级警告 / Level 1 warning
    eGrainDustFault := 90    // 二级跳车 / Level 2 trip
);
END_TYPE
TYPE E_DL_GrainDustCause :
(
    eGrainDustNone      := 0,    // 信息级：无事件 / Info: no event
    eGrainDustOk        := 1,    // 信息级：四路正常 / Info: all channels normal
    eGrainDustSpark     := 2,    // 信息级：火花探测报警 / Info: spark detected
    eGrainDustDpHigh    := 3,    // 信息级：除尘压差超限 / Info: filter differential pressure high
    eGrainDustBadCfg    := 10,   // 故障级：阈值非法 / Fault: bad limit
    eGrainDustNonFinite := 11,   // 故障级：压差非有限 / Fault: non-finite pressure
    eGrainDustVentOpen  := 12,   // 故障级：泄爆阀开启 / Fault: explosion vent opened
    eGrainDustTrip      := 13,   // 故障级：两级越限跳车 / Fault: trip on double violation
    eGrainDustIllegal   := 14    // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_GrainDustExplosionGuard
VAR_INPUT
    bEnable    : BOOL := FALSE;      // 使能 [-] / Enable
    bReset     : BOOL := FALSE;      // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    fFilterDpKpa : LREAL := 1.8;     // 除尘器压差 [kPa] / Filter differential pressure
    fDpMaxKpa  : LREAL := 2.5;       // 压差上限 [kPa] / Pressure limit
    bSpark     : BOOL := FALSE;      // 火花探测信号 [-] / Spark detection
    bVentOpen  : BOOL := FALSE;      // 泄爆阀开启反馈 [-] / Explosion vent opened
    bConvRun   : BOOL := FALSE;      // 输送机运行反馈（联锁条件）[-] / Conveyor running
    tWarn      : TIME := T#3S;       // 警告确认时长 [s] / Warning dwell
    fEps       : LREAL := 1.0E-6;    // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    bWarn       : BOOL;                     // 一级警告 [-] / Level 1 warning
    bTrip       : BOOL;                     // 二级跳车锁存 [-] / Level 2 trip latch
    bConvPermit : BOOL;                     // 输送机许可 [-] / Conveyor permission
    bFanPermit  : BOOL;                     // 除尘风机许可 [-] / Dust fan permission
    nCauseCnt   : INT;                      // 本拍越限项数 [项] / Violation count
    eState      : E_DL_GrainDustPhase;      // 相位出口 [-] / Phase outlet
    eCause      : E_DL_GrainDustCause;      // 成因码出口 [-] / Cause outlet
    bError      : BOOL;                     // 故障锁存标志 [-] / Fault latch flag
    bValid      : BOOL;                     // 联锁有效回执 [-] / Interlock validity receipt
END_VAR
VAR
    _eState      : E_DL_GrainDustPhase := E_DL_GrainDustPhase.eGrainDustIdle;   // 内部相位 [-]
    _eCause      : E_DL_GrainDustCause := E_DL_GrainDustCause.eGrainDustNone;   // 内部成因 [-]
    _eCauseLatch : E_DL_GrainDustCause := E_DL_GrainDustCause.eGrainDustNone;   // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;    // 故障锁存位 [-] / Fault latch
    _bFin        : BOOL := TRUE;     // 压差有限性闸 [-] / Finiteness gate
    _bDom        : BOOL := TRUE;     // 阈值域闸 [-] / Limit gate
    _bDpBad      : BOOL;             // 压差越限 [-] / Pressure violated
    _nCnt        : INT;              // 越限项数 [-] / Violation count
    _bSparkIn    : BOOL;             // 火花警告计时使能 [-] / Spark timer enable
END_VAR
VAR
    tonSpark : TON;                  // 火花警告确认窗 / Spark warning window
    rtRst    : R_TRIG;               // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · TON 与 R_TRIG 无条件刷新（CASE 外，IN 自复位）=== *)
rtRst(CLK := bReset);
_bSparkIn := bEnable AND bSpark AND (NOT tonSpark.Q);
tonSpark(IN := _bSparkIn, PT := tWarn);

(* === 段 1 · 压差有限性闸 + 阈值域闸 === *)
_bFin := (fFilterDpKpa = fFilterDpKpa) AND (fDpMaxKpa = fDpMaxKpa) AND (fEps = fEps);
_bDom := (fDpMaxKpa > 0.0) AND (tWarn > T#0S);
(* 压差越限：非有限按越限计入（安全侧） *)
_bDpBad := (NOT _bFin) OR (fFilterDpKpa > fDpMaxKpa);

(* === 段 2 · 越限计数与故障置锁（逐路独立归因，R190）=== *)
_nCnt := 0;
IF bSpark THEN
    _nCnt := _nCnt + 1;
END_IF
IF _bDpBad THEN
    _nCnt := _nCnt + 1;
END_IF
IF bVentOpen THEN
    _nCnt := _nCnt + 1;
END_IF
IF NOT bConvRun THEN
    _nCnt := _nCnt + 1;
END_IF
IF NOT _bFin THEN
    _eCause := E_DL_GrainDustCause.eGrainDustNonFinite;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF NOT _bDom THEN
    _eCause := E_DL_GrainDustCause.eGrainDustBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF bVentOpen THEN
    _eCause := E_DL_GrainDustCause.eGrainDustVentOpen;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF _nCnt >= 2 THEN
    _eCause := E_DL_GrainDustCause.eGrainDustTrip;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 3 · 复位沿 === *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _eCauseLatch := E_DL_GrainDustCause.eGrainDustNone;
    _eState := E_DL_GrainDustPhase.eGrainDustIdle;
END_IF

(* === 段 4 · 状态机 === *)
CASE _eState OF
E_DL_GrainDustPhase.eGrainDustIdle:
    _eCause := E_DL_GrainDustCause.eGrainDustNone;
    IF bEnable AND (NOT _bFaultLatch) AND _bDom THEN
        _eState := E_DL_GrainDustPhase.eGrainDustRun;
    END_IF

E_DL_GrainDustPhase.eGrainDustRun:
    _eCause := E_DL_GrainDustCause.eGrainDustOk;
    IF _nCnt >= 2 THEN
        _eState := E_DL_GrainDustPhase.eGrainDustFault;
    ELSIF tonSpark.Q OR _bDpBad THEN
        _eState := E_DL_GrainDustPhase.eGrainDustWarn;
        IF tonSpark.Q THEN
            _eCause := E_DL_GrainDustCause.eGrainDustSpark;
        ELSE
            _eCause := E_DL_GrainDustCause.eGrainDustDpHigh;
        END_IF
    END_IF

E_DL_GrainDustPhase.eGrainDustWarn:
    IF tonSpark.Q THEN
        _eCause := E_DL_GrainDustCause.eGrainDustSpark;
    ELSIF _bDpBad THEN
        _eCause := E_DL_GrainDustCause.eGrainDustDpHigh;
    END_IF
    IF _nCnt >= 2 THEN
        _eState := E_DL_GrainDustPhase.eGrainDustFault;
    ELSIF (NOT tonSpark.Q) AND (NOT _bDpBad) THEN
        _eState := E_DL_GrainDustPhase.eGrainDustRun;    // 两条退出条件：越限升级 / 越限消失
    END_IF

E_DL_GrainDustPhase.eGrainDustFault:
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_GrainDustPhase.eGrainDustIdle;
    END_IF
ELSE
    _eState := E_DL_GrainDustPhase.eGrainDustFault;      // 非法枚举兜底
    _eCause := E_DL_GrainDustCause.eGrainDustIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_CASE

(* === 段 5 · 撤使能（R20：两许可撤销 + 迁空闲 + 警告清）=== *)
IF NOT bEnable THEN
    _eState := E_DL_GrainDustPhase.eGrainDustIdle;
END_IF

(* === 段 6 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_GrainDustPhase.eGrainDustFault) THEN
    _eState := E_DL_GrainDustPhase.eGrainDustFault;
END_IF

(* === 段 7 · 唯一最终出口段（跳车侧两许可常量 FALSE）=== *)
IF _bFaultLatch THEN
    bConvPermit := FALSE;
    bFanPermit := FALSE;
    bTrip := TRUE;
    bWarn := FALSE;
    bValid := FALSE;
ELSE
    bConvPermit := (_eState = E_DL_GrainDustPhase.eGrainDustRun)
                   OR (_eState = E_DL_GrainDustPhase.eGrainDustWarn);
    bFanPermit := (_eState <> E_DL_GrainDustPhase.eGrainDustIdle);
    bTrip := FALSE;
    bWarn := (_eState = E_DL_GrainDustPhase.eGrainDustWarn);
    bValid := (_eState <> E_DL_GrainDustPhase.eGrainDustIdle);
END_IF
nCauseCnt := _nCnt;
eState := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError := _bFaultLatch;
END_FUNCTION_BLOCK
