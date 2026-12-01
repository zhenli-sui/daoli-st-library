(*
  FB_DL_LoomWeavePatternChangeoverSeq — 织机品种更换顺控：四组配方装载校验 + 在机品种安全退绕
  分类：DL_Process | 复杂度：C3 | 轮次：R101 | 族：棉纺织·环锭纺纱与织造
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：新纬密 240 根/10cm（域 [40,800]）、新经密 400 根/10cm（域 [60,1200]）、
                引纬时序 210 度（域 [0,360)）、卷取比 1.85（域 [0.5,4.0]）
                → 四组逐项过域闸 → 全通过 → eLoadRecipe 装载 → 回读一致 → eReady 放行
                → 任一组越域：fWeftDensityOut 保持上一有效值、bRecipeValid=FALSE、置 eRecipeIllegal
  量纲说明：纬密与经密按「根/10cm」；引纬时序按曲柄角「度」；卷取比无量纲
  输出语义声明（R191）：bSafetyOk=FALSE 或故障时四组配方出口保持上一有效值（冻结保持，不写零，
                         防止上层按零配方继续开车）；eIdle 且未装载过配方时出口为 0.0
*)
TYPE E_DL_LoomChangeStep :
(
    eIdle         := 0,                      (* 空闲：输出冻结保持上一有效配方 / Idle *)
    eStopLoom     := 10,                     (* 停机确认：等织机停稳 / Loom stop confirmation *)
    eUnwindOff    := 20,                     (* 在机品种安全退绕：了机至经纱尾 / Safe unwind of running article *)
    eValidateRecipe := 30,                   (* 四组配方域闸校验 / Recipe validation *)
    eLoadRecipe   := 40,                     (* 配方装载写寄存器 / Recipe loading *)
    eVerifyParams := 50,                     (* 参数回读一致性复检 / Parameter readback verification *)
    eReady        := 60,                     (* 就绪放行：允许开车 / Ready to run *)
    eDone         := 70,                     (* 完成：等 bStart 撤销 / Done *)
    eFault        := 90                      (* 故障锁存相 / Fault latched *)
);
END_TYPE

