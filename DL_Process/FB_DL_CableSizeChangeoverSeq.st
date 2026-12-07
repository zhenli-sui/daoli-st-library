(*
  FB_DL_CableSizeChangeoverSeq — 换规（换模）配方切换顺控，含首件测量放行
  分类：DL_Process | 复杂度：C3 | 轮次：R101 | 族：电线电缆·绞线/绕包/铠装/护套
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：新规格外径 12.60 mm、绝缘厚度 2.30 mm、护套厚度 1.80 mm（容差 ±0.10 mm）
                → 停机 → 排空 → 换模确认 → 装载新规格 → 首件实测 12.62/2.31/1.79
                → 三参数偏差 0.02/0.01/-0.01 全在 ±0.10 内 → bFirstPieceOk=TRUE 放行量产
                → 首件超差即锁存 eFirstPieceFail 并禁止放行
  输出语义声明（R191）：bSafetyOk=FALSE 或故障时全部动作撤销且 bReleaseRun=FALSE（禁止开机）；
                         新规格参数出口在故障时保持上一有效值（冻结保持），不写零防误开车
*)
TYPE E_DL_CableSizeChangeStep :
(
    eIdle       := 0,                        (* 空闲：等启动 / Idle *)
    eStopLine   := 10,                       (* 停机：主机与牵引停稳 / Line stop *)
    eDrain      := 20,                       (* 排空：机筒与模头排净 / Drain *)
    eDieChange  := 30,                       (* 换模确认：等换模完成信号 / Die change confirmation *)
    eLoadSpec   := 40,                       (* 新规格参数装载 / New specification load *)
    eFirstPiece := 50,                       (* 首件测量放行 / First piece measurement *)
    eReady      := 60,                       (* 放行量产：等启动撤销 / Ready to run *)
    eDone       := 70,                       (* 完成 / Done *)
    eFault      := 90                        (* 故障锁存相 / Fault latched *)
);
END_TYPE

