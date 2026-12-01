(*
  Component : FB_DL_GrainShrinkLossGuard
  Category  : DL_Base ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C1
  Function  : 储藏损耗与干物质损失监视：按出入库计量差与水分修正折算损耗率，超限报警。
              入库干物质 = 入库量 × (1 − 入库水分)；出库干物质 = 出库量 × (1 − 出库水分)；
              干物质损失率 = (入库干物质 − 出库干物质) / 入库干物质 × 100；超 fLossMaxPct 报警。
  溯源      : clean-room 自研（本轮无开源溯源）。
  量纲系数  : 计量 [kg]；水分 [%]（1% = 0.01 比值）；损耗率 [%]；干物质单位 [kg]。
  典型算例  : 入库 1000000 kg @ 14.5 %、出库 965000 kg @ 13.2 %、fLossMaxPct=0.5
              → 入库干物质 = 855000 kg；出库干物质 = 837620 kg
              → 干物质损失率 = 2.03 % > 0.5 % → bLossAlarm=TRUE（蒸发失水不计入干物质损失）
  边界安全  : 入库量正域闸（分母）；水分 (0,100) 域闸；出库量非负；入参全集非有限双判；
              故障侧 fLossPct 与 fDryInKg 一律 0.0（常量安全侧），报警位 FALSE（不伪造报警）。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_GrainLossPhase :
(
    eGrainLossIdle  := 0,    // 空闲：未核算 / Idle, no accounting
    eGrainLossWatch := 10,   // 监视：持续核算 / Watching, accounting active
    eGrainLossFault := 90    // 故障安全相：核算冻结 / Fault safe phase, accounting frozen
);
END_TYPE
TYPE E_DL_GrainLossCause :
(
    eGrainLossNone      := 0,    // 信息级：无事件 / Info: no event
    eGrainLossOk        := 1,    // 信息级：损耗在限内 / Info: loss within limit
    eGrainLossExceed    := 2,    // 信息级：损耗超限报警 / Info: loss beyond the limit
    eGrainLossBadCfg    := 10,   // 故障级：限值或水分域非法 / Fault: bad limit or moisture domain
    eGrainLossNonFinite := 11,   // 故障级：计量或水分非有限 / Fault: non-finite weight or moisture
    eGrainLossIllegal   := 12    // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_GrainShrinkLossGuard
VAR_INPUT
    bEnable     : BOOL := FALSE;      // 使能 [-] / Enable
    bReset      : BOOL := FALSE;      // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    fInKg       : LREAL := 1000000.0; // 入库计量量 [kg] / Inbound weight
    fOutKg      : LREAL := 965000.0;  // 出库计量量 [kg] / Outbound weight
    fInMcPct    : LREAL := 14.5;      // 入库水分 [%] / Inbound moisture
    fOutMcPct   : LREAL := 13.2;      // 出库水分 [%] / Outbound moisture
    fLossMaxPct : LREAL := 0.5;       // 干物质损失率报警上限 [%] / Dry matter loss limit
    fEps        : LREAL := 1.0E-6;    // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fDryInKg    : LREAL;                    // 入库干物质 [kg] / Inbound dry matter
    fDryOutKg   : LREAL;                    // 出库干物质 [kg] / Outbound dry matter
    fLossPct    : LREAL;                    // 干物质损失率 [%] / Dry matter loss ratio
    bLossAlarm  : BOOL;                     // 损耗超限报警 [-] / Loss alarm
    eState      : E_DL_GrainLossPhase;      // 相位出口 [-] / Phase outlet
    eCause      : E_DL_GrainLossCause;      // 成因码出口 [-] / Cause outlet
    bError      : BOOL;                     // 故障标志 [-] / Fault flag
    bValid      : BOOL;                     // 核算有效回执 [-] / Accounting validity receipt
END_VAR
VAR
    _eState      : E_DL_GrainLossPhase := E_DL_GrainLossPhase.eGrainLossIdle;   // 内部相位 [-]
    _eCause      : E_DL_GrainLossCause := E_DL_GrainLossCause.eGrainLossNone;   // 内部成因 [-]
    _eCauseLatch : E_DL_GrainLossCause := E_DL_GrainLossCause.eGrainLossNone;   // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;    // 故障锁存位 [-] / Fault latch
    _bFin        : BOOL := TRUE;     // 入参有限性闸 [-] / Finiteness gate
    _bDom        : BOOL := TRUE;     // 入参域闸 [-] / Domain gate
    _fDryIn      : LREAL;            // 入库干物质中间量 [kg] / Intermediate inbound dry matter
    _fDryOut     : LREAL;            // 出库干物质中间量 [kg] / Intermediate outbound dry matter
    _fLoss       : LREAL;            // 损失率中间量 [%] / Intermediate loss ratio
    _bAlarm      : BOOL;             // 报警中间位 [-] / Intermediate alarm
END_VAR
VAR CONSTANT
    DL_GSL_PCT2R  : LREAL := 0.01;   // 百分比到比值 [-] / Percent to ratio
    DL_GSL_PCT100 : LREAL := 100.0;  // 比值到百分比 [-] / Ratio to percent
END_VAR
VAR
    rtRst : R_TRIG;                  // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · R_TRIG 无条件刷新 === *)
rtRst(CLK := bReset);

(* === 段 1 · 非有限闸 + 域闸 === *)
_bFin := (fInKg = fInKg) AND (fOutKg = fOutKg) AND (fInMcPct = fInMcPct)
         AND (fOutMcPct = fOutMcPct) AND (fLossMaxPct = fLossMaxPct) AND (fEps = fEps);
_bDom := (fInKg > fEps) AND (fOutKg >= 0.0) AND (fLossMaxPct >= 0.0)
         AND (fInMcPct > 0.0) AND (fInMcPct < 100.0)
         AND (fOutMcPct > 0.0) AND (fOutMcPct < 100.0);

(* === 段 2 · 故障闸置锁 === *)
IF NOT _bFin THEN
    _eCause := E_DL_GrainLossCause.eGrainLossNonFinite;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF NOT _bDom THEN
    _eCause := E_DL_GrainLossCause.eGrainLossBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 3 · 复位沿（清锁存 + 迁相）=== *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _eCauseLatch := E_DL_GrainLossCause.eGrainLossNone;
    _eState := E_DL_GrainLossPhase.eGrainLossIdle;
END_IF

(* === 段 4 · 主算式（干物质口径，分母已闸）=== *)
_fDryIn := 0.0;  _fDryOut := 0.0;  _fLoss := 0.0;  _bAlarm := FALSE;
IF _bFin AND _bDom THEN
    _fDryIn  := fInKg * (1.0 - fInMcPct * DL_GSL_PCT2R);      // 入库干物质 [kg]
    _fDryOut := fOutKg * (1.0 - fOutMcPct * DL_GSL_PCT2R);    // 出库干物质 [kg]
    _fLoss   := (_fDryIn - _fDryOut) * DL_GSL_PCT100 / _fDryIn;  // 损失率 [%]
    _bAlarm  := _fLoss > fLossMaxPct;                         // 判据取原始损失率
END_IF

(* === 段 5 · 状态机 === *)
CASE _eState OF
E_DL_GrainLossPhase.eGrainLossIdle:
    _eCause := E_DL_GrainLossCause.eGrainLossNone;
    IF bEnable AND (NOT _bFaultLatch) AND _bFin AND _bDom THEN
        _eState := E_DL_GrainLossPhase.eGrainLossWatch;
    END_IF

E_DL_GrainLossPhase.eGrainLossWatch:
    IF _bAlarm THEN
        _eCause := E_DL_GrainLossCause.eGrainLossExceed;      // 信息级报警，不锁存故障
    ELSE
        _eCause := E_DL_GrainLossCause.eGrainLossOk;
    END_IF

E_DL_GrainLossPhase.eGrainLossFault:
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_GrainLossPhase.eGrainLossIdle;
    END_IF
ELSE
    _eState := E_DL_GrainLossPhase.eGrainLossFault;           // 非法枚举兜底
    _eCause := E_DL_GrainLossCause.eGrainLossIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_CASE

(* === 段 6 · 撤使能（R20：核算冻结 + 迁空闲）=== *)
IF NOT bEnable THEN
    _eState := E_DL_GrainLossPhase.eGrainLossIdle;
    _bAlarm := FALSE;
END_IF

(* === 段 7 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_GrainLossPhase.eGrainLossFault) THEN
    _eState := E_DL_GrainLossPhase.eGrainLossFault;
END_IF

(* === 段 8 · 唯一最终出口段（故障侧实值常量 0.0，报警位 FALSE）=== *)
IF _bFaultLatch THEN
    fDryInKg := 0.0;
    fDryOutKg := 0.0;
    fLossPct := 0.0;
    bLossAlarm := FALSE;
    bValid := FALSE;
ELSE
    fDryInKg := _fDryIn;
    fDryOutKg := _fDryOut;
    fLossPct := _fLoss;
    bLossAlarm := _bAlarm;
    bValid := (_eState = E_DL_GrainLossPhase.eGrainLossWatch);
END_IF
eState := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError := _bFaultLatch;
END_FUNCTION_BLOCK
