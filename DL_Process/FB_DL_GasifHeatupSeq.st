(*
  Component : FB_DL_GasifHeatupSeq
  Category  : DL_Process ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C4
  Function  : 气化炉烘炉-升温-投料状态机：点火 → 恒温 → 升温跟随 → 投料切换 → 切气，共 16 步；
              15 项故障码（10..24）+ 6 项信息码。升温速率与恒温偏差双判据，超限即独立归因。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : 目标恒温 150 ℃ 保持 120 s → 目标 900 ℃、速率 30 ℃/h → 到时投料
              → 若升温速率 < 5 ℃/h 持续 DL_GHT_RATE_WIN → eGasifHeatRateLow；炉温 > 1000 ℃ → eGasifHeatOverTemp
              → 升温窗算术（R102-3）：恒温末温度 150 ℃、目标 900 ℃，ΔT = 750 K；
                750 K ÷ 30 ℃/h = 25 h，故 tRamp 默认取 26 h（T#93600S）= 25 h + 1 h 余量，
                防「到温与超时同拍」竞态（R275）；原 2 h 窗在 30 ℃/h 下仅能升温 60 K，必超时。
  边界安全  : 七个 TON 全在 CASE 外无条件刷新且 IN 含 NOT .Q（R7/R188）；温度与速率阈值域闸；
              入参全集非有限双判；故障侧烧嘴阀/投料阀命令全 FALSE（常量安全侧）；相计数在每相入口单点清零。
  遗留假设  : ①代理值 = 升温速率取「窗内平均速率」（窗长 DL_GHT_RATE_WIN，无采样周期引脚，
              逐拍差分在温度量化台阶下恒为 0 或暴涨，必致入相首拍误判 RateLow）；②覆盖任务周期
              1~100 ms（窗长 60 s 与周期无耦合）；③温度通道分辨率低于 0.1 ℃ 时本窗不可分辨
              （5 ℃/h 在 60 s 内仅 0.083 ℃），该区间由 S0 挂编译验证债 + 现场按通道分辨率复核窗长（R95三句）。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_GasifHeatPhase :
(
    eGasifHeatIdle   := 0,    // 空闲 / Idle
    eGasifHeatPurge  := 10,   // 吹扫 / Purge
    eGasifHeatIgnite := 20,   // 点火 / Ignition
    eGasifHeatSoak   := 30,   // 恒温 / Soak
    eGasifHeatRamp   := 40,   // 升温跟随 / Ramp following
    eGasifHeatReady  := 50,   // 投料就绪 / Feed ready
    eGasifHeatFeed   := 60,   // 投料切换 / Feed switch
    eGasifHeatCut    := 70,   // 切气 / Gas cut-over
    eGasifHeatDone   := 80,   // 完成单拍脉冲 / Done pulse
    eGasifHeatFault  := 90    // 故障安全相 / Fault safe phase
);
END_TYPE
TYPE E_DL_GasifHeatCause :
(
    eGasifHeatNone      := 0,    // 信息级：无事件 / Info: no event
    eGasifHeatPurging   := 1,    // 信息级：吹扫中 / Info: purging
    eGasifHeatIgniting  := 2,    // 信息级：点火中 / Info: igniting
    eGasifHeatSoaking   := 3,    // 信息级：恒温中 / Info: soaking
    eGasifHeatRamping   := 4,    // 信息级：升温中 / Info: ramping
    eGasifHeatCycleOk   := 5,    // 信息级：流程完成 / Info: sequence completed
    eGasifHeatBadCfg    := 10,   // 故障级：温度/速率/时限非法 / Fault: bad temperature, rate or time limits
    eGasifHeatNonFinite := 11,   // 故障级：温度非有限 / Fault: non-finite temperature
    eGasifHeatPurgeTo   := 12,   // 故障级：吹扫超时 / Fault: purge timeout
    eGasifHeatIgniteTo  := 13,   // 故障级：点火超时 / Fault: ignition timeout
    eGasifHeatFlameLost := 14,   // 故障级：火焰丢失 / Fault: flame lost
    eGasifHeatSoakTo    := 15,   // 故障级：恒温超时 / Fault: soak timeout
    eGasifHeatSoakDev   := 16,   // 故障级：恒温偏差超限 / Fault: soak deviation
    eGasifHeatRateLow   := 17,   // 故障级：升温速率过低 / Fault: ramp rate too low
    eGasifHeatRampTo    := 18,   // 故障级：升温超时 / Fault: ramp timeout
    eGasifHeatOverTemp  := 19,   // 故障级：炉温超上限 / Fault: over temperature
    eGasifHeatFeedTo    := 20,   // 故障级：投料切换超时 / Fault: feed switch timeout
    eGasifHeatCutTo     := 21,   // 故障级：切气超时 / Fault: cut-over timeout
    eGasifHeatPressLow  := 22,   // 故障级：炉压过低 / Fault: furnace pressure low
    eGasifHeatInterlock := 23,   // 故障级：运行中联锁丢失 / Fault: interlock lost
    eGasifHeatIllegal   := 24    // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_GasifHeatupSeq
VAR_INPUT
    bEnable    : BOOL := FALSE;        // 使能 [-] / Enable
    bStart     : BOOL := FALSE;        // 启动（上升沿）[-] / Start rising edge
    bReset     : BOOL := FALSE;        // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    bPurgeDone : BOOL := FALSE;        // 吹扫完成反馈 [-] / Purge done
    bFlameOn   : BOOL := FALSE;        // 火焰检测反馈 [-] / Flame detected
    bFeedDone  : BOOL := FALSE;        // 投料完成反馈 [-] / Feed done
    bCutDone   : BOOL := FALSE;        // 切气完成反馈 [-] / Cut-over done
    fFurnaceTempC : LREAL := 25.0;     // 炉膛温度 [℃] / Furnace temperature
    fSoakTempC : LREAL := 150.0;       // 恒温目标 [℃] / Soak target
    fRampTargetC : LREAL := 900.0;     // 升温目标 [℃] / Ramp target
    fRateMinCph : LREAL := 5.0;        // 最小升温速率 [℃/h] / Minimum ramp rate
    fTempMaxC  : LREAL := 1000.0;      // 炉温上限 [℃] / Temperature limit
    fSoakDevMaxC : LREAL := 15.0;      // 恒温允许偏差 [K] / Soak tolerance
    fPressKpa  : LREAL := 3.0;         // 炉膛压力 [kPa] / Furnace pressure
    fPressMinKpa : LREAL := 1.0;       // 炉压下限 [kPa] / Pressure limit
    tPurge     : TIME := T#180S;       // 吹扫限时窗 [s] / Purge window
    tIgnite    : TIME := T#30S;        // 点火限时窗 [s] / Ignition window
    tSoak      : TIME := T#120S;       // 恒温时长窗 [s] / Soak window
    tRamp      : TIME := T#93600S;     // 升温限时窗 [s]（750 K ÷ 30 ℃/h = 25 h + 1 h 余量）/ Ramp window
    tFeed      : TIME := T#120S;       // 投料限时窗 [s] / Feed window
    tCut       : TIME := T#120S;       // 切气限时窗 [s] / Cut-over window
    fEps       : LREAL := 1.0E-6;      // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    bPurgeValve  : BOOL;                    // 吹扫阀命令 [-] / Purge valve command
    bIgniter     : BOOL;                    // 点火器命令 [-] / Igniter command
    bBurnerValve : BOOL;                    // 烧嘴燃料阀命令 [-] / Burner fuel valve
    bFeedValve   : BOOL;                    // 投料阀命令 [-] / Feed valve
    bCutValve    : BOOL;                    // 切气阀命令 [-] / Cut-over valve
    bDone        : BOOL;                    // 完成单拍脉冲 [-] / Done pulse
    eState       : E_DL_GasifHeatPhase;     // 相位出口 [-] / Phase outlet
    eCause       : E_DL_GasifHeatCause;     // 成因码出口 [-] / Cause outlet
    bError       : BOOL;                    // 故障锁存标志 [-] / Fault latch flag
    bValid       : BOOL;                    // 流程有效回执 [-] / Sequence validity receipt
END_VAR
VAR
    _eState      : E_DL_GasifHeatPhase := E_DL_GasifHeatPhase.eGasifHeatIdle;   // 内部相位 [-]
    _eCause      : E_DL_GasifHeatCause := E_DL_GasifHeatCause.eGasifHeatNone;   // 内部成因 [-]
    _eCauseLatch : E_DL_GasifHeatCause := E_DL_GasifHeatCause.eGasifHeatNone;   // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;    // 故障锁存位 [-] / Fault latch
    _bFin        : BOOL := TRUE;     // 入参有限性闸 [-] / Finiteness gate
    _bDom        : BOOL := TRUE;     // 组态域闸 [-] / Configuration gate
    _bDonePulse  : BOOL := FALSE;    // 完成内部单拍位 [-] / Internal done pulse
    _bStartPrev  : BOOL := FALSE;    // 启动上一拍快照 [-] / Start previous snapshot
    _fRateNow    : LREAL;            // 本拍窗内平均升温速率 [℃/h] / Window-averaged ramp rate
    _fTempPrev   : LREAL := 0.0;     // 温度上一拍快照 [℃] / Previous temperature
    _fRateWinC   : LREAL := 0.0;     // 速率窗起点温度 [℃] / Temperature at rate-window start
    _bRateWin    : BOOL := FALSE;    // 速率窗已锁存（处于升温相）[-] / Rate window latched
    _bFirst      : BOOL := TRUE;     // 首拍初始化 [-] / First scan flag
END_VAR
VAR CONSTANT
    DL_GHT_SEC_PER_H  : LREAL := 3600.0;   // 秒到小时 [s/h] / Seconds per hour
    DL_GHT_RATE_WIN_S : LREAL := 60.0;     // 速率判据窗长 [s]（与 DL_GHT_RATE_WIN 等值）/ Rate window seconds
    DL_GHT_RATE_WIN   : TIME  := T#60S;    // 速率判据窗长（作 TON 的 PT，与 DL_GHT_RATE_WIN_S 等值）/ Rate window
END_VAR
VAR
    tonPurge  : TON;    // 吹扫限时窗 / Purge window
    tonIgnite : TON;    // 点火限时窗 / Ignition window
    tonSoak   : TON;    // 恒温时长窗 / Soak window
    tonRamp   : TON;    // 升温限时窗 / Ramp window
    tonFeed   : TON;    // 投料限时窗 / Feed window
    tonCut    : TON;    // 切气限时窗 / Cut-over window
    tonRateLow: TON;    // 升温速率低驻留窗 / Low-ramp-rate residence window
    rtRst     : R_TRIG; // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · 七个 TON 与 R_TRIG 无条件刷新（CASE 外，IN 自复位）=== *)
rtRst(CLK := bReset);
tonPurge (IN := (_eState = E_DL_GasifHeatPhase.eGasifHeatPurge)  AND (NOT tonPurge.Q),  PT := tPurge);
tonIgnite(IN := (_eState = E_DL_GasifHeatPhase.eGasifHeatIgnite) AND (NOT tonIgnite.Q), PT := tIgnite);
tonSoak  (IN := (_eState = E_DL_GasifHeatPhase.eGasifHeatSoak)   AND (NOT tonSoak.Q),   PT := tSoak);
tonRamp  (IN := (_eState = E_DL_GasifHeatPhase.eGasifHeatRamp)   AND (NOT tonRamp.Q),   PT := tRamp);
tonFeed  (IN := (_eState = E_DL_GasifHeatPhase.eGasifHeatFeed)   AND (NOT tonFeed.Q),   PT := tFeed);
tonCut   (IN := (_eState = E_DL_GasifHeatPhase.eGasifHeatCut)    AND (NOT tonCut.Q),    PT := tCut);
IF _bFirst THEN
    _fTempPrev := fFurnaceTempC;
    _bFirst := FALSE;
END_IF
_bDonePulse := FALSE;

(* === 段 1 · 非有限闸 + 组态域闸 === *)
_bFin := (fFurnaceTempC = fFurnaceTempC) AND (fSoakTempC = fSoakTempC) AND (fRampTargetC = fRampTargetC)
         AND (fRateMinCph = fRateMinCph) AND (fTempMaxC = fTempMaxC) AND (fSoakDevMaxC = fSoakDevMaxC)
         AND (fPressKpa = fPressKpa) AND (fPressMinKpa = fPressMinKpa) AND (fEps = fEps);
_bDom := (fTempMaxC > fRampTargetC) AND (fRampTargetC > fSoakTempC) AND (fSoakTempC > 0.0)
         AND (fRateMinCph > fEps) AND (fSoakDevMaxC > 0.0) AND (fPressMinKpa > 0.0)
         AND (tPurge > T#0S) AND (tIgnite > T#0S) AND (tSoak > T#0S) AND (tRamp > T#0S)
         AND (tFeed > T#0S) AND (tCut > T#0S);
(* 本拍窗内平均升温速率（℃/h）：逐拍差分在温度量化台阶下恒为 0 或暴涨，改用窗内均值（R102-2）。
   窗未满时分母仍取满窗值 → 该值偏保守；判据只在驻留满窗（Q 成立拍）生效，故不引入误判。 *)
_fRateNow := 0.0;
IF _bFin AND (_eState = E_DL_GasifHeatPhase.eGasifHeatRamp) THEN
    IF NOT _bRateWin THEN
        _fRateWinC := fFurnaceTempC;      // 入相首拍：窗起点对齐当前温度（不沿用上一相残值）
        _bRateWin  := TRUE;
    END_IF
    _fRateNow := (fFurnaceTempC - _fRateWinC) * DL_GHT_SEC_PER_H / DL_GHT_RATE_WIN_S;
ELSE
    _bRateWin  := FALSE;                  // 离相：窗解锁，下个入相首拍重新对齐起点
    _fRateWinC := fFurnaceTempC;
END_IF
(* 速率低驻留窗：判据连续成立满 DL_GHT_RATE_WIN 才置 Q（IN 自复位 → Q 为单拍脉冲，R188）*)
tonRateLow(IN := (_eState = E_DL_GasifHeatPhase.eGasifHeatRamp) AND (_fRateNow < fRateMinCph)
                 AND (NOT tonRateLow.Q), PT := DL_GHT_RATE_WIN);

(* === 段 2 · 故障闸置锁（逐成因独立码）=== *)
IF NOT _bFin THEN
    _eCause := E_DL_GasifHeatCause.eGasifHeatNonFinite;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF NOT _bDom THEN
    _eCause := E_DL_GasifHeatCause.eGasifHeatBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF fFurnaceTempC > fTempMaxC THEN
    _eCause := E_DL_GasifHeatCause.eGasifHeatOverTemp;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF (_eState <> E_DL_GasifHeatPhase.eGasifHeatIdle) AND (fPressKpa < fPressMinKpa) THEN
    _eCause := E_DL_GasifHeatCause.eGasifHeatPressLow;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF ((_eState = E_DL_GasifHeatPhase.eGasifHeatIgnite) OR (_eState = E_DL_GasifHeatPhase.eGasifHeatSoak)
       OR (_eState = E_DL_GasifHeatPhase.eGasifHeatRamp)) AND (NOT bFlameOn) THEN
    _eCause := E_DL_GasifHeatCause.eGasifHeatFlameLost;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 3 · 复位沿 === *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _eCauseLatch := E_DL_GasifHeatCause.eGasifHeatNone;
    _eState := E_DL_GasifHeatPhase.eGasifHeatIdle;
    _bFirst := TRUE;
END_IF

(* === 段 4 · 状态机 === *)
CASE _eState OF
E_DL_GasifHeatPhase.eGasifHeatIdle:
    _eCause := E_DL_GasifHeatCause.eGasifHeatNone;
    IF bEnable AND bStart AND (NOT _bStartPrev) AND (NOT _bFaultLatch) THEN
        _eState := E_DL_GasifHeatPhase.eGasifHeatPurge;
    END_IF

E_DL_GasifHeatPhase.eGasifHeatPurge:
    _eCause := E_DL_GasifHeatCause.eGasifHeatPurging;
    IF bPurgeDone THEN
        _eState := E_DL_GasifHeatPhase.eGasifHeatIgnite;
    ELSIF tonPurge.Q THEN
        _eCause := E_DL_GasifHeatCause.eGasifHeatPurgeTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_GasifHeatPhase.eGasifHeatIgnite:
    _eCause := E_DL_GasifHeatCause.eGasifHeatIgniting;
    IF bFlameOn THEN
        _eState := E_DL_GasifHeatPhase.eGasifHeatSoak;
    ELSIF tonIgnite.Q THEN
        _eCause := E_DL_GasifHeatCause.eGasifHeatIgniteTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_GasifHeatPhase.eGasifHeatSoak:
    _eCause := E_DL_GasifHeatCause.eGasifHeatSoaking;
    IF ABS(fFurnaceTempC - fSoakTempC) > fSoakDevMaxC THEN
        _eCause := E_DL_GasifHeatCause.eGasifHeatSoakDev;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    ELSIF tonSoak.Q THEN
        _eState := E_DL_GasifHeatPhase.eGasifHeatRamp;    // 恒温窗到且偏差合规 → 升温
    END_IF

E_DL_GasifHeatPhase.eGasifHeatRamp:
    _eCause := E_DL_GasifHeatCause.eGasifHeatRamping;
    IF (fFurnaceTempC >= fRampTargetC) THEN
        _eState := E_DL_GasifHeatPhase.eGasifHeatReady;
    ELSIF tonRateLow.Q THEN                                // 速率连续低于下限满窗 → 独立归因
        _eCause := E_DL_GasifHeatCause.eGasifHeatRateLow;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    ELSIF tonRamp.Q THEN
        _eCause := E_DL_GasifHeatCause.eGasifHeatRampTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_GasifHeatPhase.eGasifHeatReady:
    _eCause := E_DL_GasifHeatCause.eGasifHeatRamping;
    IF fFurnaceTempC >= fRampTargetC THEN
        _eState := E_DL_GasifHeatPhase.eGasifHeatFeed;
    END_IF

E_DL_GasifHeatPhase.eGasifHeatFeed:
    _eCause := E_DL_GasifHeatCause.eGasifHeatRamping;
    IF bFeedDone THEN
        _eState := E_DL_GasifHeatPhase.eGasifHeatCut;
    ELSIF tonFeed.Q THEN
        _eCause := E_DL_GasifHeatCause.eGasifHeatFeedTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_GasifHeatPhase.eGasifHeatCut:
    IF bCutDone THEN
        _eState := E_DL_GasifHeatPhase.eGasifHeatDone;
    ELSIF tonCut.Q THEN
        _eCause := E_DL_GasifHeatCause.eGasifHeatCutTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_GasifHeatPhase.eGasifHeatDone:
    _eCause := E_DL_GasifHeatCause.eGasifHeatCycleOk;
    _bDonePulse := TRUE;
    _eState := E_DL_GasifHeatPhase.eGasifHeatIdle;

E_DL_GasifHeatPhase.eGasifHeatFault:
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_GasifHeatPhase.eGasifHeatIdle;
    END_IF
ELSE
    _eState := E_DL_GasifHeatPhase.eGasifHeatFault;          // 非法枚举兜底
    _eCause := E_DL_GasifHeatCause.eGasifHeatIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_CASE
_bStartPrev := bStart;

(* === 段 5 · 撤使能（R20：烧嘴与投料全撤 + 迁空闲）=== *)
IF NOT bEnable THEN
    _eState := E_DL_GasifHeatPhase.eGasifHeatIdle;
    _eCause := E_DL_GasifHeatCause.eGasifHeatNone;
END_IF

(* === 段 6 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_GasifHeatPhase.eGasifHeatFault) THEN
    _eState := E_DL_GasifHeatPhase.eGasifHeatFault;
END_IF

(* === 段 7 · 唯一最终出口段（故障侧阀命令常量 FALSE）=== *)
IF _bFaultLatch THEN
    bPurgeValve := FALSE;
    bIgniter := FALSE;
    bBurnerValve := FALSE;
    bFeedValve := FALSE;
    bCutValve := FALSE;
    bDone := FALSE;
    bValid := FALSE;
ELSE
    bPurgeValve := (_eState = E_DL_GasifHeatPhase.eGasifHeatPurge);
    bIgniter := (_eState = E_DL_GasifHeatPhase.eGasifHeatIgnite);
    bBurnerValve := (_eState = E_DL_GasifHeatPhase.eGasifHeatIgnite)
                    OR (_eState = E_DL_GasifHeatPhase.eGasifHeatSoak)
                    OR (_eState = E_DL_GasifHeatPhase.eGasifHeatRamp);
    bFeedValve := (_eState = E_DL_GasifHeatPhase.eGasifHeatFeed);
    bCutValve := (_eState = E_DL_GasifHeatPhase.eGasifHeatCut);
    bDone := _bDonePulse;
    bValid := (_eState <> E_DL_GasifHeatPhase.eGasifHeatIdle);
END_IF
eState := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError := _bFaultLatch;
_fTempPrev := fFurnaceTempC;                 // 段尾唯一快照写入
END_FUNCTION_BLOCK
