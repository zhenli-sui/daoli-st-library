(*
  FB_DL_MdfResinRecipeChangeoverSeq — 施胶配方切换顺控，三路计量切换 + 管路置换 + 首板取样放行
  分类：DL_Process | 复杂度：C3 | 轮次：R101 | 族：中密度纤维板 MDF 生产线
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：胶种 2 号（施胶比 9.5 %）、固化剂 1.2 %、防水剂 0.8 %；
                管路置换量 120 L，首板取样判定：施胶比实测 9.6 %（容差 ±0.5）→ 合格
                → 停旧胶 → 管路置换 120 L → 依次选定三路计量设定 → 首板取样
                → 三参数均在容差内 → bFirstBoardOk=TRUE 放行；任一超差即锁存并禁止放行
  输出语义声明（R191）：bSafetyOk=FALSE 或故障时三路计量阀与置换泵全关、放行位撤销（安全侧）；
                         三路配方出口在故障时保持上一有效值（冻结保持，不写零防误配胶）
*)
TYPE E_DL_MdfRecipeChangeStep :
(
    eIdle        := 0,                       (* 空闲：等启动 / Idle *)
    eStopOldGlue := 10,                      (* 停旧胶：旧配方计量阀关断 / Stop old resin *)
    eFlush       := 20,                      (* 管路置换：冲洗至置换量达设定 / Line flushing *)
    eSelectResin := 30,                      (* 胶种切换：选新胶种与施胶比 / Resin selection *)
    eSelectHardener := 40,                   (* 固化剂切换 / Hardener selection *)
    eSelectWater := 50,                      (* 防水剂切换 / Water repellent selection *)
    eFirstBoard  := 60,                      (* 首板取样放行 / First board sampling *)
    eReady       := 70,                      (* 放行量产 / Ready to run *)
    eDone        := 80,                      (* 完成 / Done *)
    eFault       := 90                       (* 故障锁存相 / Fault latched *)
);
END_TYPE

