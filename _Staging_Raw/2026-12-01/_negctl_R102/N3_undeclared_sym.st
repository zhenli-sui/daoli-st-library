(*
  Component : FB_DL_BofLadleTiltAxisLimit
  Category  : DL_Motion ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 钢包倾动轴运动封装：位置指令限幅、软限位、速度斜坡与堵转超时保护。
              指令限幅：目标位置夹到 [fSoftLo, fSoftHi]；斜坡：位置指令按 fVelMax 逐步逼近限幅目标；
              堵转判据：有速度指令而位置反馈变化 |Δ| < fStallTol 持续 tStall → 故障锁存。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : fPosTarget=125°、fSoftHi=120°、fVelMax=2 °/s、fDtSec=0.1
              → 限幅后目标 120°，本拍步长上限 0.2°；从 100° 起需 100 拍（10 s）到达 120°
              → fPosCmd 依次 100.2 / 100.4 / … / 120.0
  边界安全  : fVelMax / fDtSec /（fSoftHi-fSoftLo）正域闸；位置反馈非有限即故障（不得据此推进）；
              入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；故障侧 fPosCmd 保持末值、fVelCmd 归 0.0（常量）。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_BofTiltPhase :
(
    eBofTiltIdle  := 0,    // 空闲：无使能，指令冻结 / Idle, command frozen
    eBofTiltRamp  := 10,   // 斜坡相：按速度上限逼近限幅目标 / Ramping to the clamped target
    eBofTiltInPos := 20,   // 到位相：指令与目标一致 / In position
    eBofTiltFault := 90    // 故障安全相：速度归零 / Fault safe phase, velocity zeroed
);
END_TYPE
TYPE E_DL_BofTiltCause :
(
    eBofTiltNone      := 0,    // 信息级：无事件 / Info: no event
    eBofTiltSoftHi    := 1,    // 信息级：触上软限位 / Info: upper soft limit reached
    eBofTiltSoftLo    := 2,    // 信息级：触下软限位 / Info: lower soft limit reached
    eBofTiltRamping   := 3,    // 信息级：斜坡进行中 / Info: ramping
    eBofTiltBadCfg    := 10,   // 故障级：组态域外（软限位倒置 / 速度为零） / Fault: bad configuration
    eBofTiltNonFinite := 11,   // 故障级：位反非有限 / Fault: non-finite position feedback
    eBofTiltStall     := 12,   // 故障级：堵转超时 / Fault: stall timeout
    eBofTiltIllegal   := 13    // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_BofLadleTiltAxisLimit
VAR_INPUT
    bEnable   : BOOL := FALSE;      // 使能 [-] / Enable
    bStart    : BOOL := FALSE;      // 启动电平 [-] / Start level
    bReset    : BOOL := FALSE;      // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    fPosTarget: LREAL := 0.0;       // 目标角度（未限幅）[°] / Raw target angle
    fPosAct   : LREAL := 0.0;       // 实际角度反馈 [°] / Actual angle feedback
    fSoftHi   : LREAL := 120.0;     // 上软限位 [°] / Upper soft limit
    fSoftLo   : LREAL := -5.0;      // 下软限位 [°] / Lower soft limit
    fVelMax   : LREAL := 2.0;       // 最大角速度 [°/s] / Maximum angular velocity
    fStallTol : LREAL := 0.02;      // 堵转位置判定容差 [°] / Stall position tolerance
    fDtSec    : LREAL := 0.1;       // 任务周期 [s] / Task cycle time
    tStall    : TIME := T#3S;       // 堵转判定时长 [s] / Stall detection time
    fEps      : LREAL := 1.0E-6;    // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fPosCmd    : LREAL;                        // 位置指令（限幅 + 斜坡后）[°] / Ramped position command
    fVelCmd    : LREAL;                        // 速度指令 [°/s] / Velocity command
    bHiLimited : BOOL;                         // 触上软限位标志 [-] / Upper soft limit hit
    bLoLimited : BOOL;                         // 触下软限位标志 [-] / Lower soft limit hit
    bStallFault: BOOL;                         // 堵转故障锁存标志 [-] / Stall fault latch
    eState     : E_DL_BofTiltPhase;            // 相位出口 [-] / Phase outlet
    eCause     : E_DL_BofTiltCause;            // 成因码出口 [-] / Cause outlet
    bError     : BOOL;                         // 故障标志（与码配对）[-] / Fault flag
    bValid     : BOOL;                         // 运动有效回执 [-] / Motion validity receipt
END_VAR
VAR
    _eState      : E_DL_BofTiltPhase := E_DL_BofTiltPhase.eBofTiltIdle;    // 内部相位 [-]
    _eCause      : E_DL_BofTiltCause := E_DL_BofTiltCause.eBofTiltNone;    // 内部成因 [-]
    _eCauseLatch : E_DL_BofTiltCause := E_DL_BofTiltCause.eBofTiltNone;    // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;   // 故障锁存位 [-] / Fault latch
    _bFin        : BOOL := TRUE;    // 入参有限性闸 [-] / Finiteness gate
    _bDom        : BOOL := TRUE;    // 入参域闸 [-] / Domain gate
    _bOutFin     : BOOL := TRUE;    // 出口集有限性闸 [-] / Outlet finiteness gate
    _fTgtClamp   : LREAL := 0.0;    // 限幅后目标 [°] / Clamped target
    _fCmd        : LREAL := 0.0;    // 位置指令保持量 [°] / Held position command
    _fStepMax    : LREAL;           // 本拍最大步长 [°] / Maximum step
    _fDiff       : LREAL;           // 目标与指令差 [°] / Command to target difference
    _fPosPrev    : LREAL := 0.0;    // 位置反馈上一拍快照 [°] / Previous feedback snapshot
    _fVel        : LREAL;           // 速度指令中间量 [°/s] / Intermediate velocity
    _bStallIn    : BOOL;            // 堵转计时使能 [-] / Stall timer enable
    _tStall      : TIME;            // 堵转计时快照 [s] / Stall timer snapshot
    _bFirst      : BOOL := TRUE;    // 首拍初始化标志 [-] / First scan flag
END_VAR
VAR
    tonStall : TON;                 // 堵转持续计时器 / Stall dwell timer
    rtRst    : R_TRIG;              // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · 实例无条件周期刷新（R7）=== *)
rtRst(CLK := bReset);
(* 首拍把指令初始化为当前反馈，避免上电从 0° 猛冲（FB50-2 首扫初始化）*)
IF _bFirst THEN
    _fCmd := fPosAct;
    _fPosPrev := fPosAct;
    _bFirst := FALSE;
END_IF
_bStallIn := bEnable AND bStart AND (ABS(_fVel) > fEps) AND (NOT tonStall.Q);
tonStall(IN := _bStallIn, PT := tStall);
_tStall := tonStall.ET;
_fVel := 0.0;

(* === 段 1 · 入参非有限闸（全部 8 个浮点入参）=== *)
_bFin := (NOT ((fPosTarget <> fPosTarget) OR (fPosAct <> fPosAct) OR (fSoftHi <> fSoftHi)
          OR (fSoftLo <> fSoftLo) OR (fVelMax <> fVelMax) OR (fStallTol <> fStallTol)
          OR (fDtSec <> fDtSec) OR (fEps <> fEps)))
        AND (NOT (((fPosTarget - fPosTarget) <> (fPosTarget - fPosTarget))
              OR ((fPosAct - fPosAct) <> (fPosAct - fPosAct))
              OR ((fSoftHi - fSoftHi) <> (fSoftHi - fSoftHi))
              OR ((fSoftLo - fSoftLo) <> (fSoftLo - fSoftLo))
              OR ((fVelMax - fVelMax) <> (fVelMax - fVelMax))
              OR ((fStallTol - fStallTol) <> (fStallTol - fStallTol))
              OR ((fDtSec - fDtSec) <> (fDtSec - fDtSec))
              OR ((fEps - fEps) <> (fEps - fEps))));

(* === 段 2 · 组态域闸 === *)
_bDom := (fDtSec > fEps) AND (fVelMax > fEps) AND (fStallTol >= 0.0)
         AND (fSoftHi > fSoftLo);        // 软限位未倒置

(* === 段 3 · 故障闸置锁 === *)
IF NOT _bFin THEN
    _eCause := E_DL_BofTiltCause.eBofTiltNonFinite;
    _bFaultLatch := TRUE;
    _eCauseLatchGhost := _eCause;
ELSIF NOT _bDom THEN
    _eCause := E_DL_BofTiltCause.eBofTiltBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF
IF tonStall.Q AND (ABS(fPosAct - _fPosPrev) < fStallTol) THEN
    _eCause := E_DL_BofTiltCause.eBofTiltStall;      // 有速度指令而位置不变化
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 4 · 复位沿 === *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _eCauseLatch := E_DL_BofTiltCause.eBofTiltNone;
    _eState := E_DL_BofTiltPhase.eBofTiltIdle;
    _fCmd := fPosAct;
END_IF

(* === 段 5 · 状态机 === *)
CASE _eState OF
E_DL_BofTiltPhase.eBofTiltIdle:
    _fCmd := fPosAct;                                  // 空闲：指令跟随便反馈（不推动）
    _eCause := E_DL_BofTiltCause.eBofTiltNone;
    IF bEnable AND bStart AND (NOT _bFaultLatch) THEN
        _eState := E_DL_BofTiltPhase.eBofTiltRamp;     // 安全相迁移带闸复检
    END_IF

E_DL_BofTiltPhase.eBofTiltRamp:
    (* 目标限幅（先限幅再算差，判据与出口同源）*)
    IF fPosTarget > fSoftHi THEN
        _fTgtClamp := fSoftHi;
        _eCause := E_DL_BofTiltCause.eBofTiltSoftHi;
    ELSIF fPosTarget < fSoftLo THEN
        _fTgtClamp := fSoftLo;
        _eCause := E_DL_BofTiltCause.eBofTiltSoftLo;
    ELSE
        _fTgtClamp := fPosTarget;
        _eCause := E_DL_BofTiltCause.eBofTiltRamping;
    END_IF
    _fDiff := _fTgtClamp - _fCmd;
    _fStepMax := fVelMax * fDtSec;                     // 步长上限 [°]
    IF ABS(_fDiff) <= _fStepMax THEN
        _fCmd := _fTgtClamp;
        _fVel := _fDiff / fDtSec;                      // 分母已闸
        _eState := E_DL_BofTiltPhase.eBofTiltInPos;
    ELSE
        IF _fDiff > 0.0 THEN
            _fCmd := _fCmd + _fStepMax;
            _fVel := fVelMax;
        ELSE
            _fCmd := _fCmd - _fStepMax;
            _fVel := -fVelMax;
        END_IF
    END_IF
    (* 二次限幅：数值累积不得越软限位 *)
    IF _fCmd > fSoftHi THEN
        _fCmd := fSoftHi;
    ELSIF _fCmd < fSoftLo THEN
        _fCmd := fSoftLo;
    END_IF

E_DL_BofTiltPhase.eBofTiltInPos:
    _fCmd := _fTgtClamp;                               // 到位保持
    _fVel := 0.0;
    _fDiff := _fTgtClamp - _fCmd;
    IF ABS(_fDiff) > fVelMax * fDtSec THEN
        _eState := E_DL_BofTiltPhase.eBofTiltRamp;     // 目标再变则回斜坡相
    END_IF

E_DL_BofTiltPhase.eBofTiltFault:
    _fVel := 0.0;                                      // 故障相速度归零，位置指令冻结末值
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_BofTiltPhase.eBofTiltIdle;
    END_IF
ELSE
    _eState := E_DL_BofTiltPhase.eBofTiltFault;        // 非法枚举兜底
    _eCause := E_DL_BofTiltCause.eBofTiltIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
    _fVel := 0.0;
END_CASE

(* === 段 6 · 撤使能（R20：速度清零 + 位置指令随反馈 + 堵转计时复位）=== *)
IF NOT bEnable THEN
    _eState := E_DL_BofTiltPhase.eBofTiltIdle;
    _fVel := 0.0;
    _fCmd := fPosAct;
    _eCause := E_DL_BofTiltCause.eBofTiltNone;
END_IF

(* === 段 7 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_BofTiltPhase.eBofTiltFault) THEN
    _eState := E_DL_BofTiltPhase.eBofTiltFault;
END_IF

(* === 段 8 · 出口集非有限闸 === *)
_bOutFin := (NOT ((_fCmd <> _fCmd) OR (_fVel <> _fVel) OR (_fTgtClamp <> _fTgtClamp)))
            AND (NOT (((_fCmd - _fCmd) <> (_fCmd - _fCmd))
                  OR ((_fVel - _fVel) <> (_fVel - _fVel))
                  OR ((_fTgtClamp - _fTgtClamp) <> (_fTgtClamp - _fTgtClamp))));
IF NOT _bOutFin THEN
    _bFaultLatch := TRUE;
    _eCauseLatch := E_DL_BofTiltCause.eBofTiltNonFinite;
    _eState := E_DL_BofTiltPhase.eBofTiltFault;
END_IF

(* === 段 9 · 唯一最终出口段 === *)
IF _bFaultLatch THEN
    fVelCmd     := 0.0;                                // 故障安全侧：速度常量 0.0
    fPosCmd     := _fCmd;                              // 位置指令冻结末值（不伪造位置）
    bStallFault := (_eCauseLatch = E_DL_BofTiltCause.eBofTiltStall) OR bStallFault;
    bValid      := FALSE;
ELSE
    fVelCmd     := _fVel;
    fPosCmd     := _fCmd;
    bStallFault := FALSE;
    bValid      := (_eState <> E_DL_BofTiltPhase.eBofTiltIdle);
END_IF
bHiLimited := (fPosTarget >= fSoftHi) AND _bDom;       // 判据取原始目标值
bLoLimited := (fPosTarget <= fSoftLo) AND _bDom;
eState     := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;                            // 锁存回放
ELSE
    eCause := _eCause;
END_IF
bError     := _bFaultLatch;
_fPosPrev  := fPosAct;                                 // 段尾唯一快照写入
END_FUNCTION_BLOCK
