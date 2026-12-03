(*
  Component : FB_DL_BofLanceHeightCtrl
  Category  : DL_Algo ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 氧枪枪位单环闭环：给定枪位与吹氧流量前馈，含死区、速率限幅与偏差超时保持。
              P 律：ΔOut = Kp·(Sp - Pv)；前馈：流偏差 × 前馈增益（补偿流量扰动引起的枪位漂移）；
              速率限幅：|ΔOut| ≤ fRateMax·fDtSec；死区内不修正（保当前输出，不抖）。
              偏差持续时间 ≥ tDevHold → 进保持相（eBofLanceHold，信息级，不锁存故障）。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : fHeightSp=1.20 m、fHeightPv=1.05 m、fKp=40 %/m、fDeadband=0.01 m、fRateMax=8 %/s、fDtSec=0.1
              → 误差 0.15 m > 死区 → ΔOut = 40×0.15 = 6.0 %，步限幅 0.8 % → 本拍 ΔOut = 0.8 %
              → 若 fOut 初值 50 % → fOutPct = 50.8 %
  边界安全  : fDtSec / fRateMax / fOutMax-fOutMin 正域闸；死区非负；入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；
              故障侧出口改写为 0.0（常量，不取闸内判据量，FB32-4）；偏差计时 TON 无条件刷新（R7）。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_BofLancePhase :
(
    eBofLanceIdle  := 0,    // 空闲：无输出指令 / Idle, no output command
    eBofLanceTrack := 10,   // 跟踪相：P 律 + 前馈修正 / Tracking with P law and feedforward
    eBofLanceHold  := 20,   // 保持相：偏差超时，冻结输出 / Hold, output frozen after deviation timeout
    eBofLanceFault := 90    // 故障安全相：出口归零，等复位 / Fault safe phase, output forced to zero
);
END_TYPE
TYPE E_DL_BofLanceCause :
(
    eBofLanceNone      := 0,   // 信息级：无事件 / Info: no event
    eBofLanceTracking  := 1,   // 信息级：跟踪中 / Info: tracking
    eBofLanceDevHold   := 2,   // 信息级：偏差超时转保持 / Info: deviation timeout, output held
    eBofLanceInBand    := 3,   // 信息级：已入死区带 / Info: within dead band
    eBofLanceBadCfg    := 10,  // 故障级：组态域外 / Fault: configuration out of domain
    eBofLanceNonFinite := 11,  // 故障级：输入或出口非有限 / Fault: non-finite input or outlet
    eBofLanceIllegal   := 12   // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_BofLanceHeightCtrl
VAR_INPUT
    bEnable     : BOOL := FALSE;      // 使能 [-] / Enable
    bStart      : BOOL := FALSE;      // 启动电平 [-] / Start level
    bReset      : BOOL := FALSE;      // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    fHeightSp   : LREAL := 1.20;      // 枪位设定 [m] / Lance height setpoint
    fHeightPv   : LREAL := 1.20;      // 枪位实测 [m] / Lance height measured
    fFlowPv     : LREAL := 30000.0;   // 吹氧流量实测 [Nm3/h] / Measured oxygen flow
    fFlowRef    : LREAL := 30000.0;   // 吹氧流量基准 [Nm3/h] / Reference oxygen flow
    fFlowFfGain : LREAL := 0.0005;    // 流量前馈增益 [%/Nm3/h] / Flow feedforward gain
    fKp         : LREAL := 40.0;      // 枪位比例增益 [%/m] / Height proportional gain
    fDeadband   : LREAL := 0.01;      // 枪位死区半宽 [m] / Height dead band half width
    fRateMax    : LREAL := 8.0;       // 输出速率上限 [%/s] / Output rate limit
    fOutMin     : LREAL := 0.0;       // 输出下限 [%] / Output lower limit
    fOutMax     : LREAL := 100.0;     // 输出上限 [%] / Output upper limit
    fDtSec      : LREAL := 0.1;       // 任务周期 [s] / Task cycle time
    tDevHold    : TIME := T#10S;      // 偏差超时转保持时限 [s] / Deviation hold timeout
    fEps        : LREAL := 1.0E-6;    // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fHeightCmd  : LREAL;              // 枪位指令（映射设定经限幅后值）[m] / Height command
    fOutPct     : LREAL;              // 执行机构输出 [%] / Actuator output
    bInBand     : BOOL;               // 已入死区带标志 [-] / Within dead band
    bHeld       : BOOL;               // 保持相标志（信息级）[-] / Hold phase flag
    eState      : E_DL_BofLancePhase; // 相位出口 [-] / Phase outlet
    eCause      : E_DL_BofLanceCause; // 成因码出口 [-] / Cause outlet
    bError      : BOOL;               // 故障锁存标志 [-] / Fault latch flag
    bValid      : BOOL;               // 闭环有效回执 [-] / Loop validity receipt
    tDevElapsed : TIME;               // 偏差持续时长 [s] / Deviation dwell time
END_VAR
VAR
    _eState      : E_DL_BofLancePhase := E_DL_BofLancePhase.eBofLanceIdle;   // 内部相位 [-] / Internal phase
    _eCause      : E_DL_BofLanceCause := E_DL_BofLanceCause.eBofLanceNone;   // 内部成因 [-]
    _eCauseLatch : E_DL_BofLanceCause := E_DL_BofLanceCause.eBofLanceNone;   // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;     // 故障锁存位 [-] / Fault latch
    _bFin        : BOOL := TRUE;      // 入参有限性闸 [-] / Finiteness gate
    _bDom        : BOOL := TRUE;      // 入参域闸 [-] / Domain gate
    _bOutFin     : BOOL := TRUE;      // 出口集有限性闸 [-] / Outlet finiteness gate
    _fErr        : LREAL;             // 枪位误差 [m] / Height error
    _fDelta      : LREAL;             // 本拍输出增量 [%] / Output increment
    _fOutRaw     : LREAL;             // 未限幅输出 [%] / Unlimited output
    _fOut        : LREAL := 0.0;      // 输出保持量 [%] / Held output
    _fStepMax    : LREAL;             // 本拍允许最大步长 [%] / Maximum step per scan
    _bTonIn      : BOOL;              // 偏差计时使能 [-] / Deviation timer enable
    _tDev        : TIME;              // 偏差计时快照 [s] / Deviation timer snapshot
END_VAR
VAR CONSTANT
    DL_BLH_SP_MIN : LREAL := 0.0;     // 枪位设定下限 [m] / Setpoint lower bound
    DL_BLH_SP_MAX : LREAL := 3.0;     // 枪位设定上限 [m] / Setpoint upper bound
END_VAR
VAR
    tonDev : TON;                     // 偏差持续计时器 / Deviation dwell timer
    rtRst  : R_TRIG;                  // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · 实例无条件周期刷新（R7：CASE 之外）=== *)
rtRst(CLK := bReset);
_bTonIn := bEnable AND bStart AND (NOT tonDev.Q);
tonDev(IN := _bTonIn, PT := tDevHold);
_tDev := tonDev.ET;

(* === 段 1 · 入参非有限闸：显式枚举全部 14 个浮点入参 === *)
_bFin := (NOT ((fHeightSp <> fHeightSp) OR (fHeightPv <> fHeightPv) OR (fFlowPv <> fFlowPv)
          OR (fFlowRef <> fFlowRef) OR (fFlowFfGain <> fFlowFfGain) OR (fKp <> fKp)
          OR (fDeadband <> fDeadband) OR (fRateMax <> fRateMax) OR (fOutMin <> fOutMin)
          OR (fOutMax <> fOutMax) OR (fDtSec <> fDtSec) OR (fEps <> fEps)))
        AND (NOT (((fHeightSp - fHeightSp) <> (fHeightSp - fHeightSp))
              OR ((fHeightPv - fHeightPv) <> (fHeightPv - fHeightPv))
              OR ((fFlowPv - fFlowPv) <> (fFlowPv - fFlowPv))
              OR ((fFlowRef - fFlowRef) <> (fFlowRef - fFlowRef))
              OR ((fFlowFfGain - fFlowFfGain) <> (fFlowFfGain - fFlowFfGain))
              OR ((fKp - fKp) <> (fKp - fKp))
              OR ((fDeadband - fDeadband) <> (fDeadband - fDeadband))
              OR ((fRateMax - fRateMax) <> (fRateMax - fRateMax))
              OR ((fOutMin - fOutMin) <> (fOutMin - fOutMin))
              OR ((fOutMax - fOutMax) <> (fOutMax - fOutMax))
              OR ((fDtSec - fDtSec) <> (fDtSec - fDtSec))
              OR ((fEps - fEps) <> (fEps - fEps))));

(* === 段 2 · 组态域闸（参与换算的每个引脚均入闸）=== *)
_bDom := (fDtSec > fEps) AND (fRateMax > fEps) AND (fOutMax > fOutMin)
         AND (fDeadband >= 0.0) AND (fKp >= 0.0)
         AND (fHeightSp >= DL_BLH_SP_MIN) AND (fHeightSp <= DL_BLH_SP_MAX);

(* === 段 3 · 故障闸置锁（三行内置 bError 配对，R45）=== *)
IF NOT _bFin THEN
    _eCause := E_DL_BofLanceCause.eBofLanceNonFinite;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF NOT _bDom THEN
    _eCause := E_DL_BofLanceCause.eBofLanceBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 4 · 复位沿（清锁存 + 迁相 + 清保持量，R20）=== *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _eCauseLatch := E_DL_BofLanceCause.eBofLanceNone;
    _eState := E_DL_BofLancePhase.eBofLanceIdle;
    _fOut := 0.0;
END_IF

(* === 段 5 · 状态机（ENUM + CASE + ELSE 兜底，R6）=== *)
_fErr := fHeightSp - fHeightPv;
CASE _eState OF
E_DL_BofLancePhase.eBofLanceIdle:
    _fOut := 0.0;                                     // 空闲输出零
    _eCause := E_DL_BofLanceCause.eBofLanceNone;
    IF bEnable AND bStart AND (NOT _bFaultLatch) THEN
        _eState := E_DL_BofLancePhase.eBofLanceTrack;  // 迁入跟踪相（安全相迁移带闸复检）
    END_IF

E_DL_BofLancePhase.eBofLanceTrack:
    IF ABS(_fErr) <= fDeadband THEN
        _eCause := E_DL_BofLanceCause.eBofLanceInBand;   // 死区内保持，不修正
    ELSE
        _fDelta := fKp * _fErr + fFlowFfGain * (fFlowPv - fFlowRef);   // P 律 + 流量前馈
        _fStepMax := fRateMax * fDtSec;                  // 本拍步长上限
        IF _fDelta > _fStepMax THEN
            _fDelta := _fStepMax;
        ELSIF _fDelta < -_fStepMax THEN
            _fDelta := -_fStepMax;
        END_IF
        _fOutRaw := _fOut + _fDelta;                     // 累计输出
        IF _fOutRaw > fOutMax THEN
            _fOut := fOutMax;
        ELSIF _fOutRaw < fOutMin THEN
            _fOut := fOutMin;
        ELSE
            _fOut := _fOutRaw;
        END_IF
        _eCause := E_DL_BofLanceCause.eBofLanceTracking;
    END_IF
    (* 偏差超时转保持（窗到且偏差仍在带外）*)
    IF tonDev.Q AND (ABS(_fErr) > fDeadband) THEN
        _eCause := E_DL_BofLanceCause.eBofLanceDevHold;
        _eState := E_DL_BofLancePhase.eBofLanceHold;
    END_IF

E_DL_BofLancePhase.eBofLanceHold:
    (* 保持相：输出冻结末值，偏差回带内且计时器复位后回跟踪 *)
    IF (ABS(_fErr) <= fDeadband) AND (NOT tonDev.Q) THEN
        _eCause := E_DL_BofLanceCause.eBofLanceInBand;
        _eState := E_DL_BofLancePhase.eBofLanceTrack;
    END_IF

E_DL_BofLancePhase.eBofLanceFault:
    _fOut := 0.0;                                     // 故障安全侧输出零
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_BofLancePhase.eBofLanceIdle;
    END_IF
ELSE
    _eState := E_DL_BofLancePhase.eBofLanceFault;     // 非法枚举值兜底
    _eCause := E_DL_BofLanceCause.eBofLanceIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_CASE

(* === 段 6 · 撤使能（R20：输出与计时同时清零）=== *)
IF NOT bEnable THEN
    _eState := E_DL_BofLancePhase.eBofLanceIdle;
    _fOut := 0.0;
    _eCause := E_DL_BofLanceCause.eBofLanceNone;
END_IF

(* === 段 7 · 锁存迁相闸（置于解除段之后，R258）=== *)
IF _bFaultLatch AND (_eState <> E_DL_BofLancePhase.eBofLanceFault) THEN
    _eState := E_DL_BofLancePhase.eBofLanceFault;
END_IF

(* === 段 8 · 出口集非有限闸 === *)
_bOutFin := (NOT ((_fOut <> _fOut) OR (_fErr <> _fErr)))
            AND (NOT (((_fOut - _fOut) <> (_fOut - _fOut)) OR ((_fErr - _fErr) <> (_fErr - _fErr))));
IF NOT _bOutFin THEN
    _bFaultLatch := TRUE;
    _eCauseLatch := E_DL_BofLanceCause.eBofLanceNonFinite;
    _eState := E_DL_BofLancePhase.eBofLanceFault;
END_IF

(* === 段 9 · 唯一最终出口段（三集合并集，故障改写实值出口为常量 0.0）=== *)
IF _bFaultLatch THEN
    fOutPct    := 0.0;
    fHeightCmd := 0.0;
    bInBand    := FALSE;
    bHeld      := FALSE;
    bValid     := FALSE;
ELSE
    fOutPct    := _fOut;
    fHeightCmd := fHeightSp;                          // 枪位指令 = 设定（限幅序在段 2 闸内）
    bInBand    := (ABS(_fErr) <= fDeadband);
    bHeld      := (_eState = E_DL_BofLancePhase.eBofLanceHold);
    bValid     := (_eState <> E_DL_BofLancePhase.eBofLanceIdle);
END_IF
eState      := _eState;
eCause      := _eCauseLatch;                          // 故障期锁存回放，非故障期成因
IF NOT _bFaultLatch THEN
    eCause := _eCause;
END_IF
bError      := _bFaultLatch;
tDevElapsed := _tDev;
END_FUNCTION_BLOCK