TYPE E_DL_MdfRecipeChangeCause :
(
    eNone        := 0,                       (* 无故障成因 / No cause *)
    eCfgIllegal  := 1,                       (* 组态非法：超时/置换量/容差越域 / Illegal configuration *)
    eNonFinite   := 2,                       (* 入参或中间量非有限 / Non-finite value *)
    eRecipeIllegal := 3,                     (* 配方参数越域 / Recipe out of range *)
    eFlushIncomplete := 4,                   (* 置换量不足即请求切换 / Flush incomplete *)
    eFirstBoardFail := 5,                    (* 首板取样超差 / First board out of tolerance *)
    eTimeout     := 6,                       (* 步超时 / Step timeout *)
    ePhaseBad    := 7                        (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_MdfResinRecipeChangeoverSeq
VAR_INPUT
    bEnable       : BOOL := TRUE;            (* 顺控使能 [-] / Sequence enable *)
    bStart        : BOOL := FALSE;           (* 启动命令（电平）[-] / Start command *)
    bReset        : BOOL := FALSE;           (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
    bSafetyOk     : BOOL := TRUE;            (* 安全链正常 [-] / Safety chain OK *)
    bOldGlueStopped : BOOL := FALSE;         (* 旧胶阀关断反馈 [-] / Old resin stopped *)
    fFlushLiters  : REAL := 0.0;             (* 置换累计量 [L] / Flush volume *)
    fFlushSp      : REAL := 120.0;           (* 置换设定量 [L] / Flush setpoint *)
    fResinRatioNew : REAL := 9.5;            (* 新施胶比 [%] / New resin ratio *)
    fHardenerPctNew : REAL := 1.2;           (* 新固化剂比例 [%] / New hardener percentage *)
    fWaterPctNew  : REAL := 0.8;             (* 新防水剂比例 [%] / New water repellent percentage *)
    bRouteSelected : BOOL := FALSE;          (* 三路计量切换完成反馈 [-] / Route selection done *)
    fResinRatioMeas : REAL := 0.0;           (* 首板施胶比实测 [%] / Measured resin ratio *)
    fHardenerMeas : REAL := 0.0;             (* 首板固化剂实测 [%] / Measured hardener *)
    fWaterMeas    : REAL := 0.0;             (* 首板防水剂实测 [%] / Measured repellent *)
    fTol          : REAL := 0.5;             (* 首板取样容差 [%] / First board tolerance *)
    tStepTimeout  : TIME := T#20M;           (* 单步超时，域 > 0 [min] / Per-step timeout *)
END_VAR
VAR_OUTPUT
    bStopOldCmd   : BOOL;                    (* 旧胶阀关断指令 [-] / Stop old resin command *)
    bFlushCmd     : BOOL;                    (* 管路置换泵指令 [-] / Flush pump command *)
    bResinValveCmd : BOOL;                   (* 新胶种计量阀指令 [-] / New resin valve command *)
    bHardenerCmd  : BOOL;                    (* 固化剂计量阀指令 [-] / Hardener valve command *)
    bWaterCmd     : BOOL;                    (* 防水剂计量阀指令 [-] / Repellent valve command *)
    bSampleCmd    : BOOL;                    (* 首板取样指令 [-] / Sampling command *)
    bReleaseRun   : BOOL;                    (* 放行量产 [-] / Release to production *)
    bFirstBoardOk : BOOL;                    (* 首板合格（锁存至下次启动）[-] / First board passed *)
    fResinOut     : REAL;                    (* 生效施胶比 [%] / Effective resin ratio *)
    fHardenerOut  : REAL;                    (* 生效固化剂比例 [%] / Effective hardener *)
    fWaterOut     : REAL;                    (* 生效防水剂比例 [%] / Effective repellent *)
    bDone         : BOOL;                    (* 完成（电平，随 bStart 撤销回落）[-] / Done *)
    eStep         : E_DL_MdfRecipeChangeStep;    (* 步出口 [-] / Step outlet *)
    eCause        : E_DL_MdfRecipeChangeCause;   (* 成因出口 [-] / Cause outlet *)
    bError        : BOOL;                    (* 故障锁存标志 [-] / Fault latch flag *)
    bValid        : BOOL;                    (* 出口有效 [-] / Valid *)
END_VAR
VAR
    _eStep        : E_DL_MdfRecipeChangeStep := E_DL_MdfRecipeChangeStep.eIdle;   (* 内部步 / Internal step *)
    _eStepPrev    : E_DL_MdfRecipeChangeStep := E_DL_MdfRecipeChangeStep.eIdle;   (* 上拍步快照（步窗复位用） / Previous step *)
    _eCause       : E_DL_MdfRecipeChangeCause := E_DL_MdfRecipeChangeCause.eNone; (* 成因锁存量 / Latched cause *)
    _bFault       : BOOL;                    (* 故障锁存位 / Latched fault *)
    _bCfgBad      : BOOL;                    (* 组态非法当拍量 / Illegal config this scan *)
    _bFin         : BOOL;                    (* 入参有限性当拍量 / Input finiteness *)
    _bRecipeBad   : BOOL;                    (* 配方越域当拍量 / Recipe out of range this scan *)
    _bBoardBad    : BOOL;                    (* 首板超差当拍量 / First board out of tolerance *)
    _bStateChanged : BOOL;                   (* 步变化沿判据 / Step change flag *)
    _bTmrRun      : BOOL;                    (* 步超时窗运行许可 / Step window permit *)
    _bActiveStep  : BOOL;                    (* 活动步标志 / Active step flag *)
    _bBoardLatch  : BOOL;                    (* 首板合格锁存量 / First board latch *)
    _bRouteDone   : BOOL;                    (* 三路切换完成标志 / Route selection flag *)
    rtReset       : R_TRIG;                  (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    tonStep       : TON;                     (* 步超时定时器，段 0 无条件刷新 / Step timeout timer *)
    _fResinHold   : REAL;                    (* 施胶比保持槽 [%] / Resin hold slot *)
    _fHardHold    : REAL;                    (* 固化剂保持槽 [%] / Hardener hold slot *)
    _fWaterHold   : REAL;                    (* 防水剂保持槽 [%] / Repellent hold slot *)
    _bHoldInit    : BOOL;                    (* 保持槽初始化标志 / Hold slot init flag *)
END_VAR
VAR CONSTANT
    MRC_RATIO_MIN : REAL := 1.0;             (* 施胶比下限 [%] / Resin ratio lower bound *)
    MRC_RATIO_MAX : REAL := 30.0;            (* 施胶比上限 [%] / Resin ratio upper bound *)
    MRC_ADD_MIN   : REAL := 0.05;            (* 助剂比例下限 [%] / Additive lower bound *)
    MRC_ADD_MAX   : REAL := 10.0;            (* 助剂比例上限 [%] / Additive upper bound *)
    MRC_TOL_MAX   : REAL := 3.0;             (* 容差可表上限 [%] / Tolerance ceiling *)
    MRC_EPS       : REAL := 1.0E-6;          (* 实数容差 [-] / Epsilon *)
END_VAR

(* 段 0：当拍判据派生 + 定时器/边沿实例无条件刷新（R7） *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fFlushLiters <> fFlushLiters) OR ((fFlushLiters - fFlushLiters) <> (fFlushLiters - fFlushLiters)) THEN
    _bFin := FALSE;                                                              (* 置换量非有限 / Non-finite flush volume *)
END_IF
IF (fFlushSp <> fFlushSp) OR ((fFlushSp - fFlushSp) <> (fFlushSp - fFlushSp)) THEN
    _bFin := FALSE;                                                              (* 置换设定非有限 / Non-finite flush setpoint *)
END_IF
IF (fResinRatioNew <> fResinRatioNew) OR ((fResinRatioNew - fResinRatioNew) <> (fResinRatioNew - fResinRatioNew)) THEN
    _bFin := FALSE;                                                              (* 施胶比非有限 / Non-finite resin ratio *)
END_IF
IF (fHardenerPctNew <> fHardenerPctNew) OR ((fHardenerPctNew - fHardenerPctNew) <> (fHardenerPctNew - fHardenerPctNew)) THEN
    _bFin := FALSE;                                                              (* 固化剂非有限 / Non-finite hardener *)
END_IF
IF (fWaterPctNew <> fWaterPctNew) OR ((fWaterPctNew - fWaterPctNew) <> (fWaterPctNew - fWaterPctNew)) THEN
    _bFin := FALSE;                                                              (* 防水剂非有限 / Non-finite repellent *)
END_IF
IF (fResinRatioMeas <> fResinRatioMeas) OR ((fResinRatioMeas - fResinRatioMeas) <> (fResinRatioMeas - fResinRatioMeas)) THEN
    _bFin := FALSE;                                                              (* 施胶比实测非有限 / Non-finite measured ratio *)
END_IF
IF (fHardenerMeas <> fHardenerMeas) OR ((fHardenerMeas - fHardenerMeas) <> (fHardenerMeas - fHardenerMeas)) THEN
    _bFin := FALSE;                                                              (* 固化剂实测非有限 / Non-finite measured hardener *)
END_IF
IF (fWaterMeas <> fWaterMeas) OR ((fWaterMeas - fWaterMeas) <> (fWaterMeas - fWaterMeas)) THEN
    _bFin := FALSE;                                                              (* 防水剂实测非有限 / Non-finite measured repellent *)
END_IF
IF (fTol <> fTol) OR ((fTol - fTol) <> (fTol - fTol)) THEN
    _bFin := FALSE;                                                              (* 容差非有限 / Non-finite tolerance *)
END_IF
_bCfgBad := (tStepTimeout <= T#0MS)                                              (* 步超时须为正 / Positive timeout *)
            OR (fFlushSp <= MRC_EPS)                                             (* 置换量须为正 / Positive flush setpoint *)
            OR (fTol <= 0.0) OR (fTol > MRC_TOL_MAX);                            (* 容差区间 / Tolerance range *)
_bRecipeBad := (fResinRatioNew < MRC_RATIO_MIN) OR (fResinRatioNew > MRC_RATIO_MAX)   (* 施胶比域闸 / Resin gate *)
               OR (fHardenerPctNew < MRC_ADD_MIN) OR (fHardenerPctNew > MRC_ADD_MAX)  (* 固化剂域闸 / Hardener gate *)
               OR (fWaterPctNew < MRC_ADD_MIN) OR (fWaterPctNew > MRC_ADD_MAX);   (* 防水剂域闸 / Repellent gate *)
_bBoardBad := (ABS(fResinRatioMeas - fResinRatioNew) > fTol)
              OR (ABS(fHardenerMeas - fHardenerPctNew) > fTol)
              OR (ABS(fWaterMeas - fWaterPctNew) > fTol);                        (* 首板三参数超差判据 / First board out of tolerance *)
_bActiveStep := (_eStep = E_DL_MdfRecipeChangeStep.eStopOldGlue) OR (_eStep = E_DL_MdfRecipeChangeStep.eFlush)
                OR (_eStep = E_DL_MdfRecipeChangeStep.eSelectResin) OR (_eStep = E_DL_MdfRecipeChangeStep.eSelectHardener)
                OR (_eStep = E_DL_MdfRecipeChangeStep.eSelectWater) OR (_eStep = E_DL_MdfRecipeChangeStep.eFirstBoard);
_bStateChanged := (_eStep <> _eStepPrev);                                        (* 步变化沿判据 / Step change flag *)
_bTmrRun := _bActiveStep AND bSafetyOk AND bEnable AND (NOT _bFault) AND (NOT _bStateChanged);
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
tonStep(IN := _bTmrRun, PT := tStepTimeout);                                     (* 步超时窗无条件刷新 / Step window *)

(* 段 1：单拍指令预置（R256） *)
bStopOldCmd := FALSE;                                                            (* 旧胶关断指令预清 / Preset stop old *)
bFlushCmd := FALSE;                                                              (* 置换泵指令预清 / Preset flush *)
bResinValveCmd := FALSE;                                                         (* 胶阀指令预清 / Preset resin valve *)
bHardenerCmd := FALSE;                                                           (* 固化剂阀指令预清 / Preset hardener *)
bWaterCmd := FALSE;                                                              (* 防水剂阀指令预清 / Preset repellent *)
bSampleCmd := FALSE;                                                             (* 取样指令预清 / Preset sampling *)
bReleaseRun := FALSE;                                                            (* 放行位预清 / Preset release *)
bValid := FALSE;                                                                 (* 有效性预清 / Preset validity *)

(* 段 2：保持槽首扫初始化（R310：不搬非有限进保持槽） *)
IF NOT _bHoldInit THEN
    IF _bFin THEN
        _fResinHold := fResinRatioNew;                                           (* 首拍以当前配方建槽 / Seed resin slot *)
        _fHardHold := fHardenerPctNew;                                           (* 首拍以当前配方建槽 / Seed hardener slot *)
        _fWaterHold := fWaterPctNew;                                             (* 首拍以当前配方建槽 / Seed repellent slot *)
        _bHoldInit := TRUE;                                                      (* 立初始化标志 / Set init flag *)
    ELSE
        _fResinHold := 0.0;                                                      (* 非有限首拍写安全零点 / Safe zero *)
        _fHardHold := 0.0;                                                       (* 非有限首拍写安全零点 / Safe zero *)
        _fWaterHold := 0.0;                                                      (* 非有限首拍写安全零点 / Safe zero *)
    END_IF
END_IF

(* 段 3：复位沿处理（作用域：清首板锁存 + 清切换标志 + 清故障 + 迁 eIdle；不动保持槽） *)
IF rtReset.Q THEN
    _bBoardLatch := FALSE;                                                       (* 清首板合格锁存 / Clear first board latch *)
    _bRouteDone := FALSE;                                                        (* 清三路切换完成标志 / Clear route flag *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_MdfRecipeChangeCause.eNone;                                  (* 清成因 / Clear cause *)
    _eStep := E_DL_MdfRecipeChangeStep.eIdle;                                    (* 迁空闲步 / Back to idle *)
END_IF

(* 段 4：组态/非有限故障锁存 *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_MdfRecipeChangeCause.eCfgIllegal;                        (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_MdfRecipeChangeCause.eNonFinite;                         (* 归因：非有限 / Non-finite *)
    END_IF
    _eStep := E_DL_MdfRecipeChangeStep.eFault;                                   (* 同步迁故障相 / To fault *)
END_IF

(* 段 5：步超时锁存（仅活动步） *)
IF tonStep.Q AND _bActiveStep AND (NOT _bFault) THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    _eCause := E_DL_MdfRecipeChangeCause.eTimeout;                               (* 归因：步超时 / Timeout *)
    _eStep := E_DL_MdfRecipeChangeStep.eFault;                                   (* 同步迁故障相 / To fault *)
END_IF

(* 段 6：主顺控状态机（ELSE 兜底迁 eFault，红线 R6） *)
CASE _eStep OF
    E_DL_MdfRecipeChangeStep.eIdle:                                              (* 空闲：等启动 / Idle *)
        IF bEnable AND bStart AND bSafetyOk AND (NOT _bFault) THEN
            _bBoardLatch := FALSE;                                               (* 新循环清旧首板锁存 / Clear stale latch *)
            _bRouteDone := FALSE;                                                (* 新循环清旧切换标志 / Clear stale route *)
            _eStep := E_DL_MdfRecipeChangeStep.eStopOldGlue;                     (* 迁停旧胶步 / To stop old resin *)
        END_IF
    E_DL_MdfRecipeChangeStep.eStopOldGlue:                                       (* 停旧胶：等关断反馈 *)
        bStopOldCmd := TRUE;                                                     (* 输出旧胶关断指令 / Stop command *)
        IF bOldGlueStopped THEN
            _eStep := E_DL_MdfRecipeChangeStep.eFlush;                           (* 关断即置换 / To flush *)
        END_IF
    E_DL_MdfRecipeChangeStep.eFlush:                                             (* 管路置换：累计量达设定 *)
        bFlushCmd := TRUE;                                                       (* 输出置换泵指令 / Flush command *)
        IF fFlushLiters >= fFlushSp THEN
            bFlushCmd := FALSE;                                                  (* 达量即停泵 / Stop pump *)
            _eStep := E_DL_MdfRecipeChangeStep.eSelectResin;                     (* 迁胶种切换 / To resin select *)
        END_IF
    E_DL_MdfRecipeChangeStep.eSelectResin:                                       (* 胶种切换：配方域闸后设定 *)
        IF _bRecipeBad THEN
            _bFault := TRUE;                                                     (* 锁存故障位 / Latch fault *)
            _eCause := E_DL_MdfRecipeChangeCause.eRecipeIllegal;                 (* 归因：配方越域 / Recipe illegal *)
            _eStep := E_DL_MdfRecipeChangeStep.eFault;                           (* 迁故障相 / To fault *)
        ELSIF fFlushLiters < fFlushSp THEN
            _bFault := TRUE;                                                     (* 锁存故障位 / Latch fault *)
            _eCause := E_DL_MdfRecipeChangeCause.eFlushIncomplete;               (* 归因：置换量不足 / Flush incomplete *)
            _eStep := E_DL_MdfRecipeChangeStep.eFault;                           (* 迁故障相 / To fault *)
        ELSE
            bResinValveCmd := TRUE;                                              (* 输出新胶阀指令 / New resin valve *)
            _eStep := E_DL_MdfRecipeChangeStep.eSelectHardener;                  (* 迁固化剂切换 / To hardener *)
        END_IF
    E_DL_MdfRecipeChangeStep.eSelectHardener:                                    (* 固化剂切换 *)
        bResinValveCmd := TRUE;                                                  (* 维持胶阀开 / Keep resin valve *)
        bHardenerCmd := TRUE;                                                    (* 输出固化剂阀指令 / Hardener valve *)
        _eStep := E_DL_MdfRecipeChangeStep.eSelectWater;                         (* 迁防水剂切换 / To repellent *)
    E_DL_MdfRecipeChangeStep.eSelectWater:                                       (* 防水剂切换：等三路切换完成反馈 *)
        bResinValveCmd := TRUE;                                                  (* 维持胶阀开 / Keep resin valve *)
        bHardenerCmd := TRUE;                                                    (* 维持固化剂阀开 / Keep hardener valve *)
        bWaterCmd := TRUE;                                                       (* 输出防水剂阀指令 / Repellent valve *)
        IF bRouteSelected THEN
            _bRouteDone := TRUE;                                                 (* 置三路切换完成 / Set route done *)
            _eStep := E_DL_MdfRecipeChangeStep.eFirstBoard;                      (* 迁首板取样 / To first board *)
        END_IF
    E_DL_MdfRecipeChangeStep.eFirstBoard:                                        (* 首板取样：三参数容差判定 *)
        bResinValveCmd := TRUE;                                                  (* 维持胶阀开 / Keep resin valve *)
        bHardenerCmd := TRUE;                                                    (* 维持固化剂阀开 / Keep hardener *)
        bWaterCmd := TRUE;                                                       (* 维持防水剂阀开 / Keep repellent *)
        bSampleCmd := TRUE;                                                      (* 输出取样指令 / Sampling command *)
        IF (fResinRatioMeas > 0.0) AND (fHardenerMeas > 0.0) AND (fWaterMeas > 0.0) THEN
            IF _bBoardBad THEN
                _bBoardLatch := FALSE;                                           (* 超差：清合格锁存 / Clear pass latch *)
                _bFault := TRUE;                                                 (* 锁存故障位 / Latch fault *)
                _eCause := E_DL_MdfRecipeChangeCause.eFirstBoardFail;            (* 归因：首板超差 / First board fail *)
                _eStep := E_DL_MdfRecipeChangeStep.eFault;                       (* 迁故障相 / To fault *)
            ELSE
                _bBoardLatch := TRUE;                                            (* 合格：置锁存 / Set pass latch *)
                _fResinHold := fResinRatioNew;                                   (* 合格后刷新保持槽 / Refresh resin slot *)
                _fHardHold := fHardenerPctNew;                                   (* 合格后刷新保持槽 / Refresh hardener slot *)
                _fWaterHold := fWaterPctNew;                                     (* 合格后刷新保持槽 / Refresh repellent slot *)
                _eStep := E_DL_MdfRecipeChangeStep.eReady;                       (* 迁放行量产 / To ready *)
            END_IF
        END_IF
    E_DL_MdfRecipeChangeStep.eReady:                                             (* 放行量产：等启动撤销 *)
        bReleaseRun := TRUE;                                                     (* 放行量产 / Release to production *)
        bResinValveCmd := TRUE;                                                  (* 维持胶阀开 / Keep resin valve *)
        bHardenerCmd := TRUE;                                                    (* 维持固化剂阀开 / Keep hardener *)
        bWaterCmd := TRUE;                                                       (* 维持防水剂阀开 / Keep repellent *)
        IF NOT bStart THEN
            _eStep := E_DL_MdfRecipeChangeStep.eDone;                            (* 撤销启动即完成 / To done *)
        END_IF
    E_DL_MdfRecipeChangeStep.eDone:                                              (* 完成：回空闲 *)
        IF NOT bStart THEN
            _eStep := E_DL_MdfRecipeChangeStep.eIdle;                            (* 回空闲 / Back to idle *)
        END_IF
    E_DL_MdfRecipeChangeStep.eFault:                                             (* 故障相：锁存回放，仅复位沿出 *)
        ;                                                                        (* 锁存回放（R28） / Replay from latch *)
    ELSE                                                                         (* 非法步兜底 / Illegal step *)
        _eStep := E_DL_MdfRecipeChangeStep.eFault;                               (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_MdfRecipeChangeCause.ePhaseBad;                          (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 7：保持槽出口前非有限闸（R133：非有限拒收，不搬 NaN 进出口） *)
IF (_fResinHold <> _fResinHold) OR ((_fResinHold - _fResinHold) <> (_fResinHold - _fResinHold)) THEN
    _bFault := TRUE;                                                             (* 施胶比槽非有限 / Non-finite resin slot *)
    _eCause := E_DL_MdfRecipeChangeCause.eNonFinite;                             (* 归因 / Cause *)
    _fResinHold := 0.0;                                                          (* 槽拒收写安全零点 / Reject to zero *)
END_IF
IF (_fHardHold <> _fHardHold) OR ((_fHardHold - _fHardHold) <> (_fHardHold - _fHardHold)) THEN
    _bFault := TRUE;                                                             (* 固化剂槽非有限 / Non-finite hardener slot *)
    _eCause := E_DL_MdfRecipeChangeCause.eNonFinite;                             (* 归因 / Cause *)
    _fHardHold := 0.0;                                                           (* 槽拒收写安全零点 / Reject to zero *)
END_IF
IF (_fWaterHold <> _fWaterHold) OR ((_fWaterHold - _fWaterHold) <> (_fWaterHold - _fWaterHold)) THEN
    _bFault := TRUE;                                                             (* 防水剂槽非有限 / Non-finite repellent slot *)
    _eCause := E_DL_MdfRecipeChangeCause.eNonFinite;                             (* 归因 / Cause *)
    _fWaterHold := 0.0;                                                          (* 槽拒收写安全零点 / Reject to zero *)
END_IF

(* 段 8：统一出口闸（唯一裁决点；故障时阀全关、放行禁止、配方冻结保持 R19/R22/R191） *)
IF _bFault OR (NOT bSafetyOk) OR (NOT bEnable) THEN
    bStopOldCmd := FALSE;                                                        (* 安全侧：撤销关断指令 / Safe revoke *)
    bFlushCmd := FALSE;                                                          (* 安全侧：撤销置换泵 / Safe revoke *)
    bResinValveCmd := FALSE;                                                     (* 安全侧：关胶阀 / Safe close *)
    bHardenerCmd := FALSE;                                                       (* 安全侧：关固化剂阀 / Safe close *)
    bWaterCmd := FALSE;                                                          (* 安全侧：关防水剂阀 / Safe close *)
    bSampleCmd := FALSE;                                                         (* 安全侧：撤销取样 / Safe revoke *)
    bReleaseRun := FALSE;                                                        (* 安全侧：禁止放行 / Safe revoke *)
    fResinOut := _fResinHold;                                                    (* 冻结保持上一有效施胶比 / Frozen resin *)
    fHardenerOut := _fHardHold;                                                  (* 冻结保持上一有效固化剂 / Frozen hardener *)
    fWaterOut := _fWaterHold;                                                    (* 冻结保持上一有效防水剂 / Frozen repellent *)
    bDone := FALSE;                                                              (* 完成位撤销 / Done cleared *)
    bValid := FALSE;                                                             (* 无效 / Invalid *)
ELSE
    fResinOut := _fResinHold;                                                    (* 生效施胶比 [%] / Effective resin *)
    fHardenerOut := _fHardHold;                                                  (* 生效固化剂比例 [%] / Effective hardener *)
    fWaterOut := _fWaterHold;                                                    (* 生效防水剂比例 [%] / Effective repellent *)
    bDone := (_eStep = E_DL_MdfRecipeChangeStep.eDone);                          (* 完成位由相位派生 / Done from phase *)
    bValid := TRUE;                                                              (* 有效 / Valid *)
END_IF
bFirstBoardOk := _bBoardLatch AND _bRouteDone;                                   (* 首板合格须三路已切换且取样通过 / First board passed *)

(* 段 9：步快照推进（供下拍步窗复位判据） *)
_eStepPrev := _eStep;

(* 段 10：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eStep <> E_DL_MdfRecipeChangeStep.eFault) THEN
    _eStep := E_DL_MdfRecipeChangeStep.eFault;                                   (* 补迁故障相 / Force fault *)
END_IF

(* 段 11：出口映射（R191） *)
eStep := _eStep;                                                                 (* 步出口 / Step outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
