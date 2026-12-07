(*
  Component : FB_DL_GasifSlagWaterGuard
  Category  : DL_Device ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 渣水池液位与捞渣机联锁保护：双液位偏差校验、低低液位停泵、捞渣机堵转跳车。
              双液位偏差 > fLevelDevMax 持续 → 仪表偏差故障；液位 < fLevelLL 持续 → 停泵联锁；
              捞渣机堵转反馈持续 tStuck → 跳车锁存。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : fLevelAMm=850、fLevelBMm=840、fLevelDevMax=30 → 偏差 10 未超限；
              fLevelLL=300、fLevelHH=1200 → 850 在域内；bStuck 持续 5 s（tStuck=5s）→ 跳车
              → 若 fLevelAMm 降到 280 → 低低液位 → 停泵锁存、bGrappleEn=FALSE
  边界安全  : 三个 TON 无条件刷新且 IN 含 NOT .Q（R7/R188）；液位与偏差阈值域闸（倒置即组态故障）；
              采样非有限 → 按最不利侧参与判据（安全侧，不静默放行）；故障侧泵/捞渣机命令 FALSE（常量）。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_GasifSwwPhase :
(
    eGasifSwwIdle  := 0,    // 空闲：设备停 / Idle, equipment stopped
    eGasifSwwRun   := 10,   // 运行：液位与捞渣机监视 / Running, level and grapple watched
    eGasifSwwFault := 90    // 故障安全相：全停 / Fault safe phase, all stopped
);
END_TYPE
TYPE E_DL_GasifSwwCause :
(
    eGasifSwwNone      := 0,    // 信息级：无事件 / Info: no event
    eGasifSwwOk        := 1,    // 信息级：液位正常 / Info: level normal
    eGasifSwwHigh      := 2,    // 信息级：高液位预警 / Info: high level warning
    eGasifSwwBadCfg    := 10,   // 故障级：阈值倒置或非正 / Fault: inverted or non-positive limits
    eGasifSwwNonFinite := 11,   // 故障级：液位采样非有限 / Fault: non-finite level sample
    eGasifSwwDevBad    := 12,   // 故障级：双液位偏差超限 / Fault: level channel deviation
    eGasifSwwPumpStop  := 13,   // 故障级：低低液位停泵 / Fault: low-low level pump stop
    eGasifSwwStuck     := 14,   // 故障级：捞渣机堵转跳车 / Fault: grapple stuck trip
    eGasifSwwIllegal   := 15    // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_GasifSlagWaterGuard
VAR_INPUT
    bEnable      : BOOL := FALSE;      // 使能 [-] / Enable
    bReset       : BOOL := FALSE;      // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    fLevelAMm    : LREAL := 850.0;     // 液位通道 A [mm] / Level channel A
    fLevelBMm    : LREAL := 840.0;     // 液位通道 B [mm] / Level channel B
    bStuckFb     : BOOL := FALSE;      // 捞渣机堵转反馈 [-] / Grapple stuck feedback
    fLevelLLMm   : LREAL := 300.0;     // 低低液位停泵值 [mm] / Low-low level trip
    fLevelHHMm   : LREAL := 1200.0;    // 高高液位报警值 [mm] / High level alarm
    fLevelDevMax : LREAL := 30.0;      // 双通道最大允许偏差 [mm] / Channel deviation limit
    tDev         : TIME := T#3S;       // 偏差判定时长 [s] / Deviation dwell
    tStuck       : TIME := T#5S;       // 堵转判定时长 [s] / Stuck dwell
    fEps         : LREAL := 1.0E-6;    // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    bPumpEn      : BOOL;                       // 渣水泵运行许可 [-] / Slag water pump permission
    bGrappleEn   : BOOL;                       // 捞渣机运行许可 [-] / Grapple permission
    bLevelLLTrip : BOOL;                       // 低低液位停泵锁存 [-] / Low-low trip latch
    bStuckTrip   : BOOL;                       // 堵转跳车锁存 [-] / Stuck trip latch
    bHighWarn    : BOOL;                       // 高液位预警 [-] / High level warning
    fLevelAvgMm  : LREAL;                      // 双通道均值 [mm] / Averaged level
    eState       : E_DL_GasifSwwPhase;         // 相位出口 [-] / Phase outlet
    eCause       : E_DL_GasifSwwCause;         // 成因码出口 [-] / Cause outlet
    bError       : BOOL;                       // 故障锁存标志 [-] / Fault latch flag
    bValid       : BOOL;                       // 保护有效回执 [-] / Guard validity receipt
END_VAR
VAR
    _eState      : E_DL_GasifSwwPhase := E_DL_GasifSwwPhase.eGasifSwwIdle;   // 内部相位 [-]
    _eCause      : E_DL_GasifSwwCause := E_DL_GasifSwwCause.eGasifSwwNone;   // 内部成因 [-]
    _eCauseLatch : E_DL_GasifSwwCause := E_DL_GasifSwwCause.eGasifSwwNone;   // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;    // 故障锁存位 [-] / Fault latch
    _bLLLatch    : BOOL := FALSE;    // 低低液位锁存 [-] / Low-low latch
    _bStuckLatch : BOOL := FALSE;    // 堵转锁存 [-] / Stuck latch
    _bFin        : BOOL := TRUE;     // 采样有限性闸 [-] / Finiteness gate
    _bDom        : BOOL := TRUE;     // 阈值域闸 [-] / Limit gate
    _fDev        : LREAL;            // 双通道偏差 [mm] / Channel deviation
    _fAvg        : LREAL;            // 均值中间量 [mm] / Intermediate average
    _fLevelUse   : LREAL;            // 判据用液位（取两通道较小者，安全侧）[mm] / Level used for criteria
    _bDevIn      : BOOL;             // 偏差计时使能 [-] / Deviation timer enable
    _bStuckIn    : BOOL;             // 堵转计时使能 [-] / Stuck timer enable
END_VAR
VAR
    tonDev   : TON;    // 偏差判定窗 / Deviation window
    tonStuck : TON;    // 堵转判定窗 / Stuck window
    rtRst    : R_TRIG; // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · 两个 TON 与 R_TRIG 无条件刷新（CASE 外，IN 自复位）=== *)
rtRst(CLK := bReset);
_bDevIn := bEnable AND (ABS(fLevelAMm - fLevelBMm) > fLevelDevMax) AND (NOT tonDev.Q);
_bStuckIn := bEnable AND bStuckFb AND (NOT tonStuck.Q);
tonDev(IN := _bDevIn, PT := tDev);
tonStuck(IN := _bStuckIn, PT := tStuck);

(* === 段 1 · 采样非有限闸 + 阈值域闸 === *)
_bFin := (fLevelAMm = fLevelAMm) AND (fLevelBMm = fLevelBMm)
         AND (fLevelLLMm = fLevelLLMm) AND (fLevelHHMm = fLevelHHMm)
         AND (fLevelDevMax = fLevelDevMax) AND (fEps = fEps);
_bDom := (fLevelHHMm > fLevelLLMm) AND (fLevelLLMm >= 0.0) AND (fLevelDevMax > 0.0)
         AND (tDev > T#0S) AND (tStuck > T#0S);
(* 判据用液位：非有限按 0（最不利）参与，禁静默放行 *)
IF _bFin THEN
    IF fLevelAMm <= fLevelBMm THEN
        _fLevelUse := fLevelAMm;
    ELSE
        _fLevelUse := fLevelBMm;
    END_IF
    _fAvg := (fLevelAMm + fLevelBMm) * 0.5;
    _fDev := ABS(fLevelAMm - fLevelBMm);
ELSE
    _fLevelUse := 0.0;                     // 非有限 → 按 0 判低低（安全侧动作）
    _fAvg := 0.0;
    _fDev := 0.0;
END_IF

(* === 段 2 · 故障闸置锁（四成因独立码，R190）=== *)
IF NOT _bFin THEN
    _eCause := E_DL_GasifSwwCause.eGasifSwwNonFinite;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF NOT _bDom THEN
    _eCause := E_DL_GasifSwwCause.eGasifSwwBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF
IF tonDev.Q THEN
    _eCause := E_DL_GasifSwwCause.eGasifSwwDevBad;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF
IF (_fLevelUse < fLevelLLMm) AND bEnable THEN
    _eCause := E_DL_GasifSwwCause.eGasifSwwPumpStop;
    _bLLLatch := TRUE;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF
IF tonStuck.Q THEN
    _eCause := E_DL_GasifSwwCause.eGasifSwwStuck;
    _bStuckLatch := TRUE;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 3 · 复位沿（三锁存同清 + 迁相，R20）=== *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _bLLLatch := FALSE;
    _bStuckLatch := FALSE;
    _eCauseLatch := E_DL_GasifSwwCause.eGasifSwwNone;
    _eState := E_DL_GasifSwwPhase.eGasifSwwIdle;
END_IF

(* === 段 4 · 状态机 === *)
CASE _eState OF
E_DL_GasifSwwPhase.eGasifSwwIdle:
    _eCause := E_DL_GasifSwwCause.eGasifSwwNone;
    IF bEnable AND (NOT _bFaultLatch) AND _bDom AND _bFin THEN
        _eState := E_DL_GasifSwwPhase.eGasifSwwRun;
    END_IF

E_DL_GasifSwwPhase.eGasifSwwRun:
    IF _fLevelUse >= fLevelHHMm THEN
        _eCause := E_DL_GasifSwwCause.eGasifSwwHigh;      // 高液位为信息级预警，不停机
    ELSE
        _eCause := E_DL_GasifSwwCause.eGasifSwwOk;
    END_IF

E_DL_GasifSwwPhase.eGasifSwwFault:
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_GasifSwwPhase.eGasifSwwIdle;
    END_IF
ELSE
    _eState := E_DL_GasifSwwPhase.eGasifSwwFault;         // 非法枚举兜底
    _eCause := E_DL_GasifSwwCause.eGasifSwwIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_CASE

(* === 段 5 · 撤使能（R20：两许可撤销 + 迁空闲）=== *)
IF NOT bEnable THEN
    _eState := E_DL_GasifSwwPhase.eGasifSwwIdle;
    _bLLLatch := FALSE;
    _bStuckLatch := FALSE;
END_IF

(* === 段 6 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_GasifSwwPhase.eGasifSwwFault) THEN
    _eState := E_DL_GasifSwwPhase.eGasifSwwFault;
END_IF

(* === 段 7 · 唯一最终出口段（故障侧许可常量 FALSE）=== *)
IF _bFaultLatch THEN
    bPumpEn := FALSE;
    bGrappleEn := FALSE;
    bHighWarn := FALSE;
    bValid := FALSE;
ELSE
    bPumpEn := (_eState = E_DL_GasifSwwPhase.eGasifSwwRun) AND (_fLevelUse >= fLevelLLMm);
    bGrappleEn := (_eState = E_DL_GasifSwwPhase.eGasifSwwRun);
    bHighWarn := _fLevelUse >= fLevelHHMm;
    bValid := (_eState = E_DL_GasifSwwPhase.eGasifSwwRun);
END_IF
bLevelLLTrip := _bLLLatch;
bStuckTrip := _bStuckLatch;
fLevelAvgMm := _fAvg;
eState := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError := _bFaultLatch;
END_FUNCTION_BLOCK
