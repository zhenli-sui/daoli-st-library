(*
  FB_DL_RingSpinningDoffCycleSeq — 环锭纺集体落纱全顺控，含中途急停与断点续行
  分类：DL_Process | 复杂度：C4 | 轮次：R101 | 族：棉纺织·环锭纺纱与织造
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：纲领板落纱位 180.0 mm，步超时 8 s，锭子转速判停阈值 200 r/min
                → 定位到位 0.4 s → 刹车 1.2 s（12000→停约 1.0 s）→ 纲领板下移 2.1 s（180 mm / 90 mm/s）
                → 抓管 0.6 s → 生头 3.0 s → 复位 2.0 s，合计约 9.3 s，单步 8 s 均不触发超时
  步超时窗声明（R188）：tonStep 的复位由「相位变化沿」驱动——相位切换当拍 IN 落假使 ET 归零，
                         不依赖外部沿清零，也不在 CASE 段内调用（FB50-1①）
  输出语义声明（R191）：bSafetyOk=FALSE（急停）当拍撤销全部动作指令并迁 eAbort 保留断点；
                         bReset 上升沿清断点与故障；eAbort 下 bResume 上升沿从断点相续行
*)
TYPE E_DL_RingDoffPhase :
(
    eIdle         := 0,                      (* 空闲：全部动作指令撤销 / Idle *)
    ePositioning  := 10,                     (* 落纱定位：落纱机行至锭位 / Doff positioning *)
    eSpindleBrake := 20,                     (* 锭子刹车：等待锭速降至判停阈值 / Spindle braking *)
    eRingRailDown := 30,                     (* 纲领板下移：至落纱位 / Ring rail down *)
    eGripTube     := 40,                     (* 抓管：抓取满纱管 / Tube gripping *)
    eDonning      := 50,                     (* 生头：空管生头 / Donning *)
    eRestore      := 60,                     (* 复位：纲领板回原位 / Restore *)
    eDone         := 70,                     (* 完成：等待 bStart 撤销 / Done *)
    eAbort        := 80,                     (* 中断：保留断点相等待续行 / Aborted with resume point *)
    eFault        := 90                      (* 故障锁存相 / Fault latched *)
);
END_TYPE