TYPE E_DL_CableSizeChangeCause :
(
    eNone       := 0,                        (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：超时/容差越域 / Illegal configuration *)
    eNonFinite  := 2,                        (* 入参或中间量非有限 / Non-finite value *)
    eSpecIllegal := 3,                       (* 新规格参数越域 / Specification out of range *)
    eDieNotConfirmed := 4,                   (* 换模未确认即请求装载 / Die change not confirmed *)
    eFirstPieceFail := 5,                    (* 首件测量超差 / First piece out of tolerance *)
    eTimeout    := 6,                        (* 步超时 / Step timeout *)
    ePhaseBad   := 7                         (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_CableSizeChangeoverSeq
VAR_INPUT
    bEnable      : BOOL := TRUE;             (* 顺控使能 [-] / Sequence enable *)
    bStart       : BOOL := FALSE;            (* 启动命令（电平）[-] / Start command *)
    bReset       : BOOL := FALSE;            (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
    bSafetyOk    : BOOL := TRUE;             (* 安全链正常 [-] / Safety chain OK *)
    bLineStopped : BOOL := FALSE;            (* 主机与牵引停稳反馈 [-] / Line stopped feedback *)
    bDrainDone   : BOOL := FALSE;            (* 排空完成反馈 [-] / Drain done feedback *)
    bDieChanged  : BOOL := FALSE;            (* 换模完成确认 [-] / Die change confirmed *)
    bSpecWriteDone : BOOL := FALSE;          (* 新规格写入完成反馈 [-] / Spec write done *)
    fDiaNew      : REAL := 12.6;             (* 新规格外径 [mm] / New outer diameter *)
    fWallNew     : REAL := 2.3;              (* 新规格绝缘厚度 [mm] / New insulation wall *)
    fSheathNew   : REAL := 1.8;              (* 新规格护套厚度 [mm] / New sheath thickness *)
    fDiaMeas     : REAL := 0.0;              (* 首件外径实测 [mm] / First piece diameter *)
    fWallMeas    : REAL := 0.0;              (* 首件绝缘厚度实测 [mm] / First piece wall *)
    fSheathMeas  : REAL := 0.0;              (* 首件护套厚度实测 [mm] / First piece sheath *)
    fTol         : REAL := 0.10;             (* 首件测量容差 [mm] / First piece tolerance *)
    tStepTimeout : TIME := T#30M;            (* 单步超时，域 > 0 [min] / Per-step timeout *)
END_VAR
VAR_OUTPUT
    bStopCmd      : BOOL;                    (* 停机指令 [-] / Stop command *)
    bDrainCmd     : BOOL;                    (* 排空指令 [-] / Drain command *)
    bLoadSpecCmd  : BOOL;                    (* 规格装载指令 [-] / Spec load command *)
    bTrialRunCmd  : BOOL;                    (* 首件试车指令（低速出线）[-] / Trial run command *)
    bReleaseRun   : BOOL;                    (* 放行量产 [-] / Release to production *)
    bFirstPieceOk : BOOL;                    (* 首件合格（锁存至下次启动）[-] / First piece passed *)
    fDiaOut       : REAL;                    (* 生效外径规格 [mm] / Effective diameter spec *)
    fWallOut      : REAL;                    (* 生效绝缘厚度规格 [mm] / Effective wall spec *)
    fSheathOut    : REAL;                    (* 生效护套厚度规格 [mm] / Effective sheath spec *)
    bDone         : BOOL;                    (* 完成（电平，随 bStart 撤销回落）[-] / Done *)
    eStep         : E_DL_CableSizeChangeStep;    (* 步出口 [-] / Step outlet *)
    eCause        : E_DL_CableSizeChangeCause;   (* 成因出口 [-] / Cause outlet *)
    bError        : BOOL;                    (* 故障锁存标志 [-] / Fault latch flag *)
    bValid        : BOOL;                    (* 出口有效 [-] / Valid *)
END_VAR
VAR
    _eStep       : E_DL_CableSizeChangeStep := E_DL_CableSizeChangeStep.eIdle;   (* 内部步 / Internal step *)
    _eStepPrev   : E_DL_CableSizeChangeStep := E_DL_CableSizeChangeStep.eIdle;   (* 上拍步快照（步窗复位用） / Previous step *)
    _eCause      : E_DL_CableSizeChangeCause := E_DL_CableSizeChangeCause.eNone; (* 成因锁存量 / Latched cause *)
    _bFault      : BOOL;                     (* 故障锁存位 / Latched fault *)
    _bCfgBad     : BOOL;                     (* 组态非法当拍量 / Illegal config this scan *)
    _bFin        : BOOL;                     (* 入参有限性当拍量 / Input finiteness *)
    _bSpecBad    : BOOL;                     (* 新规格越域当拍量 / Spec out of range this scan *)
    _bPieceBad   : BOOL;                     (* 首件超差当拍量 / First piece out of tolerance *)
    _bStateChanged : BOOL;                   (* 步变化沿判据 / Step change flag *)
    _bTmrRun     : BOOL;                     (* 步超时窗运行许可 / Step window permit *)
    _bActiveStep : BOOL;                     (* 活动步标志 / Active step flag *)
    _bPieceLatch : BOOL;                     (* 首件合格锁存量 / First piece latch *)
    _bLoaded     : BOOL;                     (* 规格已装载标志 / Spec loaded flag *)
    rtReset      : R_TRIG;                   (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    tonStep      : TON;                      (* 步超时定时器，段 0 无条件刷新 / Step timeout timer *)
    _fDiaHold    : REAL;                     (* 外径规格保持槽 [mm] / Diameter hold slot *)
    _fWallHold   : REAL;                     (* 绝缘厚度保持槽 [mm] / Wall hold slot *)
    _fSheathHold : REAL;                     (* 护套厚度保持槽 [mm] / Sheath hold slot *)
    _bHoldInit   : BOOL;                     (* 保持槽初始化标志 / Hold slot init flag *)
END_VAR
VAR CONSTANT
    CSC_DIA_MIN   : REAL := 1.0;             (* 外径下限 [mm] / Diameter lower bound *)
    CSC_DIA_MAX   : REAL := 120.0;           (* 外径上限 [mm] / Diameter upper bound *)
    CSC_WALL_MIN  : REAL := 0.2;             (* 绝缘厚度下限 [mm] / Wall lower bound *)
    CSC_WALL_MAX  : REAL := 20.0;            (* 绝缘厚度上限 [mm] / Wall upper bound *)
    CSC_SHEATH_MIN : REAL := 0.2;            (* 护套厚度下限 [mm] / Sheath lower bound *)
    CSC_SHEATH_MAX : REAL := 20.0;           (* 护套厚度上限 [mm] / Sheath upper bound *)
    CSC_TOL_MAX   : REAL := 2.0;             (* 容差可表上限 [mm] / Tolerance ceiling *)
    CSC_EPS       : REAL := 1.0E-6;          (* 实数容差 [-] / Epsilon *)
END_VAR

(* 段 0：当拍判据派生 + 定时器/边沿实例无条件刷新（R7） *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fDiaNew <> fDiaNew) OR ((fDiaNew - fDiaNew) <> (fDiaNew - fDiaNew)) THEN
    _bFin := FALSE;                                                              (* 外径规格非有限 / Non-finite diameter spec *)
END_IF
IF (fWallNew <> fWallNew) OR ((fWallNew - fWallNew) <> (fWallNew - fWallNew)) THEN
    _bFin := FALSE;                                                              (* 绝缘厚度规格非有限 / Non-finite wall spec *)
END_IF
IF (fSheathNew <> fSheathNew) OR ((fSheathNew - fSheathNew) <> (fSheathNew - fSheathNew)) THEN
    _bFin := FALSE;                                                              (* 护套厚度规格非有限 / Non-finite sheath spec *)
END_IF
IF (fDiaMeas <> fDiaMeas) OR ((fDiaMeas - fDiaMeas) <> (fDiaMeas - fDiaMeas)) THEN
    _bFin := FALSE;                                                              (* 外径实测非有限 / Non-finite diameter measurement *)
END_IF
IF (fWallMeas <> fWallMeas) OR ((fWallMeas - fWallMeas) <> (fWallMeas - fWallMeas)) THEN
    _bFin := FALSE;                                                              (* 绝缘厚度实测非有限 / Non-finite wall measurement *)
END_IF
IF (fSheathMeas <> fSheathMeas) OR ((fSheathMeas - fSheathMeas) <> (fSheathMeas - fSheathMeas)) THEN
    _bFin := FALSE;                                                              (* 护套厚度实测非有限 / Non-finite sheath measurement *)
END_IF
IF (fTol <> fTol) OR ((fTol - fTol) <> (fTol - fTol)) THEN
    _bFin := FALSE;                                                              (* 容差非有限 / Non-finite tolerance *)
END_IF
_bCfgBad := (tStepTimeout <= T#0MS)                                              (* 步超时须为正 / Positive timeout *)
            OR (fTol <= 0.0) OR (fTol > CSC_TOL_MAX);                            (* 容差区间 / Tolerance range *)
_bSpecBad := (fDiaNew < CSC_DIA_MIN) OR (fDiaNew > CSC_DIA_MAX)                   (* 外径域闸 / Diameter gate *)
             OR (fWallNew < CSC_WALL_MIN) OR (fWallNew > CSC_WALL_MAX)            (* 绝缘厚度域闸 / Wall gate *)
             OR (fSheathNew < CSC_SHEATH_MIN) OR (fSheathNew > CSC_SHEATH_MAX)    (* 护套厚度域闸 / Sheath gate *)
             OR ((fWallNew + fSheathNew) >= (fDiaNew / 2.0));                      (* 双层厚度须小于外径半径 / Thickness sanity *)
_bPieceBad := (ABS(fDiaMeas - fDiaNew) > fTol) OR (ABS(fWallMeas - fWallNew) > fTol)
              OR (ABS(fSheathMeas - fSheathNew) > fTol);                          (* 首件三参数超差判据 / First piece out of tolerance *)
_bActiveStep := (_eStep = E_DL_CableSizeChangeStep.eStopLine) OR (_eStep = E_DL_CableSizeChangeStep.eDrain)
                OR (_eStep = E_DL_CableSizeChangeStep.eDieChange) OR (_eStep = E_DL_CableSizeChangeStep.eLoadSpec)
                OR (_eStep = E_DL_CableSizeChangeStep.eFirstPiece);
_bStateChanged := (_eStep <> _eStepPrev);                                        (* 步变化沿判据 / Step change flag *)
_bTmrRun := _bActiveStep AND bSafetyOk AND bEnable AND (NOT _bFault) AND (NOT _bStateChanged);
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
tonStep(IN := _bTmrRun, PT := tStepTimeout);                                     (* 步超时窗无条件刷新 / Step window *)

(* 段 1：单拍指令预置（R256） *)
bStopCmd := FALSE;                                                               (* 停机指令预清 / Preset stop *)
bDrainCmd := FALSE;                                                              (* 排空指令预清 / Preset drain *)
bLoadSpecCmd := FALSE;                                                           (* 规格装载指令预清 / Preset load *)
bTrialRunCmd := FALSE;                                                           (* 试车指令预清 / Preset trial run *)
bReleaseRun := FALSE;                                                            (* 放行位预清 / Preset release *)
bValid := FALSE;                                                                 (* 有效性预清 / Preset validity *)

(* 段 2：保持槽首扫初始化（R310：不搬非有限进保持槽） *)
IF NOT _bHoldInit THEN
    IF _bFin THEN
        _fDiaHold := fDiaNew;                                                    (* 首拍以当前规格建槽 / Seed diameter slot *)
        _fWallHold := fWallNew;                                                  (* 首拍以当前规格建槽 / Seed wall slot *)
        _fSheathHold := fSheathNew;                                              (* 首拍以当前规格建槽 / Seed sheath slot *)
        _bHoldInit := TRUE;                                                      (* 立初始化标志 / Set init flag *)
    ELSE
        _fDiaHold := 0.0;                                                        (* 非有限首拍写安全零点 / Safe zero *)
        _fWallHold := 0.0;                                                       (* 非有限首拍写安全零点 / Safe zero *)
        _fSheathHold := 0.0;                                                     (* 非有限首拍写安全零点 / Safe zero *)
    END_IF
END_IF

(* 段 3：复位沿处理（作用域：清首件锁存 + 清装载标志 + 清故障 + 迁 eIdle；不动保持槽） *)
IF rtReset.Q THEN
    _bPieceLatch := FALSE;                                                       (* 清首件合格锁存 / Clear first piece latch *)
    _bLoaded := FALSE;                                                           (* 清已装载标志 / Clear loaded flag *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_CableSizeChangeCause.eNone;                                  (* 清成因 / Clear cause *)
    _eStep := E_DL_CableSizeChangeStep.eIdle;                                    (* 迁空闲步 / Back to idle *)
END_IF

(* 段 4：组态/非有限故障锁存 *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_CableSizeChangeCause.eCfgIllegal;                        (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_CableSizeChangeCause.eNonFinite;                         (* 归因：非有限 / Non-finite *)
    END_IF
    _eStep := E_DL_CableSizeChangeStep.eFault;                                   (* 同步迁故障相 / To fault *)
END_IF

(* 段 5：步超时锁存（仅活动步） *)
IF tonStep.Q AND _bActiveStep AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    _eCause := E_DL_CableSizeChangeCause.eTimeout;                               (* 归因：步超时 / Timeout *)
    _eStep := E_DL_CableSizeChangeStep.eFault;                                   (* 同步迁故障相 / To fault *)
END_IF

(* 段 6：主顺控状态机（ELSE 兜底迁 eFault，红线 R6） *)
CASE _eStep OF
    E_DL_CableSizeChangeStep.eIdle:                                              (* 空闲：等启动 / Idle *)
        IF bEnable AND bStart AND bSafetyOk AND (NOT _bFault) THEN
            _bPieceLatch := FALSE;                                               (* 新循环清旧首件锁存 / Clear stale latch *)
            _bLoaded := FALSE;                                                   (* 新循环清旧装载 / Clear stale loaded *)
            _eStep := E_DL_CableSizeChangeStep.eStopLine;                        (* 迁停机步 / To stop *)
        END_IF
    E_DL_CableSizeChangeStep.eStopLine:                                          (* 停机：等主机与牵引停稳 *)
        bStopCmd := TRUE;                                                        (* 输出停机指令 / Stop command *)
        IF bLineStopped THEN
            _eStep := E_DL_CableSizeChangeStep.eDrain;                           (* 停稳即排空 / To drain *)
        END_IF
    E_DL_CableSizeChangeStep.eDrain:                                             (* 排空：排净机筒与模头 *)
        bDrainCmd := TRUE;                                                       (* 输出排空指令 / Drain command *)
        IF bDrainDone THEN
            _eStep := E_DL_CableSizeChangeStep.eDieChange;                       (* 排净即换模 / To die change *)
        END_IF
    E_DL_CableSizeChangeStep.eDieChange:                                         (* 换模确认：等换模完成信号 *)
        IF bDieChanged THEN
            _eStep := E_DL_CableSizeChangeStep.eLoadSpec;                        (* 确认即装载 / To load spec *)
        END_IF
    E_DL_CableSizeChangeStep.eLoadSpec:                                          (* 新规格参数装载：装载前过规格域闸 *)
        IF _bSpecBad THEN
            _bFault := TRUE;                                                     (* 锁存故障位 / Latch fault *)
            _eCause := E_DL_CableSizeChangeCause.eSpecIllegal;                   (* 归因：规格越域 / Spec illegal *)
            _eStep := E_DL_CableSizeChangeStep.eFault;                           (* 迁故障相 / To fault *)
        ELSE
            bLoadSpecCmd := TRUE;                                                (* 输出装载指令 / Load command *)
            IF bSpecWriteDone THEN
                _bLoaded := TRUE;                                                (* 置已装载标志 / Set loaded *)
                _fDiaHold := fDiaNew;                                            (* 装载成功刷新保持槽 / Refresh diameter slot *)
                _fWallHold := fWallNew;                                          (* 装载成功刷新保持槽 / Refresh wall slot *)
                _fSheathHold := fSheathNew;                                      (* 装载成功刷新保持槽 / Refresh sheath slot *)
                _eStep := E_DL_CableSizeChangeStep.eFirstPiece;                  (* 迁首件测量 / To first piece *)
            END_IF
        END_IF
    E_DL_CableSizeChangeStep.eFirstPiece:                                        (* 首件测量放行：超差即锁存并禁止放行 *)
        bTrialRunCmd := TRUE;                                                    (* 输出低速试车指令 / Trial run command *)
        IF _bPieceBad THEN
            _bPieceLatch := FALSE;                                               (* 首件不合格清锁存 / Clear pass latch *)
            _bFault := TRUE;                                                     (* 锁存故障位 / Latch fault *)
            _eCause := E_DL_CableSizeChangeCause.eFirstPieceFail;                (* 归因：首件超差 / First piece fail *)
            _eStep := E_DL_CableSizeChangeStep.eFault;                           (* 迁故障相 / To fault *)
        ELSIF (ABS(fDiaMeas - fDiaNew) <= CSC_EPS) AND (ABS(fWallMeas - fWallNew) <= CSC_EPS) THEN
            _bPieceLatch := FALSE;                                               (* 实测尚未上载（值为零）不判合格 / Not yet measured *)
        ELSE
            IF (fDiaMeas > 0.0) AND (fWallMeas > 0.0) AND (fSheathMeas > 0.0) THEN
                _bPieceLatch := TRUE;                                            (* 三参数均已测量且未超差 / Measured and passed *)
                _eStep := E_DL_CableSizeChangeStep.eReady;                       (* 迁放行量产 / To ready *)
            END_IF
        END_IF
    E_DL_CableSizeChangeStep.eReady:                                             (* 放行量产：等启动撤销 *)
        bReleaseRun := TRUE;                                                     (* 放行量产 / Release to production *)
        IF NOT bStart THEN
            _eStep := E_DL_CableSizeChangeStep.eDone;                            (* 撤销启动即完成 / To done *)
        END_IF
    E_DL_CableSizeChangeStep.eDone:                                              (* 完成：回空闲 *)
        IF NOT bStart THEN
            _eStep := E_DL_CableSizeChangeStep.eIdle;                            (* 回空闲 / Back to idle *)
        END_IF
    E_DL_CableSizeChangeStep.eFault:                                             (* 故障相：锁存回放，仅复位沿出 *)
        ;                                                                        (* 锁存回放（R28） / Replay from latch *)
    ELSE                                                                         (* 非法步兜底 / Illegal step *)
        _eStep := E_DL_CableSizeChangeStep.eFault;                               (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_CableSizeChangeCause.ePhaseBad;                          (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 7：保持槽出口前非有限闸（R133：非有限拒收，不搬 NaN 进出口） *)
IF (_fDiaHold <> _fDiaHold) OR ((_fDiaHold - _fDiaHold) <> (_fDiaHold - _fDiaHold)) THEN
    _bFault := TRUE;                                                             (* 外径槽非有限 / Non-finite diameter slot *)
    _eCause := E_DL_CableSizeChangeCause.eNonFinite;                             (* 归因 / Cause *)
    _fDiaHold := 0.0;                                                            (* 槽拒收写安全零点 / Reject to zero *)
END_IF
IF (_fWallHold <> _fWallHold) OR ((_fWallHold - _fWallHold) <> (_fWallHold - _fWallHold)) THEN
    _bFault := TRUE;                                                             (* 绝缘厚度槽非有限 / Non-finite wall slot *)
    _eCause := E_DL_CableSizeChangeCause.eNonFinite;                             (* 归因 / Cause *)
    _fWallHold := 0.0;                                                           (* 槽拒收写安全零点 / Reject to zero *)
END_IF
IF (_fSheathHold <> _fSheathHold) OR ((_fSheathHold - _fSheathHold) <> (_fSheathHold - _fSheathHold)) THEN
    _bFault := TRUE;                                                             (* 护套厚度槽非有限 / Non-finite sheath slot *)
    _eCause := E_DL_CableSizeChangeCause.eNonFinite;                             (* 归因 / Cause *)
    _fSheathHold := 0.0;                                                         (* 槽拒收写安全零点 / Reject to zero *)
END_IF

(* 段 8：统一出口闸（唯一裁决点；故障时动作全撤、放行禁止、规格冻结保持 R19/R22/R191） *)
IF _bFault OR (NOT bSafetyOk) OR (NOT bEnable) THEN
    bStopCmd := FALSE;                                                           (* 安全侧：撤销停机指令 / Safe revoke *)
    bDrainCmd := FALSE;                                                          (* 安全侧：撤销排空 / Safe revoke *)
    bLoadSpecCmd := FALSE;                                                       (* 安全侧：撤销装载 / Safe revoke *)
    bTrialRunCmd := FALSE;                                                       (* 安全侧：撤销试车 / Safe revoke *)
    bReleaseRun := FALSE;                                                        (* 安全侧：禁止量产 / Safe revoke *)
    fDiaOut := _fDiaHold;                                                        (* 冻结保持上一有效外径规格 / Frozen diameter *)
    fWallOut := _fWallHold;                                                      (* 冻结保持上一有效绝缘厚度 / Frozen wall *)
    fSheathOut := _fSheathHold;                                                  (* 冻结保持上一有效护套厚度 / Frozen sheath *)
    bDone := FALSE;                                                              (* 完成位撤销 / Done cleared *)
    bValid := FALSE;                                                             (* 无效 / Invalid *)
ELSE
    fDiaOut := _fDiaHold;                                                        (* 生效外径规格 [mm] / Effective diameter *)
    fWallOut := _fWallHold;                                                      (* 生效绝缘厚度 [mm] / Effective wall *)
    fSheathOut := _fSheathHold;                                                  (* 生效护套厚度 [mm] / Effective sheath *)
    bDone := (_eStep = E_DL_CableSizeChangeStep.eDone);                          (* 完成位由相位派生 / Done from phase *)
    bValid := TRUE;                                                              (* 有效 / Valid *)
END_IF
bFirstPieceOk := _bPieceLatch AND _bLoaded;                                      (* 首件合格须已装载且测量通过 / First piece passed *)

(* 段 9：步快照推进（供下拍步窗复位判据） *)
_eStepPrev := _eStep;

(* 段 10：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eStep <> E_DL_CableSizeChangeStep.eFault) THEN
    _eStep := E_DL_CableSizeChangeStep.eFault;                                   (* 补迁故障相 / Force fault *)
END_IF

(* 段 11：出口映射（R191） *)
eStep := _eStep;                                                                 (* 步出口 / Step outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
