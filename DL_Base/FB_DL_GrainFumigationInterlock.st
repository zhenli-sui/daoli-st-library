(*
  Component : FB_DL_GrainFumigationInterlock
  Category  : DL_Base ｜ Type : FB ｜ Version = 1.0.0 ｜ Complexity : C2
  Function  : 熏蒸作业互锁：挂牌期间禁通风、禁进出仓、禁风机启动，含解除条件与双重确认。
              挂牌需两路确认（bConfirm1 AND bConfirm2）同时为真才可进入锁定；
              解除需两路确认同时为真且 bEnable=FALSE；锁定期间三类许可一律 FALSE。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : bEnable=TRUE、两路确认同时到 → eGrainFumLocked，bVentPermit/bDoorPermit/bFanPermit 全 FALSE；
              解除时两路确认 + bEnable=FALSE → 进 eGrainFumRelease 一拍后回 eGrainFumIdle，三许可恢复 TRUE
  边界安全  : 无除法、无定时器跨相；挂牌/解除各自独立状态（禁止共用单拍位）；
              解除条件恒可满足（两路确认 + 撤使能），不构成「置位即永久」；
              锁定门控挂状态量（R99），不挂单拍标志；故障侧三许可 FALSE（常量安全侧）。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_GrainFumPhase :
(
    eGrainFumIdle    := 0,    // 空闲：未挂牌 / Idle, no tag
    eGrainFumArming  := 10,   // 待挂牌：等双重确认 / Arming, waiting for two-person confirmation
    eGrainFumLocked  := 20,   // 已锁定：三许可全禁 / Locked, all permits denied
    eGrainFumRelease := 30,   // 解除中：一拍过渡 / Releasing, one-scan transition
    eGrainFumFault   := 90    // 故障安全相：保持锁定 / Fault safe phase, stays locked
);
END_TYPE
TYPE E_DL_GrainFumCause :
(
    eGrainFumNone      := 0,    // 信息级：无事件 / Info: no event
    eGrainFumFree      := 1,    // 信息级：未挂牌，作业许可 / Info: no tag, work permitted
    eGrainFumTagged    := 2,    // 信息级：已挂牌锁定 / Info: tagged and locked
    eGrainFumSingleKey := 3,    // 信息级：单确认未满足双重确认 / Info: only one confirmation present
    eGrainFumBadCfg    := 10,   // 故障级：输入非法（确认信号抖动） / Fault: illegal input
    eGrainFumIllegal   := 11    // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_GrainFumigationInterlock
VAR_INPUT
    bEnable     : BOOL := FALSE;   // 使能（FALSE 才允许解除挂牌）[-] / Enable, FALSE allows release
    bReset      : BOOL := FALSE;   // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    bTagReq     : BOOL := FALSE;   // 挂牌申请 [-] / Tag request
    bConfirm1   : BOOL := FALSE;   // 确认一（操作员）[-] / Confirmation one
    bConfirm2   : BOOL := FALSE;   // 确认二（监护人）[-] / Confirmation two
    bDoorReq    : BOOL := FALSE;   // 进出仓申请 [-] / Door access request
    bFanReq     : BOOL := FALSE;   // 风机启动申请 [-] / Fan start request
    bVentReq    : BOOL := FALSE;   // 通风申请 [-] / Ventilation request
END_VAR
VAR_OUTPUT
    bVentPermit : BOOL;                       // 通风许可 [-] / Ventilation permit
    bDoorPermit : BOOL;                       // 进出仓许可 [-] / Door access permit
    bFanPermit  : BOOL;                       // 风机许可 [-] / Fan permit
    bTagLatched : BOOL;                       // 挂牌锁存状态 [-] / Tag latched
    eState      : E_DL_GrainFumPhase;         // 相位出口 [-] / Phase outlet
    eCause      : E_DL_GrainFumCause;         // 成因码出口 [-] / Cause outlet
    bError      : BOOL;                       // 故障锁存标志 [-] / Fault latch flag
    bValid      : BOOL;                       // 互锁有效回执 [-] / Interlock validity receipt
END_VAR
VAR
    _eState      : E_DL_GrainFumPhase := E_DL_GrainFumPhase.eGrainFumIdle;   // 内部相位 [-]
    _eCause      : E_DL_GrainFumCause := E_DL_GrainFumCause.eGrainFumNone;   // 内部成因 [-]
    _eCauseLatch : E_DL_GrainFumCause := E_DL_GrainFumCause.eGrainFumNone;   // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;    // 故障锁存位 [-] / Fault latch
    _bTag        : BOOL := FALSE;    // 挂牌状态量（锁定门控挂此状态，R99）[-] / Tag state
    _bDualOk     : BOOL;             // 双重确认满足 [-] / Dual confirmation
    _bBothSingle : BOOL;             // 双方各自撤销确认（解除条件）[-] / Both released
END_VAR
VAR
    rtRst : R_TRIG;                  // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · R_TRIG 无条件刷新 === *)
rtRst(CLK := bReset);

(* === 段 1 · 双重确认判据（自锁前一次算，供两处使用）=== *)
_bDualOk := bConfirm1 AND bConfirm2;
_bBothSingle := (NOT bConfirm1) AND (NOT bConfirm2);

(* === 段 2 · 复位沿（清锁存 + 清挂牌 + 迁空闲）=== *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _bTag := FALSE;
    _eCauseLatch := E_DL_GrainFumCause.eGrainFumNone;
    _eState := E_DL_GrainFumPhase.eGrainFumIdle;
END_IF

(* === 段 3 · 状态机（挂牌/解除分离，禁同拍置位又撤销）=== *)
CASE _eState OF
E_DL_GrainFumPhase.eGrainFumIdle:
    _eCause := E_DL_GrainFumCause.eGrainFumFree;
    IF bTagReq AND _bDualOk THEN
        _eState := E_DL_GrainFumPhase.eGrainFumArming;    // 拍 N 进入待挂牌
    ELSIF bTagReq AND (bConfirm1 OR bConfirm2) THEN
        _eCause := E_DL_GrainFumCause.eGrainFumSingleKey; // 仅单确认，不进入锁定
    END_IF

E_DL_GrainFumPhase.eGrainFumArming:
    (* 拍 N+1 转出：双重确认仍在 → 锁定；确认撤销 → 回空闲 *)
    IF _bDualOk THEN
        _bTag := TRUE;
        _eState := E_DL_GrainFumPhase.eGrainFumLocked;
    ELSIF _bBothSingle THEN
        _eState := E_DL_GrainFumPhase.eGrainFumIdle;
    END_IF

E_DL_GrainFumPhase.eGrainFumLocked:
    _eCause := E_DL_GrainFumCause.eGrainFumTagged;
    (* 解除条件：双重确认 + 撤使能（恒可满足，避免永久锁死）*)
    IF _bDualOk AND (NOT bEnable) AND (NOT bTagReq) THEN
        _eState := E_DL_GrainFumPhase.eGrainFumRelease;
    END_IF

E_DL_GrainFumPhase.eGrainFumRelease:
    _bTag := FALSE;                                       // 拍 N 解除 / 拍 N+1 回空闲
    _eState := E_DL_GrainFumPhase.eGrainFumIdle;

E_DL_GrainFumPhase.eGrainFumFault:
    _bTag := TRUE;                                        // 故障保持锁定（安全侧）
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_GrainFumPhase.eGrainFumIdle;
        _bTag := FALSE;
    END_IF
ELSE
    _eState := E_DL_GrainFumPhase.eGrainFumFault;         // 非法枚举兜底
    _eCause := E_DL_GrainFumCause.eGrainFumIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
    _bTag := TRUE;
END_CASE

(* === 段 4 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_GrainFumPhase.eGrainFumFault) THEN
    _eState := E_DL_GrainFumPhase.eGrainFumFault;
END_IF

(* === 段 5 · 唯一最终出口段（锁定/故障侧三许可常量 FALSE）=== *)
IF _bTag OR _bFaultLatch THEN
    bVentPermit := FALSE;
    bDoorPermit := FALSE;
    bFanPermit := FALSE;
ELSE
    bVentPermit := bVentReq AND (NOT _bTag);
    bDoorPermit := bDoorReq AND (NOT _bTag);
    bFanPermit := bFanReq AND (NOT _bTag);
END_IF
bTagLatched := _bTag;
eState := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError := _bFaultLatch;
bValid := (_eState = E_DL_GrainFumPhase.eGrainFumIdle) OR (_eState = E_DL_GrainFumPhase.eGrainFumLocked);
END_FUNCTION_BLOCK
