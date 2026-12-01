(*
  Component : FB_DL_BofSubLanceProbeSeq
  Category  : DL_Device ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 副枪测温取样动作时序：下降 → 吹氮 → 测温 → 取样 → 提升，含探头到位与逐相超时兜底。
              每相单窗语义：本相限时窗（TON）到即视为该相动作超时，按超时故障兜底；
              达标条件早于窗到则提前转出（事件优先于超时，R275）。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : tDescend=8s / tN2=3s / tMeasure=5s / tSample=6s / tLift=8s，探头到位信号在 6.2s 到达
              → eBofProbeDescend 在第 62 拍转出（早于 8s 窗），eBofProbeN2 起吹氮 3s
              → 全程无超时，tCycleElapsed 约 22.2s，bDone 单拍脉冲
  边界安全  : 五个 TON 全部在 CASE 外无条件刷新且 IN 含 NOT .Q 自复位（R7/R188）；
              bMeasureTrig / bSampleTrig 为内部单拍位，段 1 统一预清零，段 9 统一出口映射（R129/FB51-8）；
              超时即锁存故障，出口把 bDescendCmd/bLiftCmd 一律改写 FALSE（常量安全侧）。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_BofProbePhase :
(
    eBofProbeIdle    := 0,    // 空闲：全部动作输出为假 / Idle, all actuator outputs false
    eBofProbeDescend := 10,   // 下降相：等探头到位 / Descending, waiting for probe-in-place
    eBofProbeN2      := 20,   // 吹氮相：氮封保护 / Nitrogen purge
    eBofProbeMeasure := 30,   // 测温相：触发测温并等有效 / Measuring, waiting for a valid reading
    eBofProbeSample  := 40,   // 取样相：触发取样并等有效 / Sampling, waiting for a valid sample
    eBofProbeLift    := 50,   // 提升相：退回待机位 / Lifting back to standby
    eBofProbeDone    := 60,   // 完成相：单拍完成脉冲 / Done, one-scan pulse
    eBofProbeFault   := 90    // 故障安全相：动作全停 / Fault safe phase, all actions stopped
);
END_TYPE
TYPE E_DL_BofProbeCause :
(
    eBofProbeNone         := 0,   // 信息级：无事件 / Info: no event
    eBofProbeDescending   := 1,   // 信息级：下降中 / Info: descending
    eBofProbePurging      := 2,   // 信息级：吹氮中 / Info: purging
    eBofProbeMeasuring    := 3,   // 信息级：测温中 / Info: measuring
    eBofProbeSampling     := 4,   // 信息级：取样中 / Info: sampling
    eBofProbeLifting      := 5,   // 信息级：提升中 / Info: lifting
    eBofProbeCycleOk      := 6,   // 信息级：单周期完成 / Info: cycle completed
    eBofProbeBadCfg       := 10,  // 故障级：时限参数越域 / Fault: time parameter out of domain
    eBofProbeNonFinite    := 11,  // 故障级：输入非有限 / Fault: non-finite input
    eBofProbeDescendTo    := 12,  // 故障级：下降超时未到位 / Fault: descend timeout, probe not in place
    eBofProbeN2To         := 13,  // 故障级：吹氮窗超时 / Fault: nitrogen purge timeout
    eBofProbeMeasureTo    := 14,  // 故障级：测温超时无有效值 / Fault: measure timeout, no valid value
    eBofProbeSampleTo     := 15,  // 故障级：取样超时无有效值 / Fault: sample timeout, no valid value
    eBofProbeLiftTo       := 16,  // 故障级：提升超时未到位 / Fault: lift timeout, not in standby
    eBofProbeLostProbe    := 17,  // 故障级：动作中探头到位信号丢失 / Fault: probe-in-place lost during operation
    eBofProbeIllegal      := 18   // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_BofSubLanceProbeSeq
VAR_INPUT
    bEnable        : BOOL := FALSE;   // 使能 [-] / Enable
    bStart         : BOOL := FALSE;   // 启动（上升沿触发一次周期）[-] / Start rising edge
    bReset         : BOOL := FALSE;   // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    bProbeInPlace  : BOOL := FALSE;   // 探头到位反馈 [-] / Probe in place feedback
    bStandbyPos    : BOOL := FALSE;   // 待机位反馈 [-] / Standby position feedback
    bMeasureValid  : BOOL := FALSE;   // 测温有效反馈 [-] / Valid temperature reading
    bSampleValid   : BOOL := FALSE;   // 取样有效反馈 [-] / Valid sample taken
    tDescend       : TIME := T#8S;    // 下降限时窗 [s] / Descend time window
    tN2            : TIME := T#3S;    // 吹氮时长 [s] / Nitrogen purge duration
    tMeasure       : TIME := T#5S;    // 测温限时窗 [s] / Measure time window
    tSample        : TIME := T#6S;    // 取样限时窗 [s] / Sample time window
    tLift          : TIME := T#8S;    // 提升限时窗 [s] / Lift time window
END_VAR
VAR_OUTPUT
    bDescendCmd  : BOOL;                      // 副枪下降命令 [-] / Sub-lance descend command
    bN2Valve     : BOOL;                      // 氮封阀命令 [-] / Nitrogen purge valve
    bMeasureTrig : BOOL;                      // 测温触发单拍脉冲 [-] / Measure trigger pulse
    bSampleTrig  : BOOL;                      // 取样触发单拍脉冲 [-] / Sample trigger pulse
    bLiftCmd     : BOOL;                      // 副枪提升命令 [-] / Sub-lance lift command
    bDone        : BOOL;                      // 周期完成单拍脉冲 [-] / Cycle done pulse
    nProbeCnt    : INT := 0;                  // 完成周期计数 [次] / Completed cycle count
    eState       : E_DL_BofProbePhase;        // 相位出口 [-] / Phase outlet
    eCause       : E_DL_BofProbeCause;        // 成因码出口 [-] / Cause outlet
    bError       : BOOL;                      // 故障锁存标志 [-] / Fault latch flag
    bValid       : BOOL;                      // 时序有效回执 [-] / Sequence validity receipt
    tCycleElapsed: TIME;                      // 全周期累计时长 [s] / Total cycle elapsed time
END_VAR
VAR
    _eState       : E_DL_BofProbePhase := E_DL_BofProbePhase.eBofProbeIdle;    // 内部相位 [-]
    _eCause       : E_DL_BofProbeCause := E_DL_BofProbeCause.eBofProbeNone;    // 内部成因 [-]
    _eCauseLatch  : E_DL_BofProbeCause := E_DL_BofProbeCause.eBofProbeNone;    // 锁存成因 [-]
    _bFaultLatch  : BOOL := FALSE;   // 故障锁存位 [-] / Fault latch
    _bMeasPulse   : BOOL := FALSE;   // 测温触发内部单拍位 [-] / Internal measure pulse
    _bSampPulse   : BOOL := FALSE;   // 取样触发内部单拍位 [-] / Internal sample pulse
    _bDonePulse   : BOOL := FALSE;   // 完成内部单拍位 [-] / Internal done pulse
    _tCycle       : TIME := T#0S;    // 周期累计时长 [-] / Cycle elapsed accumulator
    _bStartPrev   : BOOL := FALSE;   // 启动上一拍快照 [-] / Start previous snapshot
    _bCfgOk       : BOOL := TRUE;    // 时限参数域闸 [-] / Time parameter gate
    _bProbeOk     : BOOL;            // 探头到位判据快照 [-] / Probe-in-place snapshot
END_VAR
VAR
    tonDesc  : TON;   // 下降限时窗 / Descend window
    tonN2    : TON;   // 吹氮时长窗 / Purge window
    tonMeas  : TON;   // 测温限时窗 / Measure window
    tonSamp  : TON;   // 取样限时窗 / Sample window
    tonLift  : TON;   // 提升限时窗 / Lift window
    rtRst    : R_TRIG; // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · 五个 TON 与 R_TRIG 无条件刷新（CASE 外，IN 自复位，R7/R188）=== *)
rtRst(CLK := bReset);
tonDesc(IN := (_eState = E_DL_BofProbePhase.eBofProbeDescend) AND (NOT tonDesc.Q), PT := tDescend);
tonN2  (IN := (_eState = E_DL_BofProbePhase.eBofProbeN2)      AND (NOT tonN2.Q),   PT := tN2);
tonMeas(IN := (_eState = E_DL_BofProbePhase.eBofProbeMeasure) AND (NOT tonMeas.Q), PT := tMeasure);
tonSamp(IN := (_eState = E_DL_BofProbePhase.eBofProbeSample)  AND (NOT tonSamp.Q), PT := tSample);
tonLift(IN := (_eState = E_DL_BofProbePhase.eBofProbeLift)    AND (NOT tonLift.Q), PT := tLift);

(* === 段 1 · 单拍位统一预清零（仅单拍标志，保持量不在此列）=== *)
_bMeasPulse := FALSE;
_bSampPulse := FALSE;
_bDonePulse := FALSE;

(* === 段 2 · 时限参数域闸（全部 5 个 TIME 入参，防零窗）=== *)
_bCfgOk := (tDescend > T#0S) AND (tN2 > T#0S) AND (tMeasure > T#0S)
           AND (tSample > T#0S) AND (tLift > T#0S);
IF NOT _bCfgOk THEN
    _eCause := E_DL_BofProbeCause.eBofProbeBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 3 · 复位沿（清锁存 + 迁相 + 清计数与本拍位）=== *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _eCauseLatch := E_DL_BofProbeCause.eBofProbeNone;
    _eState := E_DL_BofProbePhase.eBofProbeIdle;
    _tCycle := T#0S;
    _bMeasPulse := FALSE;
    _bSampPulse := FALSE;
END_IF

(* === 段 4 · 状态机 === *)
CASE _eState OF
E_DL_BofProbePhase.eBofProbeIdle:
    _eCause := E_DL_BofProbeCause.eBofProbeNone;
    _tCycle := T#0S;
    IF bEnable AND bStart AND (NOT _bStartPrev) AND (NOT _bFaultLatch) THEN
        _eState := E_DL_BofProbePhase.eBofProbeDescend;    // 启动上升沿进下降相
    END_IF

E_DL_BofProbePhase.eBofProbeDescend:
    _eCause := E_DL_BofProbeCause.eBofProbeDescending;
    IF bProbeInPlace THEN
        _eState := E_DL_BofProbePhase.eBofProbeN2;         // 事件优先：探头到位
    ELSIF tonDesc.Q THEN
        _eCause := E_DL_BofProbeCause.eBofProbeDescendTo;  // 超时兜底
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_BofProbePhase.eBofProbeN2:
    _eCause := E_DL_BofProbeCause.eBofProbePurging;
    IF NOT bProbeInPlace THEN
        _eCause := E_DL_BofProbeCause.eBofProbeLostProbe;  // 动作中信号丢失
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    ELSIF tonN2.Q THEN
        _eState := E_DL_BofProbePhase.eBofProbeMeasure;
    END_IF

E_DL_BofProbePhase.eBofProbeMeasure:
    _eCause := E_DL_BofProbeCause.eBofProbeMeasuring;
    _bMeasPulse := TRUE;                                   // 进相即触发（单拍位由段 1 预清）
    IF bMeasureValid THEN
        _eState := E_DL_BofProbePhase.eBofProbeSample;
    ELSIF tonMeas.Q THEN
        _eCause := E_DL_BofProbeCause.eBofProbeMeasureTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_BofProbePhase.eBofProbeSample:
    _eCause := E_DL_BofProbeCause.eBofProbeSampling;
    _bSampPulse := TRUE;
    IF bSampleValid THEN
        _eState := E_DL_BofProbePhase.eBofProbeLift;
    ELSIF tonSamp.Q THEN
        _eCause := E_DL_BofProbeCause.eBofProbeSampleTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_BofProbePhase.eBofProbeLift:
    _eCause := E_DL_BofProbeCause.eBofProbeLifting;
    IF bStandbyPos THEN
        _eState := E_DL_BofProbePhase.eBofProbeDone;
    ELSIF tonLift.Q THEN
        _eCause := E_DL_BofProbeCause.eBofProbeLiftTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_BofProbePhase.eBofProbeDone:
    _eCause := E_DL_BofProbeCause.eBofProbeCycleOk;
    _bDonePulse := TRUE;                                   // 完成脉冲（内部位 → 段 9 单点映射）
    IF nProbeCnt < 10000 THEN
        nProbeCnt := nProbeCnt + 1;                        // 计数带防回卷上限
    END_IF
    _eState := E_DL_BofProbePhase.eBofProbeIdle;

E_DL_BofProbePhase.eBofProbeFault:
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_BofProbePhase.eBofProbeIdle;
    END_IF
ELSE
    _eState := E_DL_BofProbePhase.eBofProbeFault;           // 非法枚举兜底
    _eCause := E_DL_BofProbeCause.eBofProbeIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_CASE
_bStartPrev := bStart;                                      // 段尾唯一快照写入

(* === 段 5 · 撤使能（R20：全动作撤销 + 迁移空闲）=== *)
IF NOT bEnable THEN
    _eState := E_DL_BofProbePhase.eBofProbeIdle;
    _tCycle := T#0S;
    _bMeasPulse := FALSE;
    _bSampPulse := FALSE;
END_IF

(* === 段 6 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_BofProbePhase.eBofProbeFault) THEN
    _eState := E_DL_BofProbePhase.eBofProbeFault;
END_IF

(* === 段 7 · 周期累计（非空闲相累加，单点写入）=== *)
IF (_eState <> E_DL_BofProbePhase.eBofProbeIdle) AND (_eState <> E_DL_BofProbePhase.eBofProbeFault)
   AND (_eState <> E_DL_BofProbePhase.eBofProbeDone) THEN
    _tCycle := _tCycle + T#100MS;                           // 按 100ms 标称节拍累计
END_IF

(* === 段 8 · 唯一最终出口段（动作映射只在故障相改写为 FALSE 常量）=== *)
IF _bFaultLatch THEN
    bDescendCmd  := FALSE;
    bN2Valve     := FALSE;
    bLiftCmd     := FALSE;
    bMeasureTrig := FALSE;
    bSampleTrig  := FALSE;
    bDone        := FALSE;
    bValid       := FALSE;
ELSE
    bDescendCmd  := (_eState = E_DL_BofProbePhase.eBofProbeDescend);
    bN2Valve     := (_eState = E_DL_BofProbePhase.eBofProbeN2)
                    OR (_eState = E_DL_BofProbePhase.eBofProbeMeasure);
    bLiftCmd     := (_eState = E_DL_BofProbePhase.eBofProbeLift)
                    OR (_eState = E_DL_BofProbePhase.eBofProbeDone);
    bMeasureTrig := _bMeasPulse;                            // 单拍位统一出口映射
    bSampleTrig  := _bSampPulse;
    bDone        := _bDonePulse;
    bValid       := (_eState <> E_DL_BofProbePhase.eBofProbeIdle);
END_IF
eState        := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError        := _bFaultLatch;
tCycleElapsed := _tCycle;
END_FUNCTION_BLOCK
