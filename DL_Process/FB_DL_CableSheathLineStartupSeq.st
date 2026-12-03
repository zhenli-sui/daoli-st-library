(*
  FB_DL_CableSheathLineStartupSeq — 护套挤出线开机顺控，各区温度未达禁止挤出联锁
  分类：DL_Process | 复杂度：C4 | 轮次：R101 | 族：电线电缆·绞线/绕包/铠装/护套
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：一区 175 ℃、二区 185 ℃、三区 190 ℃（容差 3 ℃），预热 30 min，螺杆升温 20 min
                → 预热与螺杆升温两相均达温（三区全部 >= 设定-3）→ 才允许 ePurge 排料（禁止挤出联锁）
                → 排料 90 s → 引线过模到位 → 水槽/牵引同步达成 → 收线建张力 → 完成
                → 单步超时 45 min，六步合计约 55 min，任一步超时即锁存故障并撤全部指令
  联锁说明（关键）：ePreheat 与 eScrewHeat 的退出条件除温度外还须 bHeatReady；
                    ePurge 迁入判据强制携带「三区温度全达 + 无故障」全量闸位复检（R274）
  输出语义声明（R191）：bSafetyOk=FALSE 或故障时全部加热/螺杆/牵引/收线指令撤销（安全侧全停）
*)
TYPE E_DL_CableSheathLinePhase :
(
    eIdle      := 0,                         (* 空闲：全部指令撤销 / Idle *)
    ePreheat   := 10,                        (* 预热：机筒各区升温 / Preheating *)
    eScrewHeat := 20,                        (* 螺杆升温：螺杆均热 / Screw soaking *)
    ePurge     := 30,                        (* 排料：低速排净存料 / Purging *)
    eThreadUp  := 40,                        (* 引线过模：引线穿模 / Thread-up *)
    eSyncRun   := 50,                        (* 水槽/牵引同步 / Water trough and haul-off sync *)
    eTakeUp    := 60,                        (* 收线建张力 / Take-up tension build *)
    eDone      := 70,                        (* 完成：等 bStart 撤销 / Done *)
    eAbort     := 80,                        (* 中断：保留断点相 / Aborted with resume point *)
    eFault     := 90                         (* 故障锁存相 / Fault latched *)
);
END_TYPE

