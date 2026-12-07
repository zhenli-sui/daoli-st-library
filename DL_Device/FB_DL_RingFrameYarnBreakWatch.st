(*
  FB_DL_RingFrameYarnBreakWatch — 单锭断纱检测与锭子停转监视单状态机，含确认延时与锁存
  分类：DL_Device | 复杂度：C2 | 轮次：R101 | 族：棉纺织·环锭纺纱与织造
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：锭速 11500 r/min，停转阈值 3000 r/min，确认延时 300 ms
                → 锭速 2500 r/min 低于阈值持续 300 ms → 置 bSpindleStopped
                → 纱线信号消失持续 300 ms → 置 bYarnBroken 并撤销运行许可
  输出语义声明（R191）：bEnable=FALSE 时撤销 bSpindlePermit 并清全部锁存量（冻结安全侧）
*)
TYPE E_DL_YarnBreakWatchState :
(
    eIdle    := 0,                           (* 未使能：许可撤销、锁存清零 / Disabled *)
    eMonitor := 10,                          (* 在线监视：等待断纱或停转确认 / Monitoring *)
    eAlarm   := 40,                          (* 报警锁存：等待复位或撤使能 / Alarm latched *)
    eFault   := 90                           (* 故障锁存相 / Fault latched *)
);
END_TYPE

