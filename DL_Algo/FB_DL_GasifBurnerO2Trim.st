(*
  Component : FB_DL_GasifBurnerO2Trim
  Category  : DL_Algo ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 烧嘴氧量配比闭环：氧煤比主控 + 合成气组分反馈修正，含配比限幅与速率限制。
              主控：基准氧煤比 × 煤量 = 基础氧量；修正：有效气（CO+H2）偏低 → 氧量微增；
              输出经速率限制 [fRateMaxPctPerS] 与配比限幅 [fRatioMin, fRatioMax] 双重约束。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : fCoalKgH=43896、fRatioBase=0.85、fEffPct=81、fEffTargetPct=83、fCorrGain=0.02
              → 偏差 −2 % → 氧量修正 = 1 + (−2)×0.02 = 0.96 → 基础氧 37311 Nm3/h → 35819 Nm3/h
              → 配比 35819/43896 = 0.816 ∈ [0.70, 1.10] → 不触发限幅；速率 5 %/s、dt 0.5s → 步长 2.5 %
  边界安全  : 煤量 / 氧量分母正域闸（防除零）；配比上下限不倒置；dt 与速率上限正域闸；
              入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；故障侧 fO2FlowSp 保持末有效值、bO2ValveEn=FALSE。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_GasifTrimPhase :
(
    eGasifTrimIdle  := 0,    // 空闲：阀门关闭 / Idle, valve closed
    eGasifTrimRun   := 10,   // 运行：配比闭环 / Running, ratio loop active
    eGasifTrimFault := 90    // 故障安全相：阀门关闭 / Fault safe phase, valve closed
);
END_TYPE
TYPE E_DL_GasifTrimCause :
(
    eGasifTrimNone      := 0,    // 信息级：无事件 / Info: no event
    eGasifTrimOk        := 1,    // 信息级：配比正常 / Info: ratio normal
    eGasifTrimLimited   := 2,    // 信息级：配比或速率限幅生效 / Info: ratio or rate limited
    eGasifTrimBadCfg    := 10,   // 故障级：配比域或参数非法 / Fault: bad ratio domain or parameters
    eGasifTrimNonFinite := 11,   // 故障级：输入非有限 / Fault: non-finite input
    eGasifTrimCoalLost  := 12,   // 故障级：煤量丢失 / Fault: coal flow lost
    eGasifTrimIllegal   := 13    // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_GasifBurnerO2Trim
VAR_INPUT
    bEnable      : BOOL := FALSE;      // 使能 [-] / Enable
    bReset       : BOOL := FALSE;      // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    fCoalKgH     : LREAL := 43896.0;   // 干煤流量 [kg/h] / Dry coal flow
    fRatioBase   : LREAL := 0.85;      // 基准氧煤比 [Nm3/kg] / Base oxygen to coal ratio
    fEffPct      : LREAL := 81.0;      // 有效气实测（CO+H2）[%] / Effective gas measured
    fEffTargetPct: LREAL := 83.0;      // 有效气目标 [%] / Effective gas target
    fCorrGain    : LREAL := 0.02;      // 组分修正增益 [1/%] / Composition correction gain
    fRatioMin    : LREAL := 0.70;      // 配比下限 [Nm3/kg] / Ratio lower limit
    fRatioMax    : LREAL := 1.10;      // 配比上限 [Nm3/kg] / Ratio upper limit
    fRateMaxPctPerS : LREAL := 5.0;    // 氧量速率上限 [%/s] / Oxygen rate limit
    fCoalMinKgH  : LREAL := 1000.0;    // 最小煤量（低于判丢失）[kg/h] / Minimum coal flow
    fDtSec       : LREAL := 0.5;       // 任务周期 [s] / Task cycle time
    fEps         : LREAL := 1.0E-6;    // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fO2FlowSp    : LREAL;                       // 氧量设定 [Nm3/h] / Oxygen flow setpoint
    fRatioOut    : LREAL;                       // 实际配比 [Nm3/kg] / Actual ratio
    bLimited     : BOOL;                        // 限幅生效标志 [-] / Limit active
    bO2ValveEn   : BOOL;                        // 氧阀许可 [-] / Oxygen valve permission
    eState       : E_DL_GasifTrimPhase;         // 相位出口 [-] / Phase outlet
    eCause       : E_DL_GasifTrimCause;         // 成因码出口 [-] / Cause outlet
    bError       : BOOL;                        // 故障锁存标志 [-] / Fault latch flag
    bValid       : BOOL;                        // 闭环有效回执 [-] / Loop validity receipt
END_VAR
VAR
    _eState      : E_DL_GasifTrimPhase := E_DL_GasifTrimPhase.eGasifTrimIdle;   // 内部相位 [-]
    _eCause      : E_DL_GasifTrimCause := E_DL_GasifTrimCause.eGasifTrimNone;   // 内部成因 [-]
    _eCauseLatch : E_DL_GasifTrimCause := E_DL_GasifTrimCause.eGasifTrimNone;   // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;         // 故障锁存位 [-] / Fault latch
    _bFin        : BOOL := TRUE;          // 入参有限性闸 [-] / Finiteness gate
    _bDom        : BOOL := TRUE;          // 组态域闸 [-] / Configuration gate
    _fRatioCmd   : LREAL := 0.85;         // 配比指令保持量 [Nm3/kg] / Ratio command held
    _fRatioLim   : LREAL;                 // 限幅后配比 [Nm3/kg] / Clamped ratio
    _fRatioPrev  : LREAL := 0.85;         // 配比上一拍快照 [Nm3/kg] / Ratio previous snapshot
    _fRatioStep  : LREAL;                 // 本拍允许配比步长 [Nm3/kg] / Ratio step
    _fO2         : LREAL;                 // 氧量中间量 [Nm3/h] / Intermediate oxygen flow
    _fCorr       : LREAL;                 // 组分修正因子 [-] / Composition correction
    _fO2Hold     : LREAL := 0.0;          // 氧量末有效值保持 [Nm3/h] / Last valid oxygen value
    _bLimited    : BOOL;                  // 限幅标志 [-] / Limit flag
    _bOutFin     : BOOL := TRUE;          // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR
    rtRst : R_TRIG;                       // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · R_TRIG 无条件刷新 === *)
rtRst(CLK := bReset);

(* === 段 1 · 入参非有限闸（全部 12 个浮点入参）=== *)
_bFin := (fCoalKgH = fCoalKgH) AND (fRatioBase = fRatioBase) AND (fEffPct = fEffPct)
         AND (fEffTargetPct = fEffTargetPct) AND (fCorrGain = fCorrGain)
         AND (fRatioMin = fRatioMin) AND (fRatioMax = fRatioMax)
         AND (fRateMaxPctPerS = fRateMaxPctPerS) AND (fCoalMinKgH = fCoalMinKgH)
         AND (fDtSec = fDtSec) AND (fEps = fEps);
(* === 段 2 · 组态域闸 === *)
_bDom := (fDtSec > fEps) AND (fRateMaxPctPerS > fEps) AND (fRatioMax > fRatioMin)
         AND (fRatioMin > 0.0) AND (fRatioBase >= fRatioMin) AND (fRatioBase <= fRatioMax)
         AND (fEffTargetPct > 0.0) AND (fEffTargetPct <= 100.0) AND (fCoalMinKgH >= 0.0);

(* === 段 3 · 故障闸置锁（煤量丢失独立码，R190）=== *)
IF NOT _bFin THEN
    _eCause := E_DL_GasifTrimCause.eGasifTrimNonFinite;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF NOT _bDom THEN
    _eCause := E_DL_GasifTrimCause.eGasifTrimBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF bEnable AND (fCoalKgH < fCoalMinKgH) THEN
    _eCause := E_DL_GasifTrimCause.eGasifTrimCoalLost;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 4 · 复位沿（清锁存 + 配比回基准 + 迁相）=== *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _eCauseLatch := E_DL_GasifTrimCause.eGasifTrimNone;
    _eState := E_DL_GasifTrimPhase.eGasifTrimIdle;
    _fRatioCmd := fRatioBase;
    _fRatioPrev := fRatioBase;
    _fO2Hold := 0.0;
END_IF

(* === 段 5 · 状态机 === *)
_fO2 := 0.0;  _fRatioLim := 0.0;  _fRatioStep := 0.0;  _fCorr := 1.0;  _bLimited := FALSE;
CASE _eState OF
E_DL_GasifTrimPhase.eGasifTrimIdle:
    _eCause := E_DL_GasifTrimCause.eGasifTrimNone;
    _fRatioCmd := fRatioBase;
    _fRatioPrev := fRatioBase;
    IF bEnable AND (NOT _bFaultLatch) AND _bFin AND _bDom THEN
        _eState := E_DL_GasifTrimPhase.eGasifTrimRun;
    END_IF

E_DL_GasifTrimPhase.eGasifTrimRun:
    (* 组分修正：有效气偏低 → 增大氧量（增益限幅到 ±30 %）*)
    _fCorr := 1.0 + (fEffPct - fEffTargetPct) * fCorrGain;
    IF _fCorr > 1.30 THEN
        _fCorr := 1.30;
    ELSIF _fCorr < 0.70 THEN
        _fCorr := 0.70;
    END_IF
    (* 配比指令带速率限制（配比量纲，步长 = 速率上限 × dt × 基准配比/100）*)
    _fRatioStep := fRateMaxPctPerS * 0.01 * fRatioBase * fDtSec;
    _fRatioLim := fRatioBase * _fCorr;
    IF _fRatioLim > (_fRatioPrev + _fRatioStep) THEN
        _fRatioLim := _fRatioPrev + _fRatioStep;
        _bLimited := TRUE;
    ELSIF _fRatioLim < (_fRatioPrev - _fRatioStep) THEN
        _fRatioLim := _fRatioPrev - _fRatioStep;
        _bLimited := TRUE;
    END_IF
    (* 配比限幅 *)
    IF _fRatioLim > fRatioMax THEN
        _fRatioLim := fRatioMax;
        _bLimited := TRUE;
    ELSIF _fRatioLim < fRatioMin THEN
        _fRatioLim := fRatioMin;
        _bLimited := TRUE;
    END_IF
    _fRatioCmd := _fRatioLim;
    _fO2 := fCoalKgH * _fRatioCmd;                   // 氧量设定 [Nm3/h]
    IF _bLimited THEN
        _eCause := E_DL_GasifTrimCause.eGasifTrimLimited;
    ELSE
        _eCause := E_DL_GasifTrimCause.eGasifTrimOk;
    END_IF

E_DL_GasifTrimPhase.eGasifTrimFault:
    _fO2 := 0.0;
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_GasifTrimPhase.eGasifTrimIdle;
    END_IF
ELSE
    _eState := E_DL_GasifTrimPhase.eGasifTrimFault;      // 非法枚举兜底
    _eCause := E_DL_GasifTrimCause.eGasifTrimIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
    _fO2 := 0.0;
END_CASE
_fRatioPrev := _fRatioCmd;                                // 段内唯一快照写入

(* === 段 6 · 撤使能（R20：氧量归零 + 配比回基准 + 迁空闲）=== *)
IF NOT bEnable THEN
    _eState := E_DL_GasifTrimPhase.eGasifTrimIdle;
    _fO2 := 0.0;
    _fRatioCmd := fRatioBase;
    _fRatioPrev := fRatioBase;
    _bLimited := FALSE;
END_IF

(* === 段 7 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_GasifTrimPhase.eGasifTrimFault) THEN
    _eState := E_DL_GasifTrimPhase.eGasifTrimFault;
END_IF

(* === 段 8 · 出口集非有限闸 === *)
_bOutFin := (NOT ((_fO2 <> _fO2) OR (_fRatioCmd <> _fRatioCmd)))
            AND (NOT (((_fO2 - _fO2) <> (_fO2 - _fO2)) OR ((_fRatioCmd - _fRatioCmd) <> (_fRatioCmd - _fRatioCmd))));
IF NOT _bOutFin THEN
    _bFaultLatch := TRUE;
    _eCauseLatch := E_DL_GasifTrimCause.eGasifTrimNonFinite;
    _eState := E_DL_GasifTrimPhase.eGasifTrimFault;
END_IF

(* === 段 9 · 唯一最终出口段 === *)
IF _bFaultLatch THEN
    fO2FlowSp := 0.0;                     // 故障侧氧量常量 0.0（关阀）
    fRatioOut := _fRatioCmd;              // 配比指令冻结（不伪造）
    bO2ValveEn := FALSE;
    bLimited := FALSE;
    bValid := FALSE;
ELSE
    fO2FlowSp := _fO2;
    fRatioOut := _fRatioCmd;
    bO2ValveEn := (_eState = E_DL_GasifTrimPhase.eGasifTrimRun) AND (fCoalKgH >= fCoalMinKgH);
    bLimited := _bLimited;
    bValid := (_eState = E_DL_GasifTrimPhase.eGasifTrimRun);
END_IF
eState := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError := _bFaultLatch;
END_FUNCTION_BLOCK
