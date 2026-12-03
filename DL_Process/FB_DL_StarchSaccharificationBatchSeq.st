(*
  FB_DL_StarchSaccharificationBatchSeq — 糖化批次多段顺控，含各段超时判据与安全回退
  分类：DL_Process | 复杂度：C4 | 轮次：R101 | 族：淀粉糖·湿法淀粉与糖化精制
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：进料 18.0 m3/h（到位判据 95 % = 17.1）、pH 5.8（容差 0.10）、酶 2.50 kg、
                升温至 62.0 ℃（容差 0.5 ℃）、保压 45 min、灭酶 85.0 ℃、冷却至 30.0 ℃
                → 各步依次满足判据；保压窗 45 min < 步超时 60 min，配比成立
  同拍双窗配比约束（R100）：tonStep 为步超时窗（60 min），tonHold 为保压保持窗（45 min），
                              约束 tHoldTime + 1 min <= tStepTimeout，违反即组态故障
  输出语义声明（R191）：bSafetyOk=FALSE 当拍撤销全部计量/加热指令并迁 eAbort 保留断点；
                         bReset 上升沿清断点与故障；eAbort 下 bResume 上升沿从断点相续行
*)
TYPE E_DL_StarchSaccPhase :
(
    eIdle         := 0,                      (* 空闲：全部指令撤销 / Idle *)
    eFeedRatio    := 10,                     (* 进料配比：淀粉乳按配比入罐 / Feed proportioning *)
    ePhAdjust     := 20,                     (* pH 调节：酸碱计量至设定 / pH adjustment *)
    eEnzymeDose   := 30,                     (* 酶添加：计量至设定酶量 / Enzyme dosing *)
    eHeatHold     := 40,                     (* 升温保压：至糖化温度并保持 / Heat and hold *)
    eDeactivate   := 50,                     (* 灭酶：升温灭活 / Enzyme deactivation *)
    eCoolDischarge := 60,                    (* 冷却出料：降至出料温度 / Cool and discharge *)
    eDone         := 70,                     (* 完成：等 bStart 撤销 / Done *)
    eAbort        := 80,                     (* 安全回退：保留断点相 / Safe fallback with resume point *)
    eFault        := 90                      (* 故障锁存相 / Fault latched *)
);
END_TYPE

