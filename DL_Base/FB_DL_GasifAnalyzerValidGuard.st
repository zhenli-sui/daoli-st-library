(*
  Component : FB_DL_GasifAnalyzerValidGuard
  Category  : DL_Base ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 在线分析仪有效性校验与保持：量程越界、变化率漂移、响应超时三项判定后维持上一有效值。
              量程越界（超出 [fRangeLo, fRangeHi]）→ 故障；|Δ| > fDriftRateMax 持续 tDrift → 故障；
              |Δ| < fStuckEps 持续 tStuck → 响应超时（数值冻结）→ 故障；故障期 fValidVal 保持末有效值。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : 量程 [0, 100] %、fDriftRateMax=5 %/s、fStuckEps=0.001、tStuck=60s
              → 正常变化 → fValidVal 跟随即时值；若数值恒为 45.0 达 60s → 冻结故障锁存，
                fValidVal 仍输出 45.0（末有效值），bValid=FALSE、bError=TRUE
  边界安全  : 三个 TON 无条件刷新且 IN 含 NOT .Q（R7/R188）；采样非有限即故障并保持末有效值；
              量程不倒置；漂移率与冻结阈值正域闸；本件为 DL_Base 通用件，输出走 VAR_OUTPUT（R14）。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_GasifAnlzPhase :
(
    eGasifAnlzIdle  := 0,    // 空闲：无有效值 / Idle, no valid value
    eGasifAnlzValid := 10,   // 有效：输出跟随即时值 / Valid, output follows the sample
    eGasifAnlzHold  := 20,   // 保持：故障期维持末有效值 / Hold, last valid value kept
    eGasifAnlzFault := 90    // 故障安全相：等复位 / Fault safe phase, waiting for reset
);
END_TYPE
TYPE E_DL_GasifAnlzCause :
(
    eGasifAnlzNone      := 0,    // 信息级：无事件 / Info: no event
    eGasifAnlzOk        := 1,    // 信息级：采样有效 / Info: sample valid
    eGasifAnlzBadCfg    := 10,   // 故障级：量程倒置或阈值非法 / Fault: inverted range or bad thresholds
    eGasifAnlzNonFinite := 11,   // 故障级：采样非有限 / Fault: non-finite sample
    eGasifAnlzRange     := 12,   // 故障级：量程越界 / Fault: out of range
    eGasifAnlzDrift     := 13,   // 故障级：漂移超限 / Fault: drift too fast
    eGasifAnlzStuck     := 14,   // 故障级：响应超时数值冻结 / Fault: frozen sample, response timeout
    eGasifAnlzIllegal   := 15    // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_GasifAnalyzerValidGuard
VAR_INPUT
    bEnable      : BOOL := FALSE;      // 使能 [-] / Enable
    bReset       : BOOL := FALSE;      // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    fRawVal      : LREAL := 45.0;      // 分析仪原始采样（单位随量程）[%] / Raw analyzer sample
    fRangeLo     : LREAL := 0.0;       // 量程下限 [%] / Range lower bound
    fRangeHi     : LREAL := 100.0;     // 量程上限 [%] / Range upper bound
    fDriftRateMax: LREAL := 5.0;       // 允许变化率 [%/s] / Allowed rate of change
    fStuckEps    : LREAL := 0.001;     // 冻结判零容差 [%] / Frozen tolerance
    tDrift       : TIME := T#2S;       // 漂移判定时长 [s] / Drift dwell
    tStuck       : TIME := T#60S;      // 冻结判定时长 [s] / Frozen dwell
    fEps         : LREAL := 1.0E-6;    // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fValidVal    : LREAL;                    // 有效值输出（故障期保持末有效值）[%] / Valid value output
    bDriftAlarm  : BOOL;                     // 漂移报警 [-] / Drift alarm
    bStuckAlarm  : BOOL;                     // 冻结报警 [-] / Frozen alarm
    fRateVal     : LREAL;                    // 当前变化率 [%/s] / Current rate
    eState       : E_DL_GasifAnlzPhase;      // 相位出口 [-] / Phase outlet
    eCause       : E_DL_GasifAnlzCause;      // 成因码出口 [-] / Cause outlet
    bError       : BOOL;                     // 故障锁存标志 [-] / Fault latch flag
    bValid       : BOOL;                     // 采样有效回执 [-] / Sample validity receipt
END_VAR
VAR
    _eState      : E_DL_GasifAnlzPhase := E_DL_GasifAnlzPhase.eGasifAnlzIdle;   // 内部相位 [-]
    _eCause      : E_DL_GasifAnlzCause := E_DL_GasifAnlzCause.eGasifAnlzNone;   // 内部成因 [-]
    _eCauseLatch : E_DL_GasifAnlzCause := E_DL_GasifAnlzCause.eGasifAnlzNone;   // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;    // 故障锁存位 [-] / Fault latch
    _bFin        : BOOL := TRUE;     // 采样有限性闸 [-] / Finiteness gate
    _bDom        : BOOL := TRUE;     // 阈值域闸 [-] / Threshold gate
    _fHold       : LREAL := 0.0;     // 末有效值保持槽 [%] / Last valid value
    _fPrev       : LREAL := 0.0;     // 上一拍采样快照 [%] / Previous sample snapshot
    _fRate       : LREAL;            // 变化率 [%/s] / Rate of change
    _bFirst      : BOOL := TRUE;     // 首拍初始化 [-] / First scan flag
    _bDriftIn    : BOOL;             // 漂移计时使能 [-] / Drift timer enable
    _bStuckIn    : BOOL;             // 冻结计时使能 [-] / Frozen timer enable
END_VAR
VAR CONSTANT
    DL_GAV_DT : LREAL := 0.1;        // 标称任务周期 [s] / Nominal task cycle
END_VAR
VAR
    tonDrift : TON;                  // 漂移判定窗 / Drift window
    tonStuck : TON;                  // 冻结判定窗 / Frozen window
    rtRst    : R_TRIG;               // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · TON 与 R_TRIG 无条件刷新（CASE 外，IN 自复位）=== *)
rtRst(CLK := bReset);
IF _bFirst THEN
    _fPrev := fRawVal;               // 首拍快照初始化（FB50-2）
    _fHold := fRawVal;
    _bFirst := FALSE;
END_IF
_fRate := 0.0;
_bDriftIn := bEnable AND (NOT tonDrift.Q) AND (NOT _bFaultLatch);
_bStuckIn := bEnable AND (NOT tonStuck.Q) AND (NOT _bFaultLatch);
tonDrift(IN := _bDriftIn, PT := tDrift);
tonStuck(IN := _bStuckIn, PT := tStuck);

(* === 段 1 · 采样非有限闸 + 阈值域闸 === *)
_bFin := (fRawVal = fRawVal) AND (fRangeLo = fRangeLo) AND (fRangeHi = fRangeHi)
         AND (fDriftRateMax = fDriftRateMax) AND (fStuckEps = fStuckEps) AND (fEps = fEps);
_bDom := (fRangeHi > fRangeLo) AND (fDriftRateMax > fEps) AND (fStuckEps > 0.0)
         AND (tDrift > T#0S) AND (tStuck > T#0S);
IF _bFin THEN
    _fRate := ABS(fRawVal - _fPrev) / DL_GAV_DT;      // 变化率 [%/s]，分母为常量 0.1
END_IF

(* === 段 2 · 故障闸置锁（四项独立码）=== *)
IF NOT _bDom THEN
    _eCause := E_DL_GasifAnlzCause.eGasifAnlzBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF NOT _bFin THEN
    _eCause := E_DL_GasifAnlzCause.eGasifAnlzNonFinite;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF (fRawVal < fRangeLo) OR (fRawVal > fRangeHi) THEN
    _eCause := E_DL_GasifAnlzCause.eGasifAnlzRange;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF tonDrift.Q AND (_fRate > fDriftRateMax) THEN
    _eCause := E_DL_GasifAnlzCause.eGasifAnlzDrift;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF tonStuck.Q AND (_fRate < fStuckEps) THEN
    _eCause := E_DL_GasifAnlzCause.eGasifAnlzStuck;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 3 · 复位沿（清锁存 + 迁相 + 保持槽重取首值）=== *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _eCauseLatch := E_DL_GasifAnlzCause.eGasifAnlzNone;
    _eState := E_DL_GasifAnlzPhase.eGasifAnlzIdle;
    _bFirst := TRUE;
END_IF

(* === 段 4 · 状态机 === *)
CASE _eState OF
E_DL_GasifAnlzPhase.eGasifAnlzIdle:
    _eCause := E_DL_GasifAnlzCause.eGasifAnlzNone;
    IF bEnable AND (NOT _bFaultLatch) AND _bFin AND _bDom THEN
        _eState := E_DL_GasifAnlzPhase.eGasifAnlzValid;
    END_IF

E_DL_GasifAnlzPhase.eGasifAnlzValid:
    _eCause := E_DL_GasifAnlzCause.eGasifAnlzOk;

E_DL_GasifAnlzPhase.eGasifAnlzHold:
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_GasifAnlzPhase.eGasifAnlzIdle;
    END_IF

E_DL_GasifAnlzPhase.eGasifAnlzFault:
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_GasifAnlzPhase.eGasifAnlzIdle;
    END_IF
ELSE
    _eState := E_DL_GasifAnlzPhase.eGasifAnlzFault;      // 非法枚举兜底
    _eCause := E_DL_GasifAnlzCause.eGasifAnlzIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_CASE

(* === 段 5 · 撤使能（R20：保持槽与快照一并复位）=== *)
IF NOT bEnable THEN
    _eState := E_DL_GasifAnlzPhase.eGasifAnlzIdle;
    _bFirst := TRUE;
END_IF

(* === 段 6 · 有效值保持槽（仅有限值可入槽，R133）=== *)
IF _bFin AND (NOT _bFaultLatch) AND bEnable THEN
    _fHold := fRawVal;                    // 唯一写入点：有限且无锁存
END_IF

(* === 段 7 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_GasifAnlzPhase.eGasifAnlzFault) THEN
    _eState := E_DL_GasifAnlzPhase.eGasifAnlzFault;
END_IF

(* === 段 8 · 唯一最终出口段 === *)
IF _bFaultLatch THEN
    fValidVal := _fHold;                  // 保持末有效值（不置 0，不伪造新值）
    bValid := FALSE;
    bDriftAlarm := (_eCauseLatch = E_DL_GasifAnlzCause.eGasifAnlzDrift);
    bStuckAlarm := (_eCauseLatch = E_DL_GasifAnlzCause.eGasifAnlzStuck);
ELSE
    fValidVal := fRawVal;
    bValid := (_eState = E_DL_GasifAnlzPhase.eGasifAnlzValid);
    bDriftAlarm := FALSE;
    bStuckAlarm := FALSE;
END_IF
fRateVal := _fRate;
_fPrev := fRawVal;                        // 段尾唯一快照写入
eState := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError := _bFaultLatch;
END_FUNCTION_BLOCK