TYPE E_DL_YarnBreakCause :
(
    eNone       := 0,                        (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：阈值或延时越域 / Illegal configuration *)
    eNonFinite  := 2,                        (* 入参非有限 / Non-finite input *)
    eYarnBreak  := 10,                       (* 断纱事件 / Yarn break event *)
    eSpindleStop := 11,                      (* 锭子停转事件 / Spindle stop event *)
    ePhaseBad   := 12                        (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_RingFrameYarnBreakWatch
VAR_INPUT
    bEnable       : BOOL := TRUE;            (* 监视使能 [-] / Watch enable *)
    bReset        : BOOL := FALSE;           (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
    bSpindleCmd   : BOOL := FALSE;           (* 锭子运行指令 [-] / Spindle run command *)
    bYarnPresent  : BOOL := TRUE;            (* 纱线存在信号（TRUE=有纱）[-] / Yarn present signal *)
    fSpindleRpm   : REAL := 0.0;             (* 锭子实测转速 [r/min] / Measured spindle speed *)
    fRpmStopThr   : REAL := 3000.0;          (* 停转判定阈值 [r/min] / Stop detection threshold *)
    tConfirm      : TIME := T#300MS;         (* 事件确认延时，域 > 0 [ms] / Event confirmation delay *)
END_VAR
VAR_OUTPUT
    bYarnBroken    : BOOL;                   (* 断纱锁存（复位沿或撤使能清除）[-] / Yarn break latch *)
    bSpindleStopped : BOOL;                  (* 锭子停转锁存（复位沿或撤使能清除）[-] / Spindle stop latch *)
    bSpindlePermit : BOOL;                   (* 锭子运行许可（FALSE=停锭）[-] / Spindle run permit *)
    fRpmOut        : REAL;                   (* 锭速回读 [r/min] / Spindle speed readback *)
    eState         : E_DL_YarnBreakWatchState;   (* 状态出口 [-] / State outlet *)
    eCause         : E_DL_YarnBreakCause;    (* 成因出口 [-] / Cause outlet *)
    bError         : BOOL;                   (* 故障锁存标志 [-] / Fault latch flag *)
    bValid         : BOOL;                   (* 监视结果有效 [-] / Result valid *)
END_VAR
VAR
    _eState    : E_DL_YarnBreakWatchState := E_DL_YarnBreakWatchState.eIdle;  (* 内部相位 / Internal phase *)
    _eCause    : E_DL_YarnBreakCause := E_DL_YarnBreakCause.eNone;            (* 成因锁存量 / Latched cause *)
    _bFault    : BOOL;                       (* 故障锁存位 / Latched fault *)
    _bCfgBad   : BOOL;                       (* 组态非法当拍量 / Illegal config this scan *)
    _bFin      : BOOL;                       (* 入参有限性当拍量 / Input finiteness *)
    _bBreakRaw : BOOL;                       (* 断纱即时条件（未延时） / Raw break condition *)
    _bStopRaw  : BOOL;                       (* 停转即时条件（未延时） / Raw stop condition *)
    _bYarnLatch : BOOL;                      (* 断纱锁存量 / Yarn break latch internal *)
    _bStopLatch : BOOL;                      (* 停转锁存量 / Spindle stop latch internal *)
    rtReset    : R_TRIG;                     (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    tonBreak   : TON;                        (* 断纱确认定时器，段 0 无条件刷新 / Break confirm timer *)
    tonStop    : TON;                        (* 停转确认定时器，段 0 无条件刷新 / Stop confirm timer *)
END_VAR
VAR CONSTANT
    YBW_RPM_EPS   : REAL := 1.0E-3;          (* 锭速判据容差 [r/min] / Speed epsilon *)
    YBW_RPM_MAX   : REAL := 60000.0;         (* 锭速可表上限 [r/min] / Speed ceiling *)
END_VAR

(* 段 0：当拍判据派生 + 定时器/边沿实例无条件刷新（R7，禁置于 CASE 内 FB50-1） *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fSpindleRpm <> fSpindleRpm) OR ((fSpindleRpm - fSpindleRpm) <> (fSpindleRpm - fSpindleRpm)) THEN
    _bFin := FALSE;                                                              (* 锭速非有限 / Non-finite speed *)
END_IF
IF (fRpmStopThr <> fRpmStopThr) OR ((fRpmStopThr - fRpmStopThr) <> (fRpmStopThr - fRpmStopThr)) THEN
    _bFin := FALSE;                                                              (* 阈值非有限 / Non-finite threshold *)
END_IF
_bCfgBad := (fRpmStopThr <= YBW_RPM_EPS)                                         (* 阈值须为正 / Threshold positive *)
            OR (fRpmStopThr > YBW_RPM_MAX)                                       (* 阈值超可表上限 / Threshold ceiling *)
            OR (tConfirm <= T#0MS);                                              (* 确认延时须为正 / Positive delay *)
_bBreakRaw := bEnable AND bSpindleCmd AND (NOT bYarnPresent);                    (* 断纱即时条件 / Raw break *)
_bStopRaw := bEnable AND bSpindleCmd AND (fSpindleRpm < fRpmStopThr);            (* 停转即时条件 / Raw stop *)
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
tonBreak(IN := _bBreakRaw, PT := tConfirm);                                      (* 断纱确认窗无条件刷新 / Break window *)
tonStop(IN := _bStopRaw, PT := tConfirm);                                        (* 停转确认窗无条件刷新 / Stop window *)

(* 段 1：单拍量预清零（R107） *)
bValid := FALSE;                                                                 (* 有效性每拍预清 / Preset validity *)

(* 段 2：复位沿处理（作用域：清双锁存 + 清成因 + 迁 eIdle，R311 逐项声明） *)
IF rtReset.Q THEN
    _bYarnLatch := FALSE;                                                        (* 清断纱锁存 / Clear yarn latch *)
    _bStopLatch := FALSE;                                                        (* 清停转锁存 / Clear stop latch *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_YarnBreakCause.eNone;                                        (* 清成因 / Clear cause *)
    _eState := E_DL_YarnBreakWatchState.eIdle;                                   (* 迁未使能相 / Back to idle *)
END_IF

(* 段 3：组态/非有限故障锁存（锁存至复位沿） *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_YarnBreakCause.eCfgIllegal;                              (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_YarnBreakCause.eNonFinite;                               (* 归因：非有限 / Non-finite *)
    END_IF
    _eState := E_DL_YarnBreakWatchState.eFault;                                  (* 同步迁故障相 / To fault *)
END_IF

(* 段 4：主状态机（ELSE 兜底，红线 R6） *)
CASE _eState OF
    E_DL_YarnBreakWatchState.eIdle:                                              (* 未使能：锁存量清零（R20 停车/撤使能清零） *)
        _bYarnLatch := FALSE;                                                    (* 清断纱锁存 / Clear yarn latch *)
        _bStopLatch := FALSE;                                                    (* 清停转锁存 / Clear stop latch *)
        IF bEnable AND NOT _bFault THEN
            _eState := E_DL_YarnBreakWatchState.eMonitor;                        (* 进入监视（带闸位复检） / Enter monitor *)
        END_IF
    E_DL_YarnBreakWatchState.eMonitor:                                           (* 在线监视：两路事件窗并行确认 *)
        IF NOT bEnable THEN
            _eState := E_DL_YarnBreakWatchState.eIdle;                           (* 撤使能回空闲（锁存在 eIdle 清） / Back to idle *)
        ELSIF tonBreak.Q THEN
            _bYarnLatch := TRUE;                                                 (* 断纱确认成立 / Break confirmed *)
            _eCause := E_DL_YarnBreakCause.eYarnBreak;                           (* 归因：断纱 / Cause: yarn break *)
            _eState := E_DL_YarnBreakWatchState.eAlarm;                          (* 迁报警锁存相 / To alarm *)
        ELSIF tonStop.Q THEN
            _bStopLatch := TRUE;                                                 (* 停转确认成立 / Stop confirmed *)
            _eCause := E_DL_YarnBreakCause.eSpindleStop;                         (* 归因：停转 / Cause: spindle stop *)
            _eState := E_DL_YarnBreakWatchState.eAlarm;                          (* 迁报警锁存相 / To alarm *)
        END_IF
    E_DL_YarnBreakWatchState.eAlarm:                                             (* 报警锁存：撤使能或复位沿才出（解除路径可达） *)
        IF NOT bEnable THEN
            _eState := E_DL_YarnBreakWatchState.eIdle;                           (* 撤使能解除（R152 可达路径） / Released by disable *)
        END_IF
    E_DL_YarnBreakWatchState.eFault:                                             (* 故障相：锁存回放 / Fault *)
        ;                                                                        (* 仅复位沿清除 / Cleared by reset only *)
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _eState := E_DL_YarnBreakWatchState.eFault;                              (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_YarnBreakCause.ePhaseBad;                                (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 5：出口三集合非有限复检（入口已检，锭速直通出口需再检） *)
IF (_bFin = FALSE) AND (_eState = E_DL_YarnBreakWatchState.eMonitor) THEN
    bValid := FALSE;                                                             (* 非有限拍不出有效回读 / Invalid readback *)
END_IF

(* 段 6：统一出口闸（唯一裁决点，R19/R22；故障或未使能时许可撤销并清出口） *)
IF _bFault OR (NOT bEnable) THEN
    bSpindlePermit := FALSE;                                                     (* 安全侧：撤销运行许可 / Revoke permit *)
    fRpmOut := 0.0;                                                              (* 安全侧：转速回读写字面量 / Safe literal *)
    bValid := FALSE;                                                             (* 结果无效 / Invalid *)
ELSE
    bSpindlePermit := NOT (_bYarnLatch OR _bStopLatch);                          (* 双锁存任一成立即停锭 / Permit from latches *)
    fRpmOut := fSpindleRpm;                                                      (* 转速回读 [r/min] / Speed readback *)
    bValid := _bFin;                                                             (* 有限拍方为有效 / Valid only when finite *)
END_IF
bYarnBroken := _bYarnLatch;                                                      (* 断纱锁存出口 [-] / Yarn latch outlet *)
bSpindleStopped := _bStopLatch;                                                  (* 停转锁存出口 [-] / Stop latch outlet *)

(* 段 7：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eState <> E_DL_YarnBreakWatchState.eFault) THEN
    _eState := E_DL_YarnBreakWatchState.eFault;                                  (* 补迁故障相 / Force fault *)
END_IF

(* 段 8：出口映射（R191） *)
eState := _eState;                                                               (* 状态出口 / State outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