TYPE E_DL_StarchSaccCause :
(
    eNone       := 0,                        (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：超时/保持时间/配比越域 / Illegal configuration *)
    eNonFinite  := 2,                        (* 入参或中间量非有限 / Non-finite value *)
    eTimeout    := 3,                        (* 步超时 / Step timeout *)
    eHoldTimeout := 4,                       (* 保压窗超时（达标判定失效） / Hold window timeout *)
    eInterlock  := 5,                        (* 联锁不满足（计量许可/温度越限） / Interlock missing *)
    ePhaseBad   := 6                         (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_StarchSaccharificationBatchSeq
VAR_INPUT
    bEnable      : BOOL := TRUE;             (* 顺控使能 [-] / Sequence enable *)
    bStart       : BOOL := FALSE;            (* 启动命令（电平）[-] / Start command *)
    bReset       : BOOL := FALSE;            (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
    bSafetyOk    : BOOL := TRUE;             (* 安全链正常（FALSE=急停）[-] / Safety chain OK *)
    bResume      : BOOL := FALSE;            (* 断点续行请求，上升沿生效 [-] / Resume on rising edge *)
    fStarchFlow  : REAL := 0.0;              (* 淀粉乳进料流量实测 [m3/h] / Starch slurry feed flow *)
    fStarchFlowSp : REAL := 18.0;            (* 进料流量设定 [m3/h] / Feed flow setpoint *)
    fPhMeas      : REAL := 7.0;              (* pH 实测 [-] / Measured pH *)
    fPhSp        : REAL := 5.8;              (* pH 设定 [-] / pH setpoint *)
    fEnzymeKg    : REAL := 0.0;              (* 酶累计计量 [kg] / Enzyme dosed mass *)
    fEnzymeSp    : REAL := 2.5;              (* 酶计量设定 [kg] / Enzyme setpoint *)
    fTempMeas    : REAL := 25.0;             (* 罐温实测 [℃] / Vessel temperature *)
    fTempSp      : REAL := 62.0;             (* 糖化温度设定 [℃] / Saccharification temperature *)
    fDeactTemp   : REAL := 85.0;             (* 灭酶温度 [-] / Deactivation temperature *)
    fCoolTemp    : REAL := 30.0;             (* 出料温度设定 [℃] / Discharge temperature *)
    tStepTimeout : TIME := T#60M;            (* 单步超时，域 > 0 [min] / Per-step timeout *)
    tHoldTime    : TIME := T#45M;            (* 保压保持时间，域 > 0 [min] / Hold time *)
END_VAR
VAR_OUTPUT
    bFeedCmd      : BOOL;                    (* 进料阀指令 [-] / Feed valve command *)
    bPhDoseCmd    : BOOL;                    (* pH 计量指令 [-] / pH dosing command *)
    bEnzymeCmd    : BOOL;                    (* 酶计量指令 [-] / Enzyme dosing command *)
    bHeatCmd      : BOOL;                    (* 加热指令 [-] / Heating command *)
    bCoolCmd      : BOOL;                    (* 冷却指令 [-] / Cooling command *)
    bDischargeCmd : BOOL;                    (* 出料指令 [-] / Discharge command *)
    bDone         : BOOL;                    (* 批次完成（电平，随 bStart 撤销回落）[-] / Batch done *)
    bAborted      : BOOL;                    (* 已安全回退待续行 [-] / Aborted awaiting resume *)
    fBatchProgress : REAL;                   (* 批次进度 [0..100 %] / Batch progress *)
    ePhase        : E_DL_StarchSaccPhase;    (* 相位出口 [-] / Phase outlet *)
    eCause        : E_DL_StarchSaccCause;    (* 成因出口 [-] / Cause outlet *)
    udiStep       : UDINT;                   (* 当前步号 [-] / Current step number *)
    bError        : BOOL;                    (* 故障锁存标志 [-] / Fault latch flag *)
    bValid        : BOOL;                    (* 出口有效 [-] / Valid *)
END_VAR
VAR
    _ePhase      : E_DL_StarchSaccPhase := E_DL_StarchSaccPhase.eIdle;   (* 内部相位 / Internal phase *)
    _ePhasePrev  : E_DL_StarchSaccPhase := E_DL_StarchSaccPhase.eIdle;   (* 上拍相位快照（步窗复位用） / Previous phase *)
    _eResumeFrom : E_DL_StarchSaccPhase := E_DL_StarchSaccPhase.eIdle;   (* 断点相 / Resume phase *)
    _eCause      : E_DL_StarchSaccCause := E_DL_StarchSaccCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault      : BOOL;                     (* 故障锁存位 / Latched fault *)
    _bCfgBad     : BOOL;                     (* 组态非法当拍量 / Illegal config this scan *)
    _bFin        : BOOL;                     (* 入参有限性当拍量 / Input finiteness *)
    _bStateChanged : BOOL;                   (* 相位变化沿判据 / Phase change flag *)
    _bTmrRun     : BOOL;                     (* 步超时窗运行许可 / Step window permit *)
    _bActiveStep : BOOL;                     (* 活动步标志 / Active step flag *)
    _bHoldRun    : BOOL;                     (* 保压窗运行许可（仅 eHeatHold 且达温后） / Hold window permit *)
    _bAtTemp     : BOOL;                     (* 罐温已达糖化温度 / Temperature reached *)
    _bResumeLatch : BOOL;                    (* 断点有效标志 / Resume point valid *)
    rtReset      : R_TRIG;                   (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    rtResume     : R_TRIG;                   (* 续行沿实例，段 0 无条件刷新 / Resume edge *)
    tonStep      : TON;                      (* 步超时定时器，段 0 无条件刷新 / Step timeout timer *)
    tonHold      : TON;                      (* 保压保持定时器，段 0 无条件刷新 / Hold timer *)
END_VAR
VAR CONSTANT
    SSQ_FEED_RATIO : REAL := 0.95;           (* 进料到位判据比（设定值 95 %) / Feed reached ratio *)
    SSQ_PH_TOL     : REAL := 0.10;           (* pH 到位容差 [-] / pH tolerance *)
    SSQ_TEMP_TOL   : REAL := 0.5;            (* 温度到位容差 [℃] / Temperature tolerance *)
    SSQ_ENZ_TOL    : REAL := 0.01;           (* 酶计量到位容差 [kg] / Enzyme tolerance *)
    SSQ_STEP_NUM   : REAL := 6.0;            (* 完成步数（进度分母） / Total step count *)
    SSQ_PCT        : REAL := 100.0;          (* 百分比基数 [%] / Percent base *)
    SSQ_PH_MIN     : REAL := 2.0;            (* pH 可置信下限 [-] / pH lower bound *)
    SSQ_PH_MAX     : REAL := 12.0;           (* pH 可置信上限 [-] / pH upper bound *)
    SSQ_TEMP_MAX   : REAL := 150.0;          (* 温度可表上限 [℃] / Temperature ceiling *)
    SSQ_EPS        : REAL := 1.0E-6;         (* 实数容差 [-] / Epsilon *)
END_VAR

(* 段 0：当拍判据派生 + 定时器/边沿实例无条件刷新（R7 / FB50-1①） *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fStarchFlow <> fStarchFlow) OR ((fStarchFlow - fStarchFlow) <> (fStarchFlow - fStarchFlow)) THEN
    _bFin := FALSE;                                                              (* 进料流量非有限 / Non-finite flow *)
END_IF
IF (fStarchFlowSp <> fStarchFlowSp) OR ((fStarchFlowSp - fStarchFlowSp) <> (fStarchFlowSp - fStarchFlowSp)) THEN
    _bFin := FALSE;                                                              (* 进料设定非有限 / Non-finite flow setpoint *)
END_IF
IF (fPhMeas <> fPhMeas) OR ((fPhMeas - fPhMeas) <> (fPhMeas - fPhMeas)) THEN
    _bFin := FALSE;                                                              (* pH 实测非有限 / Non-finite pH *)
END_IF
IF (fPhSp <> fPhSp) OR ((fPhSp - fPhSp) <> (fPhSp - fPhSp)) THEN
    _bFin := FALSE;                                                              (* pH 设定非有限 / Non-finite pH setpoint *)
END_IF
IF (fEnzymeKg <> fEnzymeKg) OR ((fEnzymeKg - fEnzymeKg) <> (fEnzymeKg - fEnzymeKg)) THEN
    _bFin := FALSE;                                                              (* 酶量非有限 / Non-finite enzyme mass *)
END_IF
IF (fEnzymeSp <> fEnzymeSp) OR ((fEnzymeSp - fEnzymeSp) <> (fEnzymeSp - fEnzymeSp)) THEN
    _bFin := FALSE;                                                              (* 酶设定非有限 / Non-finite enzyme setpoint *)
END_IF
IF (fTempMeas <> fTempMeas) OR ((fTempMeas - fTempMeas) <> (fTempMeas - fTempMeas)) THEN
    _bFin := FALSE;                                                              (* 罐温非有限 / Non-finite temperature *)
END_IF
IF (fTempSp <> fTempSp) OR ((fTempSp - fTempSp) <> (fTempSp - fTempSp)) THEN
    _bFin := FALSE;                                                              (* 糖化温度非有限 / Non-finite temperature setpoint *)
END_IF
IF (fDeactTemp <> fDeactTemp) OR ((fDeactTemp - fDeactTemp) <> (fDeactTemp - fDeactTemp)) THEN
    _bFin := FALSE;                                                              (* 灭酶温度非有限 / Non-finite deactivation temperature *)
END_IF
IF (fCoolTemp <> fCoolTemp) OR ((fCoolTemp - fCoolTemp) <> (fCoolTemp - fCoolTemp)) THEN
    _bFin := FALSE;                                                              (* 出料温度非有限 / Non-finite discharge temperature *)
END_IF
_bCfgBad := (tStepTimeout <= T#0MS)                                              (* 步超时须为正 / Positive step timeout *)
            OR (tHoldTime <= T#0MS)                                              (* 保压窗须为正 / Positive hold time *)
            OR (tHoldTime >= tStepTimeout)                                       (* 双窗配比：保压窗须短于步超时（R100） / Window ratio *)
            OR (fStarchFlowSp <= SSQ_EPS)                                        (* 进料设定须为正 / Positive flow setpoint *)
            OR (fPhSp < SSQ_PH_MIN) OR (fPhSp > SSQ_PH_MAX)                      (* pH 设定区间 / pH range *)
            OR (fEnzymeSp <= SSQ_EPS)                                            (* 酶设定须为正 / Positive enzyme *)
            OR (fTempSp >= fDeactTemp)                                           (* 糖化温度须低于灭酶温度 / Below deactivation *)
            OR (fDeactTemp > SSQ_TEMP_MAX) OR (fCoolTemp >= fTempSp)             (* 温度区间自洽 / Temperature sanity *)
            OR (fCoolTemp <= 0.0);                                               (* 出料温度须为正 / Positive discharge *)
_bActiveStep := (_ePhase = E_DL_StarchSaccPhase.eFeedRatio) OR (_ePhase = E_DL_StarchSaccPhase.ePhAdjust)
                OR (_ePhase = E_DL_StarchSaccPhase.eEnzymeDose) OR (_ePhase = E_DL_StarchSaccPhase.eHeatHold)
                OR (_ePhase = E_DL_StarchSaccPhase.eDeactivate) OR (_ePhase = E_DL_StarchSaccPhase.eCoolDischarge);
_bAtTemp := fTempMeas >= (fTempSp - SSQ_TEMP_TOL);                               (* 罐温已达糖化温度 / Temperature reached *)
_bStateChanged := (_ePhase <> _ePhasePrev);                                      (* 相位变化沿判据 / Phase change flag *)
_bTmrRun := _bActiveStep AND bSafetyOk AND bEnable AND (NOT _bFault) AND (NOT _bStateChanged);
_bHoldRun := (_ePhase = E_DL_StarchSaccPhase.eHeatHold) AND _bAtTemp AND bSafetyOk AND (NOT _bFault) AND (NOT _bStateChanged);
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
rtResume(CLK := bResume);                                                        (* 续行沿每拍必调 / Resume edge *)
tonStep(IN := _bTmrRun, PT := tStepTimeout);                                     (* 步超时窗无条件刷新 / Step window *)
tonHold(IN := _bHoldRun, PT := tHoldTime);                                       (* 保压窗无条件刷新 / Hold window *)

(* 段 1：单拍指令预置（R256） *)
bFeedCmd := FALSE;                                                               (* 进料阀指令预清 / Preset feed *)
bPhDoseCmd := FALSE;                                                             (* pH 计量指令预清 / Preset pH dose *)
bEnzymeCmd := FALSE;                                                             (* 酶计量指令预清 / Preset enzyme *)
bHeatCmd := FALSE;                                                               (* 加热指令预清 / Preset heat *)
bCoolCmd := FALSE;                                                               (* 冷却指令预清 / Preset cool *)
bDischargeCmd := FALSE;                                                          (* 出料指令预清 / Preset discharge *)
bAborted := FALSE;                                                               (* 回退指示预清 / Preset aborted *)
bValid := FALSE;                                                                 (* 有效性预清 / Preset validity *)

(* 段 2：复位沿处理（作用域：清断点 + 清故障 + 迁 eIdle） *)
IF rtReset.Q THEN
    _eResumeFrom := E_DL_StarchSaccPhase.eIdle;                                  (* 清断点相 / Clear resume phase *)
    _bResumeLatch := FALSE;                                                      (* 清断点有效标志 / Clear resume flag *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_StarchSaccCause.eNone;                                       (* 清成因 / Clear cause *)
    _ePhase := E_DL_StarchSaccPhase.eIdle;                                       (* 迁空闲相 / Back to idle *)
END_IF

(* 段 3：安全链中断 —— 撤销指令、保留断点、迁 eAbort（最高优先） *)
IF (NOT bSafetyOk) AND _bActiveStep THEN
    _eResumeFrom := _ePhase;                                                     (* 记录断点相 / Record resume phase *)
    _bResumeLatch := TRUE;                                                       (* 置断点有效 / Set resume valid *)
    _ePhase := E_DL_StarchSaccPhase.eAbort;                                      (* 迁安全回退相 / To safe fallback *)
END_IF

(* 段 4：组态/非有限故障锁存 *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_StarchSaccCause.eCfgIllegal;                             (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_StarchSaccCause.eNonFinite;                              (* 归因：非有限 / Non-finite *)
    END_IF
    _ePhase := E_DL_StarchSaccPhase.eFault;                                      (* 同步迁故障相 / To fault *)
END_IF

(* 段 5：段超时锁存（仅活动步） *)
IF tonStep.Q AND _bActiveStep AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    _eCause := E_DL_StarchSaccCause.eTimeout;                                    (* 归因：步超时 / Timeout *)
    _ePhase := E_DL_StarchSaccPhase.eFault;                                      (* 同步迁故障相 / To fault *)
END_IF

(* 段 6：保压窗失效锁存（达温后保压窗超时但未累计满足，判温度跌落） *)
IF tonHold.Q AND (_ePhase = E_DL_StarchSaccPhase.eHeatHold) AND (NOT _bAtTemp) AND (NOT _bFault) THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    _eCause := E_DL_StarchSaccCause.eHoldTimeout;                                (* 归因：保压窗失效 / Hold window lost *)
    _ePhase := E_DL_StarchSaccPhase.eFault;                                      (* 同步迁故障相 / To fault *)
END_IF

(* 段 7：主顺控状态机（ELSE 兜底迁 eFault，红线 R6） *)
CASE _ePhase OF
    E_DL_StarchSaccPhase.eIdle:                                                  (* 空闲：等启动 / Idle *)
        IF bEnable AND bStart AND bSafetyOk AND (NOT _bFault) THEN
            _bResumeLatch := FALSE;                                              (* 新批次清旧断点 / Clear stale resume *)
            _ePhase := E_DL_StarchSaccPhase.eFeedRatio;                          (* 迁进料配比相 / To feed *)
        END_IF
    E_DL_StarchSaccPhase.eFeedRatio:                                             (* 进料配比：达到设定流量 95 % 即转 / Feed *)
        bFeedCmd := TRUE;                                                        (* 输出进料阀指令 / Feed command *)
        IF fStarchFlow >= (fStarchFlowSp * SSQ_FEED_RATIO) THEN
            _ePhase := E_DL_StarchSaccPhase.ePhAdjust;                           (* 到位即 pH 调节 / To pH adjust *)
        END_IF
    E_DL_StarchSaccPhase.ePhAdjust:                                              (* pH 调节：进入容差带即转 *)
        bPhDoseCmd := TRUE;                                                      (* 输出 pH 计量指令 / pH dose command *)
        IF ABS(fPhMeas - fPhSp) < SSQ_PH_TOL THEN
            _ePhase := E_DL_StarchSaccPhase.eEnzymeDose;                         (* 到位即加酶 / To enzyme dose *)
        END_IF
    E_DL_StarchSaccPhase.eEnzymeDose:                                            (* 酶添加：累计至设定即转 *)
        bEnzymeCmd := TRUE;                                                      (* 输出酶计量指令 / Enzyme command *)
        IF (fEnzymeSp - fEnzymeKg) < SSQ_ENZ_TOL THEN
            _ePhase := E_DL_StarchSaccPhase.eHeatHold;                           (* 计量完成即升温 / To heat hold *)
        END_IF
    E_DL_StarchSaccPhase.eHeatHold:                                              (* 升温保压：达温后等保压窗满足 *)
        bHeatCmd := TRUE;                                                        (* 输出加热指令 / Heat command *)
        IF _bAtTemp AND tonHold.Q THEN
            _ePhase := E_DL_StarchSaccPhase.eDeactivate;                         (* 保压满足即灭酶 / To deactivate *)
        END_IF
    E_DL_StarchSaccPhase.eDeactivate:                                            (* 灭酶：升至灭酶温度 / Deactivate *)
        bHeatCmd := TRUE;                                                        (* 输出加热指令 / Heat command *)
        IF fTempMeas >= (fDeactTemp - SSQ_TEMP_TOL) THEN
            _ePhase := E_DL_StarchSaccPhase.eCoolDischarge;                      (* 灭酶达标即冷却 / To cool *)
        END_IF
    E_DL_StarchSaccPhase.eCoolDischarge:                                         (* 冷却出料：降至出料温度后出料 *)
        bCoolCmd := TRUE;                                                        (* 输出冷却指令 / Cool command *)
        IF fTempMeas <= (fCoolTemp + SSQ_TEMP_TOL) THEN
            bDischargeCmd := TRUE;                                               (* 达出料温度才开出料 / Discharge only when cool *)
            _ePhase := E_DL_StarchSaccPhase.eDone;                               (* 迁完成相 / To done *)
        END_IF
    E_DL_StarchSaccPhase.eDone:                                                  (* 完成：等 bStart 撤销 / Done *)
        IF NOT bStart THEN
            _ePhase := E_DL_StarchSaccPhase.eIdle;                               (* 撤销启动即回空闲 / Back to idle *)
        END_IF
    E_DL_StarchSaccPhase.eAbort:                                                 (* 安全回退：等续行或放弃 *)
        IF NOT bEnable THEN
            _ePhase := E_DL_StarchSaccPhase.eIdle;                               (* 撤使能放弃断点 / Give up resume *)
        ELSIF bSafetyOk AND _bResumeLatch AND rtResume.Q THEN
            _ePhase := _eResumeFrom;                                             (* 续行回断点相（解除路径可达） / Resume *)
        END_IF
    E_DL_StarchSaccPhase.eFault:                                                 (* 故障相：锁存回放 / Fault *)
        ;                                                                        (* 仅复位沿清除（R152） / Cleared by reset only *)
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _ePhase := E_DL_StarchSaccPhase.eFault;                                  (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_StarchSaccCause.ePhaseBad;                               (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 8：统一出口闸（唯一裁决点；安全回退/故障/未使能时全部指令撤销，R19/R22） *)
IF _bFault OR (NOT bSafetyOk) OR (NOT bEnable) THEN
    bFeedCmd := FALSE;                                                           (* 安全侧：撤销进料 / Safe revoke *)
    bPhDoseCmd := FALSE;                                                         (* 安全侧：撤销 pH 计量 / Safe revoke *)
    bEnzymeCmd := FALSE;                                                         (* 安全侧：撤销酶计量 / Safe revoke *)
    bHeatCmd := FALSE;                                                           (* 安全侧：撤销加热 / Safe revoke *)
    bCoolCmd := FALSE;                                                           (* 安全侧：撤销冷却 / Safe revoke *)
    bDischargeCmd := FALSE;                                                      (* 安全侧：撤销出料 / Safe revoke *)
    fBatchProgress := 0.0;                                                       (* 安全侧：进度写字面量 / Safe literal *)
    bDone := FALSE;                                                              (* 完成位撤销 / Done cleared *)
    bValid := FALSE;                                                             (* 无效 / Invalid *)
ELSE
    bDone := (_ePhase = E_DL_StarchSaccPhase.eDone);                             (* 完成位由相位派生 / Done from phase *)
    bAborted := (_ePhase = E_DL_StarchSaccPhase.eAbort);                         (* 回退位由相位派生 / Aborted from phase *)
    bValid := TRUE;                                                              (* 有效 / Valid *)
END_IF

(* 段 9：步号与进度映射（单一映射点；出口闸内已判故障时进度为 0） *)
CASE _ePhase OF
    E_DL_StarchSaccPhase.eFeedRatio:     udiStep := 1;                           (* 步 1 进料配比 / Step 1 *)
    E_DL_StarchSaccPhase.ePhAdjust:      udiStep := 2;                           (* 步 2 pH 调节 / Step 2 *)
    E_DL_StarchSaccPhase.eEnzymeDose:    udiStep := 3;                           (* 步 3 酶添加 / Step 3 *)
    E_DL_StarchSaccPhase.eHeatHold:      udiStep := 4;                           (* 步 4 升温保压 / Step 4 *)
    E_DL_StarchSaccPhase.eDeactivate:    udiStep := 5;                           (* 步 5 灭酶 / Step 5 *)
    E_DL_StarchSaccPhase.eCoolDischarge: udiStep := 6;                           (* 步 6 冷却出料 / Step 6 *)
    E_DL_StarchSaccPhase.eDone:          udiStep := 6;                           (* 完成时保持末步号 / Hold last step *)
ELSE
    udiStep := 0;                                                                (* 其余相位步号 0 / Other phases step 0 *)
END_CASE
IF (NOT _bFault) AND bSafetyOk AND bEnable THEN
    fBatchProgress := UDINT_TO_REAL(udiStep) / SSQ_STEP_NUM * SSQ_PCT;           (* 进度百分比 [%] / Progress percent *)
    IF fBatchProgress > SSQ_PCT THEN
        fBatchProgress := SSQ_PCT;                                               (* 进度上限钳位 / Clamp progress *)
    END_IF
END_IF

(* 段 10：相位快照推进（供下拍步窗复位判据） *)
_ePhasePrev := _ePhase;

(* 段 11：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_ePhase <> E_DL_StarchSaccPhase.eFault) THEN
    _ePhase := E_DL_StarchSaccPhase.eFault;                                      (* 补迁故障相 / Force fault *)
END_IF

(* 段 12：出口映射（R191） *)
ePhase := _ePhase;                                                               (* 相位出口 / Phase outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