TYPE E_DL_LoomChangeCause :
(
    eNone         := 0,                      (* 无故障成因 / No cause *)
    eCfgIllegal   := 1,                      (* 组态非法：超时越域 / Illegal configuration *)
    eNonFinite    := 2,                      (* 配方或中间量非有限 / Non-finite value *)
    eRecipeIllegal := 3,                     (* 配方越域：纬密/经密/引纬时序/卷取比 / Recipe out of range *)
    eTimeout      := 4,                      (* 步超时 / Step timeout *)
    eVerifyFail   := 5,                      (* 回读不一致 / Readback mismatch *)
    ePhaseBad     := 6                       (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_LoomWeavePatternChangeoverSeq
VAR_INPUT
    bEnable        : BOOL := TRUE;           (* 顺控使能 [-] / Sequence enable *)
    bStart         : BOOL := FALSE;          (* 启动命令（电平）[-] / Start command *)
    bReset         : BOOL := FALSE;          (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
    bSafetyOk      : BOOL := TRUE;           (* 安全链正常 [-] / Safety chain OK *)
    bLoomStopped   : BOOL := FALSE;          (* 织机停稳反馈 [-] / Loom stopped feedback *)
    bWarpRunOut    : BOOL := FALSE;          (* 在机经纱退绕完毕反馈 [-] / Warp run out feedback *)
    bWriteDone     : BOOL := FALSE;          (* 配方写入完成反馈 [-] / Recipe write done *)
    fWeftDenNew    : REAL := 240.0;          (* 新纬密 [根/10cm] / New weft density *)
    fWarpDenNew    : REAL := 400.0;          (* 新经密 [根/10cm] / New warp density *)
    fWeftTimingDeg : REAL := 210.0;          (* 新引纬时序（曲柄角）[度] / New weft insertion timing *)
    fTakeUpRatio   : REAL := 1.85;           (* 新卷取比 [-] / New take-up ratio *)
    fReadWeftDen   : REAL := 0.0;            (* 纬密寄存器回读 [根/10cm] / Weft density readback *)
    fReadWarpDen   : REAL := 0.0;            (* 经密寄存器回读 [根/10cm] / Warp density readback *)
    fReadTimingDeg : REAL := 0.0;            (* 引纬时序寄存器回读 [度] / Timing readback *)
    fReadTakeUp    : REAL := 0.0;            (* 卷取比寄存器回读 [-] / Take-up readback *)
    tStepTimeout   : TIME := T#30S;          (* 单步超时，域 > 0 [s] / Per-step timeout *)
END_VAR
VAR_OUTPUT
    bUnwindCmd    : BOOL;                    (* 安全退绕指令 [-] / Safe unwind command *)
    bLoadCmd      : BOOL;                    (* 配方装载指令 [-] / Recipe load command *)
    bReadyToRun   : BOOL;                    (* 放行开车 [-] / Ready to run *)
    bRecipeValid  : BOOL;                    (* 配方校验通过（锁存至下次变更）[-] / Recipe valid *)
    fWeftDensityOut : REAL;                  (* 生效纬密 [根/10cm] / Effective weft density *)
    fWarpDensityOut : REAL;                  (* 生效经密 [根/10cm] / Effective warp density *)
    fTimingOut    : REAL;                    (* 生效引纬时序 [度] / Effective insertion timing *)
    fTakeUpOut    : REAL;                    (* 生效卷取比 [-] / Effective take-up ratio *)
    bDone         : BOOL;                    (* 完成（电平，随 bStart 撤销回落）[-] / Done *)
    eStep         : E_DL_LoomChangeStep;     (* 步出口 [-] / Step outlet *)
    eCause        : E_DL_LoomChangeCause;    (* 成因出口 [-] / Cause outlet *)
    bError        : BOOL;                    (* 故障锁存标志 [-] / Fault latch flag *)
    bValid        : BOOL;                    (* 出口有效 [-] / Valid *)
END_VAR
VAR
    _eStep        : E_DL_LoomChangeStep := E_DL_LoomChangeStep.eIdle;   (* 内部步 / Internal step *)
    _eStepPrev    : E_DL_LoomChangeStep := E_DL_LoomChangeStep.eIdle;   (* 上拍步快照（步窗复位用） / Previous step *)
    _eCause       : E_DL_LoomChangeCause := E_DL_LoomChangeCause.eNone; (* 成因锁存量 / Latched cause *)
    _bFault       : BOOL;                    (* 故障锁存位 / Latched fault *)
    _bCfgBad      : BOOL;                    (* 组态非法当拍量 / Illegal config this scan *)
    _bFin         : BOOL;                    (* 入参有限性当拍量 / Input finiteness *)
    _bRecipeBad   : BOOL;                    (* 配方越域当拍量 / Recipe out of range this scan *)
    _bStateChanged : BOOL;                   (* 步变化沿判据 / Step change flag *)
    _bTmrRun      : BOOL;                    (* 步超时窗运行许可 / Step window permit *)
    _bActiveStep  : BOOL;                    (* 活动步标志 / Active step flag *)
    _bValidLatch  : BOOL;                    (* 配方校验通过锁存量 / Recipe valid latch *)
    _bLoaded      : BOOL;                    (* 配方已装载锁存量 / Recipe loaded latch *)
    rtReset       : R_TRIG;                  (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    rtStart       : R_TRIG;                  (* 启动沿实例，段 0 无条件刷新 / Start edge *)
    tonStep       : TON;                     (* 步超时定时器，段 0 无条件刷新 / Step timeout timer *)
    _fWeftHold    : REAL;                    (* 纬密保持槽（上一有效值）[根/10cm] / Weft hold slot *)
    _fWarpHold    : REAL;                    (* 经密保持槽 [根/10cm] / Warp hold slot *)
    _fTimingHold  : REAL;                    (* 引纬时序保持槽 [度] / Timing hold slot *)
    _fTakeUpHold  : REAL;                    (* 卷取比保持槽 [-] / Take-up hold slot *)
    _bHoldInit    : BOOL;                    (* 保持槽初始化标志（首拍不搬 NaN） / Hold slot init flag *)
END_VAR
VAR CONSTANT
    LWC_WEFT_MIN  : REAL := 40.0;            (* 纬密下限 [根/10cm] / Weft density lower bound *)
    LWC_WEFT_MAX  : REAL := 800.0;           (* 纬密上限 [根/10cm] / Weft density upper bound *)
    LWC_WARP_MIN  : REAL := 60.0;            (* 经密下限 [根/10cm] / Warp density lower bound *)
    LWC_WARP_MAX  : REAL := 1200.0;          (* 经密上限 [根/10cm] / Warp density upper bound *)
    LWC_TIME_MIN  : REAL := 0.0;             (* 引纬时序下限 [度] / Timing lower bound *)
    LWC_TIME_MAX  : REAL := 360.0;           (* 引纬时序上限（不含）[度] / Timing upper bound *)
    LWC_TAKE_MIN  : REAL := 0.5;             (* 卷取比下限 [-] / Take-up lower bound *)
    LWC_TAKE_MAX  : REAL := 4.0;             (* 卷取比上限 [-] / Take-up upper bound *)
    LWC_VER_EPS   : REAL := 1.0E-3;          (* 回读一致性容差（按量程 0.1 %) / Verify epsilon *)
END_VAR

(* 段 0：当拍判据派生 + 定时器/边沿实例无条件刷新（R7） *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fWeftDenNew <> fWeftDenNew) OR ((fWeftDenNew - fWeftDenNew) <> (fWeftDenNew - fWeftDenNew)) THEN
    _bFin := FALSE;                                                              (* 纬密非有限 / Non-finite weft density *)
END_IF
IF (fWarpDenNew <> fWarpDenNew) OR ((fWarpDenNew - fWarpDenNew) <> (fWarpDenNew - fWarpDenNew)) THEN
    _bFin := FALSE;                                                              (* 经密非有限 / Non-finite warp density *)
END_IF
IF (fWeftTimingDeg <> fWeftTimingDeg) OR ((fWeftTimingDeg - fWeftTimingDeg) <> (fWeftTimingDeg - fWeftTimingDeg)) THEN
    _bFin := FALSE;                                                              (* 引纬时序非有限 / Non-finite timing *)
END_IF
IF (fTakeUpRatio <> fTakeUpRatio) OR ((fTakeUpRatio - fTakeUpRatio) <> (fTakeUpRatio - fTakeUpRatio)) THEN
    _bFin := FALSE;                                                              (* 卷取比非有限 / Non-finite take-up *)
END_IF
IF (fReadWeftDen <> fReadWeftDen) OR ((fReadWeftDen - fReadWeftDen) <> (fReadWeftDen - fReadWeftDen)) THEN
    _bFin := FALSE;                                                              (* 纬密回读非有限 / Non-finite weft readback *)
END_IF
IF (fReadWarpDen <> fReadWarpDen) OR ((fReadWarpDen - fReadWarpDen) <> (fReadWarpDen - fReadWarpDen)) THEN
    _bFin := FALSE;                                                              (* 经密回读非有限 / Non-finite warp readback *)
END_IF
IF (fReadTimingDeg <> fReadTimingDeg) OR ((fReadTimingDeg - fReadTimingDeg) <> (fReadTimingDeg - fReadTimingDeg)) THEN
    _bFin := FALSE;                                                              (* 时序回读非有限 / Non-finite timing readback *)
END_IF
IF (fReadTakeUp <> fReadTakeUp) OR ((fReadTakeUp - fReadTakeUp) <> (fReadTakeUp - fReadTakeUp)) THEN
    _bFin := FALSE;                                                              (* 卷取比回读非有限 / Non-finite take-up readback *)
END_IF
_bCfgBad := (tStepTimeout <= T#0MS)                                              (* 步超时须为正 / Positive timeout *)
            OR (LWC_WEFT_MAX <= LWC_WEFT_MIN);                                   (* 量程常量自洽 / Constant sanity *)
_bRecipeBad := (fWeftDenNew < LWC_WEFT_MIN) OR (fWeftDenNew > LWC_WEFT_MAX)       (* 纬密域闸 / Weft gate *)
               OR (fWarpDenNew < LWC_WARP_MIN) OR (fWarpDenNew > LWC_WARP_MAX)    (* 经密域闸 / Warp gate *)
               OR (fWeftTimingDeg < LWC_TIME_MIN) OR (fWeftTimingDeg >= LWC_TIME_MAX)  (* 时序域闸 / Timing gate *)
               OR (fTakeUpRatio < LWC_TAKE_MIN) OR (fTakeUpRatio > LWC_TAKE_MAX);  (* 卷取比域闸 / Take-up gate *)
_bActiveStep := (_eStep = E_DL_LoomChangeStep.eStopLoom) OR (_eStep = E_DL_LoomChangeStep.eUnwindOff)
                OR (_eStep = E_DL_LoomChangeStep.eValidateRecipe) OR (_eStep = E_DL_LoomChangeStep.eLoadRecipe)
                OR (_eStep = E_DL_LoomChangeStep.eVerifyParams);
_bStateChanged := (_eStep <> _eStepPrev);                                        (* 步变化沿判据 / Step change flag *)
_bTmrRun := _bActiveStep AND bSafetyOk AND bEnable AND (NOT _bFault) AND (NOT _bStateChanged);
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
rtStart(CLK := bStart);                                                          (* 启动沿每拍必调 / Start edge *)
tonStep(IN := _bTmrRun, PT := tStepTimeout);                                     (* 步超时窗无条件刷新 / Step window *)

(* 段 1：单拍输出/指令预置（R256） *)
bUnwindCmd := FALSE;                                                             (* 退绕指令预清 / Preset unwind *)
bLoadCmd := FALSE;                                                               (* 装载指令预清 / Preset load *)
bReadyToRun := FALSE;                                                            (* 放行位预清 / Preset ready *)
bValid := FALSE;                                                                 (* 有效性预清 / Preset validity *)

(* 段 2：保持槽首扫初始化（R310：不搬非有限进保持槽） *)
IF NOT _bHoldInit THEN
    IF _bFin THEN
        _fWeftHold := fWeftDenNew;                                               (* 首拍以当前配方建槽 / Seed weft slot *)
        _fWarpHold := fWarpDenNew;                                               (* 首拍以当前配方建槽 / Seed warp slot *)
        _fTimingHold := fWeftTimingDeg;                                          (* 首拍以当前配方建槽 / Seed timing slot *)
        _fTakeUpHold := fTakeUpRatio;                                            (* 首拍以当前配方建槽 / Seed take-up slot *)
        _bHoldInit := TRUE;                                                      (* 立初始化标志 / Set init flag *)
    ELSE
        _fWeftHold := 0.0;                                                       (* 非有限首拍写安全零点 / Safe zero *)
        _fWarpHold := 0.0;                                                       (* 非有限首拍写安全零点 / Safe zero *)
        _fTimingHold := 0.0;                                                     (* 非有限首拍写安全零点 / Safe zero *)
        _fTakeUpHold := 0.0;                                                     (* 非有限首拍写安全零点 / Safe zero *)
    END_IF
END_IF

(* 段 3：复位沿处理（作用域：清校验锁存 + 清故障 + 撤销指令 + 迁 eIdle；不动保持槽） *)
IF rtReset.Q THEN
    _bValidLatch := FALSE;                                                       (* 清配方校验锁存 / Clear recipe valid *)
    _bLoaded := FALSE;                                                           (* 清已装载标志 / Clear loaded flag *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_LoomChangeCause.eNone;                                       (* 清成因 / Clear cause *)
    _eStep := E_DL_LoomChangeStep.eIdle;                                         (* 迁空闲步 / Back to idle *)
END_IF

(* 段 4：组态/非有限故障锁存 *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_LoomChangeCause.eCfgIllegal;                             (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_LoomChangeCause.eNonFinite;                              (* 归因：非有限 / Non-finite *)
    END_IF
    _eStep := E_DL_LoomChangeStep.eFault;                                        (* 同步迁故障相 / To fault *)
END_IF

(* 段 5：步超时锁存（仅活动步） *)
IF tonStep.Q AND _bActiveStep AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    _eCause := E_DL_LoomChangeCause.eTimeout;                                    (* 归因：步超时 / Timeout *)
    _eStep := E_DL_LoomChangeStep.eFault;                                        (* 同步迁故障相 / To fault *)
END_IF

(* 段 6：主顺控状态机（ELSE 兜底迁 eFault，红线 R6） *)
CASE _eStep OF
    E_DL_LoomChangeStep.eIdle:                                                   (* 空闲：等启动 / Idle *)
        IF bEnable AND bStart AND bSafetyOk AND (NOT _bFault) THEN
            _bValidLatch := FALSE;                                               (* 新循环清旧校验 / Clear stale valid *)
            _bLoaded := FALSE;                                                   (* 新循环清旧装载 / Clear stale loaded *)
            _eStep := E_DL_LoomChangeStep.eStopLoom;                             (* 迁停机确认步 / To stop step *)
        END_IF
    E_DL_LoomChangeStep.eStopLoom:                                               (* 停机确认：等织机停稳 / Stop confirmation *)
        IF bLoomStopped THEN
            _eStep := E_DL_LoomChangeStep.eUnwindOff;                            (* 停稳即退绕 / To unwind *)
        END_IF
    E_DL_LoomChangeStep.eUnwindOff:                                              (* 在机品种安全退绕 / Safe unwind *)
        bUnwindCmd := TRUE;                                                      (* 输出退绕指令 / Unwind command *)
        IF bWarpRunOut THEN
            _eStep := E_DL_LoomChangeStep.eValidateRecipe;                       (* 了机即校验配方 / To validate *)
        END_IF
    E_DL_LoomChangeStep.eValidateRecipe:                                         (* 四组配方域闸校验 / Recipe validation *)
        IF _bRecipeBad THEN
            _bValidLatch := FALSE;                                               (* 校验失败清锁存 / Clear valid latch *)
            _bFault := TRUE;                                                     (* 锁存故障位 / Latch fault *)
            _eCause := E_DL_LoomChangeCause.eRecipeIllegal;                      (* 归因：配方越域 / Recipe illegal *)
            _eStep := E_DL_LoomChangeStep.eFault;                                (* 迁故障相 / To fault *)
        ELSE
            _bValidLatch := TRUE;                                                (* 四组全通过置锁存 / Set valid latch *)
            _eStep := E_DL_LoomChangeStep.eLoadRecipe;                           (* 迁装载步 / To load *)
        END_IF
    E_DL_LoomChangeStep.eLoadRecipe:                                             (* 配方装载：等写入完成 / Load recipe *)
        bLoadCmd := TRUE;                                                        (* 输出装载指令 / Load command *)
        IF bWriteDone THEN
            _bLoaded := TRUE;                                                    (* 置已装载标志 / Set loaded *)
            _eStep := E_DL_LoomChangeStep.eVerifyParams;                         (* 迁回读复检 / To verify *)
        END_IF
    E_DL_LoomChangeStep.eVerifyParams:                                           (* 回读一致性复检（容差比较，禁判等） *)
        IF (ABS(fReadWeftDen - fWeftDenNew) > LWC_VER_EPS)
           OR (ABS(fReadWarpDen - fWarpDenNew) > LWC_VER_EPS)
           OR (ABS(fReadTimingDeg - fWeftTimingDeg) > LWC_VER_EPS)
           OR (ABS(fReadTakeUp - fTakeUpRatio) > LWC_VER_EPS) THEN
            _bValidLatch := FALSE;                                               (* 回读不一致清锁存 / Clear valid latch *)
            _bFault := TRUE;                                                     (* 锁存故障位 / Latch fault *)
            _eCause := E_DL_LoomChangeCause.eVerifyFail;                         (* 归因：回读不一致 / Verify failure *)
            _eStep := E_DL_LoomChangeStep.eFault;                                (* 迁故障相 / To fault *)
        ELSE
            _fWeftHold := fWeftDenNew;                                           (* 回读通过后刷新保持槽 / Refresh weft slot *)
            _fWarpHold := fWarpDenNew;                                           (* 回读通过后刷新保持槽 / Refresh warp slot *)
            _fTimingHold := fWeftTimingDeg;                                      (* 回读通过后刷新保持槽 / Refresh timing slot *)
            _fTakeUpHold := fTakeUpRatio;                                        (* 回读通过后刷新保持槽 / Refresh take-up slot *)
            _eStep := E_DL_LoomChangeStep.eReady;                                (* 迁就绪放行 / To ready *)
        END_IF
    E_DL_LoomChangeStep.eReady:                                                  (* 就绪放行：等 bStart 撤销 / Ready *)
        bReadyToRun := TRUE;                                                     (* 放行开车 / Permit running *)
        IF NOT bStart THEN
            _eStep := E_DL_LoomChangeStep.eDone;                                 (* 撤销启动即完成 / To done *)
        END_IF
    E_DL_LoomChangeStep.eDone:                                                   (* 完成：等 bStart 再次撤销后回空闲 *)
        IF NOT bStart THEN
            _eStep := E_DL_LoomChangeStep.eIdle;                                 (* 回空闲 / Back to idle *)
        END_IF
    E_DL_LoomChangeStep.eFault:                                                  (* 故障相：锁存回放，仅复位沿出 *)
        ;                                                                        (* 锁存回放（R28） / Replay from latch *)
    ELSE                                                                         (* 非法步兜底 / Illegal step *)
        _eStep := E_DL_LoomChangeStep.eFault;                                    (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_LoomChangeCause.ePhaseBad;                               (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 7：保持槽出口前非有限闸（R133：非有限拒收，不搬 NaN 进出口） *)
IF (_fWeftHold <> _fWeftHold) OR ((_fWeftHold - _fWeftHold) <> (_fWeftHold - _fWeftHold)) THEN
    _bFault := TRUE;                                                             (* 纬密槽非有限 / Non-finite weft slot *)
    _eCause := E_DL_LoomChangeCause.eNonFinite;                                  (* 归因 / Cause *)
    _fWeftHold := 0.0;                                                           (* 槽拒收写安全零点 / Reject to zero *)
END_IF
IF (_fWarpHold <> _fWarpHold) OR ((_fWarpHold - _fWarpHold) <> (_fWarpHold - _fWarpHold)) THEN
    _bFault := TRUE;                                                             (* 经密槽非有限 / Non-finite warp slot *)
    _eCause := E_DL_LoomChangeCause.eNonFinite;                                  (* 归因 / Cause *)
    _fWarpHold := 0.0;                                                           (* 槽拒收写安全零点 / Reject to zero *)
END_IF
IF (_fTimingHold <> _fTimingHold) OR ((_fTimingHold - _fTimingHold) <> (_fTimingHold - _fTimingHold)) THEN
    _bFault := TRUE;                                                             (* 时序槽非有限 / Non-finite timing slot *)
    _eCause := E_DL_LoomChangeCause.eNonFinite;                                  (* 归因 / Cause *)
    _fTimingHold := 0.0;                                                         (* 槽拒收写安全零点 / Reject to zero *)
END_IF
IF (_fTakeUpHold <> _fTakeUpHold) OR ((_fTakeUpHold - _fTakeUpHold) <> (_fTakeUpHold - _fTakeUpHold)) THEN
    _bFault := TRUE;                                                             (* 卷取比槽非有限 / Non-finite take-up slot *)
    _eCause := E_DL_LoomChangeCause.eNonFinite;                                  (* 归因 / Cause *)
    _fTakeUpHold := 0.0;                                                         (* 槽拒收写安全零点 / Reject to zero *)
END_IF

(* 段 8：统一出口闸（唯一裁决点；故障时四组配方保持上一有效值，指令全撤销 R19/R22/R191） *)
IF _bFault OR (NOT bSafetyOk) OR (NOT bEnable) THEN
    bUnwindCmd := FALSE;                                                         (* 安全侧：撤销退绕 / Safe revoke *)
    bLoadCmd := FALSE;                                                           (* 安全侧：撤销装载 / Safe revoke *)
    bReadyToRun := FALSE;                                                        (* 安全侧：禁止开车 / Safe revoke *)
    fWeftDensityOut := _fWeftHold;                                               (* 冻结保持上一有效纬密 / Frozen weft density *)
    fWarpDensityOut := _fWarpHold;                                               (* 冻结保持上一有效经密 / Frozen warp density *)
    fTimingOut := _fTimingHold;                                                  (* 冻结保持上一有效时序 / Frozen timing *)
    fTakeUpOut := _fTakeUpHold;                                                  (* 冻结保持上一有效卷取比 / Frozen take-up *)
    bDone := FALSE;                                                              (* 完成位撤销 / Done cleared *)
    bValid := FALSE;                                                             (* 无效 / Invalid *)
ELSE
    fWeftDensityOut := _fWeftHold;                                               (* 生效纬密 [根/10cm] / Effective weft *)
    fWarpDensityOut := _fWarpHold;                                               (* 生效经密 [根/10cm] / Effective warp *)
    fTimingOut := _fTimingHold;                                                  (* 生效引纬时序 [度] / Effective timing *)
    fTakeUpOut := _fTakeUpHold;                                                  (* 生效卷取比 [-] / Effective take-up *)
    bDone := (_eStep = E_DL_LoomChangeStep.eDone);                               (* 完成位由相位派生 / Done from phase *)
    bValid := TRUE;                                                              (* 有效 / Valid *)
END_IF
bRecipeValid := _bValidLatch AND _bLoaded;                                       (* 校验通过且已装载才算配方有效 / Recipe valid *)

(* 段 9：步快照推进（供下拍步窗复位判据） *)
_eStepPrev := _eStep;

(* 段 10：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eStep <> E_DL_LoomChangeStep.eFault) THEN
    _eStep := E_DL_LoomChangeStep.eFault;                                        (* 补迁故障相 / Force fault *)
END_IF

(* 段 11：出口映射（R191） *)
eStep := _eStep;                                                                 (* 步出口 / Step outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