TYPE E_DL_RingDoffCause :
(
    eNone       := 0,                        (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：超时/落纱位/判停阈值越域 / Illegal configuration *)
    eNonFinite  := 2,                        (* 入参或中间量非有限 / Non-finite value *)
    eTimeout    := 3,                        (* 步超时 / Step timeout *)
    eInterlock  := 4,                        (* 联锁不满足（定位/限位/抓管反馈缺失） / Interlock missing *)
    ePhaseBad   := 5                         (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_RingSpinningDoffCycleSeq
VAR_INPUT
    bEnable        : BOOL := TRUE;           (* 顺序控制使能 [-] / Sequence enable *)
    bStart         : BOOL := FALSE;          (* 启动命令（电平，撤销后由 eDone 回落）[-] / Start command *)
    bReset         : BOOL := FALSE;          (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
    bSafetyOk      : BOOL := TRUE;           (* 安全链正常（FALSE=急停/安全门开）[-] / Safety chain OK *)
    bResume        : BOOL := FALSE;          (* 断点续行请求，上升沿生效 [-] / Resume on rising edge *)
    bPosInPlace    : BOOL := FALSE;          (* 落纱机定位到位反馈 [-] / Doff position in place *)
    fSpindleRpm    : REAL := 0.0;            (* 锭子实测转速 [r/min] / Measured spindle speed *)
    fRpmStopThr    : REAL := 200.0;          (* 锭子判停阈值 [r/min] / Spindle stop threshold *)
    bRingRailLow   : BOOL := FALSE;          (* 纲领板落纱位限位 [-] / Ring rail low limit *)
    bTubeGripped   : BOOL := FALSE;          (* 抓管到位反馈 [-] / Tube gripped feedback *)
    bDonningDone   : BOOL := FALSE;          (* 生头完成反馈 [-] / Donning done feedback *)
    bRingRailHome  : BOOL := FALSE;          (* 纲领板原位限位 [-] / Ring rail home limit *)
    fRailPos       : REAL := 0.0;            (* 纲领板位置实测 [mm] / Ring rail position *)
    fRailTargetLow : REAL := 180.0;          (* 纲领板落纱位设定 [mm] / Ring rail low target *)
    tStepTimeout   : TIME := T#8S;           (* 单步超时，域 > 0 [s] / Per-step timeout *)
END_VAR
VAR_OUTPUT
    bBrakeCmd     : BOOL;                    (* 锭子刹车指令 [-] / Spindle brake command *)
    bRailDownCmd  : BOOL;                    (* 纲领板下移指令 [-] / Ring rail down command *)
    bRailUpCmd    : BOOL;                    (* 纲领板复位指令 [-] / Ring rail restore command *)
    bGripCmd      : BOOL;                    (* 抓管指令 [-] / Tube grip command *)
    bDonningCmd   : BOOL;                    (* 生头指令 [-] / Donning command *)
    bDone         : BOOL;                    (* 循环完成（电平，随 bStart 撤销回落）[-] / Cycle done *)
    bAborted      : BOOL;                    (* 已中断待续行 [-] / Aborted awaiting resume *)
    ePhase        : E_DL_RingDoffPhase;      (* 相位出口 [-] / Phase outlet *)
    eCause        : E_DL_RingDoffCause;      (* 成因出口 [-] / Cause outlet *)
    udiStep       : UDINT;                   (* 当前步号（供 HMI 显示）[-] / Current step number *)
    fRailPosOut   : REAL;                    (* 纲领板位置回读 [mm] / Ring rail position readback *)
    bError        : BOOL;                    (* 故障锁存标志 [-] / Fault latch flag *)
    bValid        : BOOL;                    (* 相位与回读有效 [-] / Valid *)
END_VAR
VAR
    _ePhase       : E_DL_RingDoffPhase := E_DL_RingDoffPhase.eIdle;   (* 内部相位 / Internal phase *)
    _ePhasePrev   : E_DL_RingDoffPhase := E_DL_RingDoffPhase.eIdle;   (* 上拍相位快照（步超时窗复位用） / Previous phase *)
    _eResumeFrom  : E_DL_RingDoffPhase := E_DL_RingDoffPhase.eIdle;   (* 断点相（续行起点） / Resume phase *)
    _eCause       : E_DL_RingDoffCause := E_DL_RingDoffCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault       : BOOL;                    (* 故障锁存位 / Latched fault *)
    _bCfgBad      : BOOL;                    (* 组态非法当拍量 / Illegal config this scan *)
    _bFin         : BOOL;                    (* 入参有限性当拍量 / Input finiteness *)
    _bStateChanged : BOOL;                   (* 相位本拍是否刚变化 / Phase changed this scan *)
    _bTmrRun      : BOOL;                    (* 步超时窗运行许可 / Step window run permit *)
    _bActiveStep  : BOOL;                    (* 当前处于活动步 [-] / In active step *)
    _bResumeLatch : BOOL;                    (* 断点有效标志 / Resume point valid *)
    rtReset       : R_TRIG;                  (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    rtStart       : R_TRIG;                  (* 启动沿实例，段 0 无条件刷新 / Start edge *)
    rtResume      : R_TRIG;                  (* 续行沿实例，段 0 无条件刷新 / Resume edge *)
    tonStep       : TON;                     (* 步超时定时器，段 0 无条件刷新 / Step timeout timer *)
END_VAR
VAR CONSTANT
    RDS_RPM_EPS   : REAL := 1.0E-3;          (* 转速判据容差 [r/min] / Speed epsilon *)
    RDS_RAIL_MAX  : REAL := 400.0;           (* 纲领板行程可表上限 [mm] / Travel ceiling *)
    RDS_POS_EPS   : REAL := 1.0E-3;          (* 位置判据容差 [mm] / Position epsilon *)
END_VAR

(* 段 0：当拍判据派生 + 定时器/边沿实例无条件刷新（R7 / FB50-1①） *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fSpindleRpm <> fSpindleRpm) OR ((fSpindleRpm - fSpindleRpm) <> (fSpindleRpm - fSpindleRpm)) THEN
    _bFin := FALSE;                                                              (* 锭速非有限 / Non-finite speed *)
END_IF
IF (fRpmStopThr <> fRpmStopThr) OR ((fRpmStopThr - fRpmStopThr) <> (fRpmStopThr - fRpmStopThr)) THEN
    _bFin := FALSE;                                                              (* 判停阈值非有限 / Non-finite threshold *)
END_IF
IF (fRailPos <> fRailPos) OR ((fRailPos - fRailPos) <> (fRailPos - fRailPos)) THEN
    _bFin := FALSE;                                                              (* 纲领板位置非有限 / Non-finite rail position *)
END_IF
IF (fRailTargetLow <> fRailTargetLow) OR ((fRailTargetLow - fRailTargetLow) <> (fRailTargetLow - fRailTargetLow)) THEN
    _bFin := FALSE;                                                              (* 落纱位设定非有限 / Non-finite low target *)
END_IF
_bCfgBad := (fRpmStopThr <= RDS_RPM_EPS)                                         (* 判停阈值须为正 / Positive threshold *)
            OR (fRailTargetLow <= RDS_POS_EPS)                                   (* 落纱位须为正 / Positive target *)
            OR (fRailTargetLow > RDS_RAIL_MAX)                                   (* 落纱位超行程 / Target beyond travel *)
            OR (tStepTimeout <= T#0MS);                                          (* 步超时须为正 / Positive timeout *)
_bActiveStep := (_ePhase = E_DL_RingDoffPhase.ePositioning) OR (_ePhase = E_DL_RingDoffPhase.eSpindleBrake)
                OR (_ePhase = E_DL_RingDoffPhase.eRingRailDown) OR (_ePhase = E_DL_RingDoffPhase.eGripTube)
                OR (_ePhase = E_DL_RingDoffPhase.eDonning) OR (_ePhase = E_DL_RingDoffPhase.eRestore);
_bStateChanged := (_ePhase <> _ePhasePrev);                                      (* 相位变化沿判据 / Phase change flag *)
_bTmrRun := _bActiveStep AND bSafetyOk AND bEnable AND (NOT _bFault) AND (NOT _bStateChanged);
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
rtStart(CLK := bStart);                                                          (* 启动沿每拍必调 / Start edge *)
rtResume(CLK := bResume);                                                        (* 续行沿每拍必调 / Resume edge *)
tonStep(IN := _bTmrRun, PT := tStepTimeout);                                     (* 步超时窗无条件刷新（相位沿自复位） / Step window *)

(* 段 1：单拍输出/指令预置（R256：分支内只置位，清零归属本段） *)
bBrakeCmd := FALSE;                                                              (* 刹车指令预清 / Preset brake *)
bRailDownCmd := FALSE;                                                           (* 下移指令预清 / Preset rail down *)
bRailUpCmd := FALSE;                                                             (* 复位指令预清 / Preset rail up *)
bGripCmd := FALSE;                                                               (* 抓管指令预清 / Preset grip *)
bDonningCmd := FALSE;                                                            (* 生头指令预清 / Preset donning *)
bAborted := FALSE;                                                               (* 中断指示预清 / Preset aborted *)
bValid := FALSE;                                                                 (* 有效性预清 / Preset validity *)

(* 段 2：复位沿处理（作用域：清断点 + 清故障 + 撤销全部指令 + 迁 eIdle） *)
IF rtReset.Q THEN
    _eResumeFrom := E_DL_RingDoffPhase.eIdle;                                    (* 清断点相 / Clear resume phase *)
    _bResumeLatch := FALSE;                                                      (* 清断点有效标志 / Clear resume flag *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_RingDoffCause.eNone;                                         (* 清成因 / Clear cause *)
    _ePhase := E_DL_RingDoffPhase.eIdle;                                         (* 迁空闲相 / Back to idle *)
END_IF

(* 段 3：安全链中断（急停）—— 撤销动作、保留断点、迁 eAbort（先于状态机，最高优先） *)
IF (NOT bSafetyOk) AND _bActiveStep THEN
    _eResumeFrom := _ePhase;                                                     (* 记录断点相 / Record resume phase *)
    _bResumeLatch := TRUE;                                                       (* 置断点有效 / Set resume valid *)
    _ePhase := E_DL_RingDoffPhase.eAbort;                                        (* 迁中断相 / To abort *)
END_IF

(* 段 4：组态/非有限故障锁存（锁存至复位沿） *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_RingDoffCause.eCfgIllegal;                               (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_RingDoffCause.eNonFinite;                                (* 归因：非有限 / Non-finite *)
    END_IF
    _ePhase := E_DL_RingDoffPhase.eFault;                                        (* 同步迁故障相 / To fault *)
END_IF

(* 段 5：步超时锁存（仅活动步且安全链正常） *)
IF tonStep.Q AND _bActiveStep AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    _eCause := E_DL_RingDoffCause.eTimeout;                                      (* 归因：步超时 / Cause: timeout *)
    _ePhase := E_DL_RingDoffPhase.eFault;                                        (* 同步迁故障相 / To fault *)
END_IF

(* 段 6：主顺控状态机（ELSE 兜底迁 eFault，红线 R6） *)
CASE _ePhase OF
    E_DL_RingDoffPhase.eIdle:                                                    (* 空闲：撤销全部动作，等启动 / Idle *)
        IF bEnable AND bStart AND bSafetyOk AND (NOT _bFault) THEN
            _bResumeLatch := FALSE;                                              (* 新循环清旧断点 / Clear stale resume *)
            _ePhase := E_DL_RingDoffPhase.ePositioning;                          (* 迁落纱定位相 / To positioning *)
        END_IF
    E_DL_RingDoffPhase.ePositioning:                                             (* 落纱定位：等落纱机到位 / Positioning *)
        IF bPosInPlace THEN
            _ePhase := E_DL_RingDoffPhase.eSpindleBrake;                         (* 到位即刹车 / To brake *)
        END_IF
    E_DL_RingDoffPhase.eSpindleBrake:                                            (* 锭子刹车：等锭速降至判停阈值 / Braking *)
        bBrakeCmd := TRUE;                                                       (* 输出刹车指令 / Brake command *)
        IF fSpindleRpm < fRpmStopThr THEN
            _ePhase := E_DL_RingDoffPhase.eRingRailDown;                         (* 停转即下移 / To rail down *)
        END_IF
    E_DL_RingDoffPhase.eRingRailDown:                                            (* 纲领板下移：等落纱位限位 / Rail down *)
        bRailDownCmd := TRUE;                                                    (* 输出下移指令 / Rail down command *)
        IF bRingRailLow THEN
            _ePhase := E_DL_RingDoffPhase.eGripTube;                             (* 到落纱位即抓管 / To grip *)
        END_IF
    E_DL_RingDoffPhase.eGripTube:                                                (* 抓管：等抓管到位 / Grip *)
        bGripCmd := TRUE;                                                        (* 输出抓管指令 / Grip command *)
        IF bTubeGripped THEN
            _ePhase := E_DL_RingDoffPhase.eDonning;                              (* 抓稳即生头 / To donning *)
        END_IF
    E_DL_RingDoffPhase.eDonning:                                                 (* 生头：等生头完成 / Donning *)
        bDonningCmd := TRUE;                                                     (* 输出生头指令 / Donning command *)
        IF bDonningDone THEN
            _ePhase := E_DL_RingDoffPhase.eRestore;                              (* 完成即复位 / To restore *)
        END_IF
    E_DL_RingDoffPhase.eRestore:                                                 (* 复位：纲领板回原位 / Restore *)
        bRailUpCmd := TRUE;                                                      (* 输出复位指令 / Rail up command *)
        IF bRingRailHome THEN
            _ePhase := E_DL_RingDoffPhase.eDone;                                 (* 到原位即完成 / To done *)
        END_IF
    E_DL_RingDoffPhase.eDone:                                                    (* 完成：等 bStart 撤销回空闲 *)
        IF NOT bStart THEN
            _ePhase := E_DL_RingDoffPhase.eIdle;                                 (* 撤销启动即回空闲 / Back to idle *)
        END_IF
    E_DL_RingDoffPhase.eAbort:                                                   (* 中断：保留断点，等续行或复位 *)
        IF (NOT bEnable) THEN
            _ePhase := E_DL_RingDoffPhase.eIdle;                                 (* 撤使能放弃断点回空闲 / Give up resume *)
        ELSIF bSafetyOk AND _bResumeLatch AND rtResume.Q THEN
            _ePhase := _eResumeFrom;                                             (* 续行：回到断点相（解除路径可达） / Resume *)
        END_IF
    E_DL_RingDoffPhase.eFault:                                                   (* 故障相：锁存回放 / Fault *)
        ;                                                                        (* 仅复位沿清除（R152） / Cleared by reset only *)
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _ePhase := E_DL_RingDoffPhase.eFault;                                    (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_RingDoffCause.ePhaseBad;                                 (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 7：位置判据（判据与出口同源于原始值 R24，禁先夹量程再判） *)
IF (_ePhase = E_DL_RingDoffPhase.eRingRailDown) AND (fRailPos > (fRailTargetLow + RDS_RAIL_MAX)) THEN
    _bFault := TRUE;                                                             (* 位置越过可表行程 / Position beyond travel *)
    _eCause := E_DL_RingDoffCause.eInterlock;                                    (* 归因：行程联锁 / Cause: travel interlock *)
END_IF

(* 段 8：统一出口闸（唯一裁决点；急停/故障/未使能时全部指令撤销，R19/R22） *)
IF _bFault OR (NOT bSafetyOk) OR (NOT bEnable) THEN
    bBrakeCmd := FALSE;                                                          (* 安全侧：撤销刹车 / Safe revoke *)
    bRailDownCmd := FALSE;                                                       (* 安全侧：撤销下移 / Safe revoke *)
    bRailUpCmd := FALSE;                                                         (* 安全侧：撤销复位 / Safe revoke *)
    bGripCmd := FALSE;                                                           (* 安全侧：撤销抓管 / Safe revoke *)
    bDonningCmd := FALSE;                                                        (* 安全侧：撤销生头 / Safe revoke *)
    fRailPosOut := 0.0;                                                          (* 安全侧：位置回读写字面量 / Safe literal *)
    bDone := FALSE;                                                              (* 完成位撤销 / Done cleared *)
    bValid := FALSE;                                                             (* 无效 / Invalid *)
ELSE
    fRailPosOut := fRailPos;                                                     (* 位置回读 [mm] / Position readback *)
    bDone := (_ePhase = E_DL_RingDoffPhase.eDone);                               (* 完成位由相位派生（无同拍抹除） / Done from phase *)
    bAborted := (_ePhase = E_DL_RingDoffPhase.eAbort);                           (* 中断位由相位派生 / Aborted from phase *)
    bValid := TRUE;                                                              (* 有效 / Valid *)
END_IF

(* 段 9：步号映射（相位枚举到数值步号，单一映射点） *)
CASE _ePhase OF
    E_DL_RingDoffPhase.ePositioning:  udiStep := 1;                              (* 步 1 落纱定位 / Step 1 *)
    E_DL_RingDoffPhase.eSpindleBrake: udiStep := 2;                              (* 步 2 锭子刹车 / Step 2 *)
    E_DL_RingDoffPhase.eRingRailDown: udiStep := 3;                              (* 步 3 纲领板下移 / Step 3 *)
    E_DL_RingDoffPhase.eGripTube:     udiStep := 4;                              (* 步 4 抓管 / Step 4 *)
    E_DL_RingDoffPhase.eDonning:      udiStep := 5;                              (* 步 5 生头 / Step 5 *)
    E_DL_RingDoffPhase.eRestore:      udiStep := 6;                              (* 步 6 复位 / Step 6 *)
    E_DL_RingDoffPhase.eDone:         udiStep := 7;                              (* 步 7 完成 / Step 7 *)
ELSE
    udiStep := 0;                                                                (* 其余相位步号 0 / Other phases step 0 *)
END_CASE

(* 段 10：相位快照推进（供下拍步超时窗复位判据） *)
_ePhasePrev := _ePhase;

(* 段 11：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_ePhase <> E_DL_RingDoffPhase.eFault) THEN
    _ePhase := E_DL_RingDoffPhase.eFault;                                        (* 补迁故障相 / Force fault *)
END_IF

(* 段 12：出口映射（R191） *)
ePhase := _ePhase;                                                               (* 相位出口 / Phase outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