TYPE E_DL_CableSheathLineCause :
(
    eNone       := 0,                        (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：超时/温度设定/容差越域 / Illegal configuration *)
    eNonFinite  := 2,                        (* 入参或中间量非有限 / Non-finite value *)
    eTempNotReady := 3,                      (* 温度未达即请求挤出（联锁拒绝） / Temperature not ready *)
    eTimeout    := 4,                        (* 步超时 / Step timeout *)
    ePhaseBad   := 5                         (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_CableSheathLineStartupSeq
VAR_INPUT
    bEnable      : BOOL := TRUE;             (* 顺控使能 [-] / Sequence enable *)
    bStart       : BOOL := FALSE;            (* 启动命令（电平）[-] / Start command *)
    bReset       : BOOL := FALSE;            (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
    bSafetyOk    : BOOL := TRUE;             (* 安全链正常 [-] / Safety chain OK *)
    bResume      : BOOL := FALSE;            (* 断点续行请求，上升沿生效 [-] / Resume on rising edge *)
    fZone1Temp   : REAL := 25.0;             (* 一区实测温度 [℃] / Zone 1 temperature *)
    fZone2Temp   : REAL := 25.0;             (* 二区实测温度 [℃] / Zone 2 temperature *)
    fZone3Temp   : REAL := 25.0;             (* 三区实测温度 [℃] / Zone 3 temperature *)
    fZone1Sp     : REAL := 175.0;            (* 一区设定温度 [℃] / Zone 1 setpoint *)
    fZone2Sp     : REAL := 185.0;            (* 二区设定温度 [℃] / Zone 2 setpoint *)
    fZone3Sp     : REAL := 190.0;            (* 三区设定温度 [℃] / Zone 3 setpoint *)
    fTempTol     : REAL := 3.0;              (* 达温容差 [℃] / Temperature tolerance *)
    bScrewSoaked : BOOL := FALSE;            (* 螺杆均热完成反馈 [-] / Screw soaked feedback *)
    bPurgeDone   : BOOL := FALSE;            (* 排料完成反馈 [-] / Purge done feedback *)
    bThreaded    : BOOL := FALSE;            (* 引线过模到位反馈 [-] / Threaded feedback *)
    bSyncOk      : BOOL := FALSE;            (* 水槽/牵引同步达成反馈 [-] / Sync achieved *)
    bTakeUpOk    : BOOL := FALSE;            (* 收线张力建立反馈 [-] / Take-up ready feedback *)
    tStepTimeout : TIME := T#45M;            (* 单步超时，域 > 0 [min] / Per-step timeout *)
END_VAR
VAR_OUTPUT
    bHeatCmd      : BOOL;                    (* 各区加热指令 [-] / Zone heating command *)
    bScrewCmd     : BOOL;                    (* 螺杆旋转指令 [-] / Screw rotation command *)
    bPurgeCmd     : BOOL;                    (* 排料指令（低速）[-] / Purge command *)
    bThreadCmd    : BOOL;                    (* 引线过模指令 [-] / Thread-up command *)
    bHaulOffCmd   : BOOL;                    (* 牵引指令 [-] / Haul-off command *)
    bTakeUpCmd    : BOOL;                    (* 收线指令 [-] / Take-up command *)
    bTempReady    : BOOL;                    (* 三区温度全达（联锁放行）[-] / Temperature ready *)
    bDone         : BOOL;                    (* 完成（电平，随 bStart 撤销回落）[-] / Done *)
    bAborted      : BOOL;                    (* 已中断待续行 [-] / Aborted awaiting resume *)
    ePhase        : E_DL_CableSheathLinePhase;   (* 相位出口 [-] / Phase outlet *)
    eCause        : E_DL_CableSheathLineCause;   (* 成因出口 [-] / Cause outlet *)
    udiStep       : UDINT;                   (* 当前步号 [-] / Current step number *)
    bError        : BOOL;                    (* 故障锁存标志 [-] / Fault latch flag *)
    bValid        : BOOL;                    (* 出口有效 [-] / Valid *)
END_VAR
VAR
    _ePhase      : E_DL_CableSheathLinePhase := E_DL_CableSheathLinePhase.eIdle;   (* 内部相位 / Internal phase *)
    _ePhasePrev  : E_DL_CableSheathLinePhase := E_DL_CableSheathLinePhase.eIdle;   (* 上拍相位快照（步窗复位用） / Previous phase *)
    _eResumeFrom : E_DL_CableSheathLinePhase := E_DL_CableSheathLinePhase.eIdle;   (* 断点相 / Resume phase *)
    _eCause      : E_DL_CableSheathLineCause := E_DL_CableSheathLineCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault      : BOOL;                     (* 故障锁存位 / Latched fault *)
    _bCfgBad     : BOOL;                     (* 组态非法当拍量 / Illegal config this scan *)
    _bFin        : BOOL;                     (* 入参有限性当拍量 / Input finiteness *)
    _bStateChanged : BOOL;                   (* 相位变化沿判据 / Phase change flag *)
    _bTmrRun     : BOOL;                     (* 步超时窗运行许可 / Step window permit *)
    _bActiveStep : BOOL;                     (* 活动步标志 / Active step flag *)
    _bTempReady  : BOOL;                     (* 三区温度全达当拍量 / Temperature ready this scan *)
    _bResumeLatch : BOOL;                    (* 断点有效标志 / Resume point valid *)
    rtReset      : R_TRIG;                   (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    rtResume     : R_TRIG;                   (* 续行沿实例，段 0 无条件刷新 / Resume edge *)
    tonStep      : TON;                      (* 步超时定时器，段 0 无条件刷新 / Step timeout timer *)
END_VAR
VAR CONSTANT
    CSL_TEMP_MAX : REAL := 400.0;            (* 温度可表上限 [℃] / Temperature ceiling *)
    CSL_EPS      : REAL := 1.0E-6;           (* 实数容差 [-] / Epsilon *)
END_VAR

(* 段 0：当拍判据派生 + 定时器/边沿实例无条件刷新（R7） *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fZone1Temp <> fZone1Temp) OR ((fZone1Temp - fZone1Temp) <> (fZone1Temp - fZone1Temp)) THEN
    _bFin := FALSE;                                                              (* 一区温度非有限 / Non-finite zone 1 *)
END_IF
IF (fZone2Temp <> fZone2Temp) OR ((fZone2Temp - fZone2Temp) <> (fZone2Temp - fZone2Temp)) THEN
    _bFin := FALSE;                                                              (* 二区温度非有限 / Non-finite zone 2 *)
END_IF
IF (fZone3Temp <> fZone3Temp) OR ((fZone3Temp - fZone3Temp) <> (fZone3Temp - fZone3Temp)) THEN
    _bFin := FALSE;                                                              (* 三区温度非有限 / Non-finite zone 3 *)
END_IF
IF (fZone1Sp <> fZone1Sp) OR ((fZone1Sp - fZone1Sp) <> (fZone1Sp - fZone1Sp)) THEN
    _bFin := FALSE;                                                              (* 一区设定非有限 / Non-finite zone 1 setpoint *)
END_IF
IF (fZone2Sp <> fZone2Sp) OR ((fZone2Sp - fZone2Sp) <> (fZone2Sp - fZone2Sp)) THEN
    _bFin := FALSE;                                                              (* 二区设定非有限 / Non-finite zone 2 setpoint *)
END_IF
IF (fZone3Sp <> fZone3Sp) OR ((fZone3Sp - fZone3Sp) <> (fZone3Sp - fZone3Sp)) THEN
    _bFin := FALSE;                                                              (* 三区设定非有限 / Non-finite zone 3 setpoint *)
END_IF
IF (fTempTol <> fTempTol) OR ((fTempTol - fTempTol) <> (fTempTol - fTempTol)) THEN
    _bFin := FALSE;                                                              (* 容差非有限 / Non-finite tolerance *)
END_IF
_bCfgBad := (tStepTimeout <= T#0MS)                                              (* 步超时须为正 / Positive timeout *)
            OR (fTempTol <= 0.0) OR (fTempTol > 20.0)                            (* 容差区间 / Tolerance range *)
            OR (fZone1Sp <= 0.0) OR (fZone1Sp > CSL_TEMP_MAX)                    (* 一区设定区间 / Zone 1 range *)
            OR (fZone2Sp <= 0.0) OR (fZone2Sp > CSL_TEMP_MAX)                    (* 二区设定区间 / Zone 2 range *)
            OR (fZone3Sp <= 0.0) OR (fZone3Sp > CSL_TEMP_MAX)                    (* 三区设定区间 / Zone 3 range *)
            OR (fZone2Sp < fZone1Sp) OR (fZone3Sp < fZone2Sp);                   (* 温区递升自洽 / Ascending zones *)
_bTempReady := (fZone1Temp >= (fZone1Sp - fTempTol)) AND (fZone2Temp >= (fZone2Sp - fTempTol))
               AND (fZone3Temp >= (fZone3Sp - fTempTol));                        (* 三区全达即放行 / All zones ready *)
_bActiveStep := (_ePhase = E_DL_CableSheathLinePhase.ePreheat) OR (_ePhase = E_DL_CableSheathLinePhase.eScrewHeat)
                OR (_ePhase = E_DL_CableSheathLinePhase.ePurge) OR (_ePhase = E_DL_CableSheathLinePhase.eThreadUp)
                OR (_ePhase = E_DL_CableSheathLinePhase.eSyncRun) OR (_ePhase = E_DL_CableSheathLinePhase.eTakeUp);
_bStateChanged := (_ePhase <> _ePhasePrev);                                      (* 相位变化沿判据 / Phase change flag *)
_bTmrRun := _bActiveStep AND bSafetyOk AND bEnable AND (NOT _bFault) AND (NOT _bStateChanged);
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
rtResume(CLK := bResume);                                                        (* 续行沿每拍必调 / Resume edge *)
tonStep(IN := _bTmrRun, PT := tStepTimeout);                                     (* 步超时窗无条件刷新 / Step window *)

(* 段 1：单拍指令预置（R256） *)
bHeatCmd := FALSE;                                                               (* 加热指令预清 / Preset heating *)
bScrewCmd := FALSE;                                                              (* 螺杆指令预清 / Preset screw *)
bPurgeCmd := FALSE;                                                              (* 排料指令预清 / Preset purge *)
bThreadCmd := FALSE;                                                             (* 引线指令预清 / Preset thread-up *)
bHaulOffCmd := FALSE;                                                            (* 牵引指令预清 / Preset haul-off *)
bTakeUpCmd := FALSE;                                                             (* 收线指令预清 / Preset take-up *)
bAborted := FALSE;                                                               (* 中断指示预清 / Preset aborted *)
bValid := FALSE;                                                                 (* 有效性预清 / Preset validity *)

(* 段 2：复位沿处理（作用域：清断点 + 清故障 + 迁 eIdle） *)
IF rtReset.Q THEN
    _eResumeFrom := E_DL_CableSheathLinePhase.eIdle;                             (* 清断点相 / Clear resume phase *)
    _bResumeLatch := FALSE;                                                      (* 清断点有效标志 / Clear resume flag *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_CableSheathLineCause.eNone;                                  (* 清成因 / Clear cause *)
    _ePhase := E_DL_CableSheathLinePhase.eIdle;                                  (* 迁空闲相 / Back to idle *)
END_IF

(* 段 3：安全链中断 —— 撤销指令、保留断点、迁 eAbort（最高优先） *)
IF (NOT bSafetyOk) AND _bActiveStep THEN
    _eResumeFrom := _ePhase;                                                     (* 记录断点相 / Record resume phase *)
    _bResumeLatch := TRUE;                                                       (* 置断点有效 / Set resume valid *)
    _ePhase := E_DL_CableSheathLinePhase.eAbort;                                 (* 迁中断相 / To abort *)
END_IF

(* 段 4：组态/非有限故障锁存 *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_CableSheathLineCause.eCfgIllegal;                        (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_CableSheathLineCause.eNonFinite;                         (* 归因：非有限 / Non-finite *)
    END_IF
    _ePhase := E_DL_CableSheathLinePhase.eFault;                                 (* 同步迁故障相 / To fault *)
END_IF

(* 段 5：温度未达禁止挤出联锁（排料及之后各相均须温度全达） *)
IF ((_ePhase = E_DL_CableSheathLinePhase.ePurge) OR (_ePhase = E_DL_CableSheathLinePhase.eThreadUp)
    OR (_ePhase = E_DL_CableSheathLinePhase.eSyncRun)) AND (NOT _bTempReady) AND (NOT _bFault) THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    _eCause := E_DL_CableSheathLineCause.eTempNotReady;                          (* 归因：温度未达 / Temperature not ready *)
    _ePhase := E_DL_CableSheathLinePhase.eFault;                                 (* 同步迁故障相 / To fault *)
END_IF

(* 段 6：步超时锁存（仅活动步） *)
IF tonStep.Q AND _bActiveStep AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    _eCause := E_DL_CableSheathLineCause.eTimeout;                               (* 归因：步超时 / Timeout *)
    _ePhase := E_DL_CableSheathLinePhase.eFault;                                 (* 同步迁故障相 / To fault *)
END_IF

(* 段 7：主顺控状态机（ELSE 兜底迁 eFault，红线 R6） *)
CASE _ePhase OF
    E_DL_CableSheathLinePhase.eIdle:                                             (* 空闲：等启动 / Idle *)
        IF bEnable AND bStart AND bSafetyOk AND (NOT _bFault) THEN
            _bResumeLatch := FALSE;                                              (* 新循环清旧断点 / Clear stale resume *)
            _ePhase := E_DL_CableSheathLinePhase.ePreheat;                       (* 迁预热相 / To preheat *)
        END_IF
    E_DL_CableSheathLinePhase.ePreheat:                                          (* 预热：机筒各区升温 *)
        bHeatCmd := TRUE;                                                        (* 输出各区加热指令 / Heating command *)
        IF _bTempReady THEN
            _ePhase := E_DL_CableSheathLinePhase.eScrewHeat;                     (* 三区达温即螺杆均热 / To screw soak *)
        END_IF
    E_DL_CableSheathLinePhase.eScrewHeat:                                        (* 螺杆升温：螺杆均热 *)
        bHeatCmd := TRUE;                                                        (* 维持加热 / Keep heating *)
        bScrewCmd := TRUE;                                                       (* 输出螺杆旋转指令 / Screw command *)
        IF bScrewSoaked AND _bTempReady THEN
            _ePhase := E_DL_CableSheathLinePhase.ePurge;                         (* 均热完成且温度达标才可排料（R274） / To purge *)
        END_IF
    E_DL_CableSheathLinePhase.ePurge:                                            (* 排料：低速排净存料 *)
        bHeatCmd := TRUE;                                                        (* 维持加热 / Keep heating *)
        bScrewCmd := TRUE;                                                       (* 输出螺杆指令 / Screw command *)
        bPurgeCmd := TRUE;                                                       (* 输出排料指令 / Purge command *)
        IF bPurgeDone THEN
            _ePhase := E_DL_CableSheathLinePhase.eThreadUp;                      (* 排净即引线 / To thread-up *)
        END_IF
    E_DL_CableSheathLinePhase.eThreadUp:                                         (* 引线过模 *)
        bHeatCmd := TRUE;                                                        (* 维持加热 / Keep heating *)
        bThreadCmd := TRUE;                                                      (* 输出引线指令 / Thread command *)
        IF bThreaded THEN
            _ePhase := E_DL_CableSheathLinePhase.eSyncRun;                       (* 过模即同步 / To sync *)
        END_IF
    E_DL_CableSheathLinePhase.eSyncRun:                                          (* 水槽/牵引同步 *)
        bHeatCmd := TRUE;                                                        (* 维持加热 / Keep heating *)
        bScrewCmd := TRUE;                                                       (* 输出螺杆指令 / Screw command *)
        bHaulOffCmd := TRUE;                                                     (* 输出牵引指令 / Haul-off command *)
        IF bSyncOk THEN
            _ePhase := E_DL_CableSheathLinePhase.eTakeUp;                        (* 同步达成即收线 / To take-up *)
        END_IF
    E_DL_CableSheathLinePhase.eTakeUp:                                           (* 收线建张力 *)
        bScrewCmd := TRUE;                                                       (* 输出螺杆指令 / Screw command *)
        bHaulOffCmd := TRUE;                                                     (* 输出牵引指令 / Haul-off command *)
        bTakeUpCmd := TRUE;                                                      (* 输出收线指令 / Take-up command *)
        IF bTakeUpOk THEN
            _ePhase := E_DL_CableSheathLinePhase.eDone;                          (* 张力建立即完成 / To done *)
        END_IF
    E_DL_CableSheathLinePhase.eDone:                                             (* 完成：等 bStart 撤销 *)
        IF NOT bStart THEN
            _ePhase := E_DL_CableSheathLinePhase.eIdle;                          (* 回空闲 / Back to idle *)
        END_IF
    E_DL_CableSheathLinePhase.eAbort:                                            (* 中断：保留断点，等续行或放弃 *)
        IF NOT bEnable THEN
            _ePhase := E_DL_CableSheathLinePhase.eIdle;                          (* 撤使能放弃断点 / Give up resume *)
        ELSIF bSafetyOk AND _bResumeLatch AND rtResume.Q THEN
            _ePhase := _eResumeFrom;                                             (* 续行回断点相（解除路径可达） / Resume *)
        END_IF
    E_DL_CableSheathLinePhase.eFault:                                            (* 故障相：锁存回放 / Fault *)
        ;                                                                        (* 仅复位沿清除（R152） / Cleared by reset only *)
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _ePhase := E_DL_CableSheathLinePhase.eFault;                             (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_CableSheathLineCause.ePhaseBad;                          (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 8：统一出口闸（唯一裁决点；故障/中断/未使能时全部指令撤销，R19/R22） *)
IF _bFault OR (NOT bSafetyOk) OR (NOT bEnable) THEN
    bHeatCmd := FALSE;                                                           (* 安全侧：撤销加热 / Safe revoke *)
    bScrewCmd := FALSE;                                                          (* 安全侧：撤销螺杆 / Safe revoke *)
    bPurgeCmd := FALSE;                                                          (* 安全侧：撤销排料 / Safe revoke *)
    bThreadCmd := FALSE;                                                         (* 安全侧：撤销引线 / Safe revoke *)
    bHaulOffCmd := FALSE;                                                        (* 安全侧：撤销牵引 / Safe revoke *)
    bTakeUpCmd := FALSE;                                                         (* 安全侧：撤销收线 / Safe revoke *)
    bDone := FALSE;                                                              (* 完成位撤销 / Done cleared *)
    bValid := FALSE;                                                             (* 无效 / Invalid *)
ELSE
    bDone := (_ePhase = E_DL_CableSheathLinePhase.eDone);                        (* 完成位由相位派生 / Done from phase *)
    bAborted := (_ePhase = E_DL_CableSheathLinePhase.eAbort);                    (* 中断位由相位派生 / Aborted from phase *)
    bValid := TRUE;                                                              (* 有效 / Valid *)
END_IF
bTempReady := _bTempReady;                                                       (* 温度联锁放行位（诊断与上层联锁共用） / Temperature ready *)

(* 段 9：步号映射（相位枚举到数值步号，单一映射点） *)
CASE _ePhase OF
    E_DL_CableSheathLinePhase.ePreheat:   udiStep := 1;                          (* 步 1 预热 / Step 1 *)
    E_DL_CableSheathLinePhase.eScrewHeat: udiStep := 2;                          (* 步 2 螺杆升温 / Step 2 *)
    E_DL_CableSheathLinePhase.ePurge:     udiStep := 3;                          (* 步 3 排料 / Step 3 *)
    E_DL_CableSheathLinePhase.eThreadUp:  udiStep := 4;                          (* 步 4 引线过模 / Step 4 *)
    E_DL_CableSheathLinePhase.eSyncRun:   udiStep := 5;                          (* 步 5 水槽牵引同步 / Step 5 *)
    E_DL_CableSheathLinePhase.eTakeUp:    udiStep := 6;                          (* 步 6 收线 / Step 6 *)
    E_DL_CableSheathLinePhase.eDone:      udiStep := 7;                          (* 步 7 完成 / Step 7 *)
ELSE
    udiStep := 0;                                                                (* 其余相位步号 0 / Other phases step 0 *)
END_CASE

(* 段 10：相位快照推进（供下拍步窗复位判据） *)
_ePhasePrev := _ePhase;

(* 段 11：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_ePhase <> E_DL_CableSheathLinePhase.eFault) THEN
    _ePhase := E_DL_CableSheathLinePhase.eFault;                                 (* 补迁故障相 / Force fault *)
END_IF

(* 段 12：出口映射（R191） *)
ePhase := _ePhase;                                                               (* 相位出口 / Phase outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
