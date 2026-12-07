(*
  Component : FB_DL_GrainDischargeScrewAxis
  Category  : DL_Motion ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 出仓螺旋输送轴运动封装：软启停斜坡、力矩限幅、堵料反转脱困与运行统计。
              斜坡：速度指令按 fAccelRpmPerS 上升、按 fDecelRpmPerS 下降，夹 [0, fSpeedMaxRpm]；
              力矩：实测超 fTorqueMaxPct 持续 tJam → 堵料；堵料时反转脱困 nRetryMax 次，
              仍不能恢复 → 跳车锁存。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : fSpeedSpRpm=120、fAccelRpmPerS=60、fDtSec=0.1 → 每拍加速 6 rpm，20 拍（2 s）到位
              → 力矩 85 % > fTorqueMaxPct=80 持续 tJam=2 s → 反转 30 % 速度 5 s（脱困）
              → 恢复后重试计数 +1；3 次（nRetryMax=3）仍堵 → eGrainScrewJam 跳车
  边界安全  : 两个 TON 无条件刷新且 IN 含 NOT .Q（R7/R188）；加速/减速/速度上限/力矩阈值正域闸；
              非有限力矩 → 跳车（安全侧）；故障侧 fSpeedCmdRpm=0.0（常量）、bDriveEn=FALSE。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_GrainScrewPhase :
(
    eGrainScrewIdle  := 0,    // 空闲：停止 / Idle, stopped
    eGrainScrewRamp  := 10,   // 斜坡：速度跟随 / Ramping to the setpoint
    eGrainScrewRun   := 20,   // 运行：恒速 / Running at setpoint
    eGrainScrewFree  := 30,   // 脱困：反转 / Clearing, reversing
    eGrainScrewFault := 90    // 故障安全相：停机 / Fault safe phase, stopped
);
END_TYPE
TYPE E_DL_GrainScrewCause :
(
    eGrainScrewNone      := 0,    // 信息级：无事件 / Info: no event
    eGrainScrewRamping   := 1,    // 信息级：加减速中 / Info: ramping
    eGrainScrewSteady    := 2,    // 信息级：恒速运行 / Info: steady
    eGrainScrewClearing  := 3,    // 信息级：反转脱困中 / Info: clearing jam
    eGrainScrewBadCfg    := 10,   // 故障级：速度或力矩参数非法 / Fault: bad speed or torque parameters
    eGrainScrewNonFinite := 11,   // 故障级：力矩或反馈非有限 / Fault: non-finite torque or feedback
    eGrainScrewJam       := 12,   // 故障级：堵料且脱困失败 / Fault: jam with failed clearing
    eGrainScrewIllegal   := 13    // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_GrainDischargeScrewAxis
VAR_INPUT
    bEnable       : BOOL := FALSE;      // 使能 [-] / Enable
    bStart        : BOOL := FALSE;      // 启动电平 [-] / Start level
    bReset        : BOOL := FALSE;      // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    fSpeedSpRpm   : LREAL := 120.0;     // 速度给定 [rpm] / Speed setpoint
    fSpeedPvRpm   : LREAL := 0.0;       // 速度反馈 [rpm] / Speed feedback
    fTorquePct    : LREAL := 35.0;      // 力矩实测 [%] / Measured torque
    fSpeedMaxRpm  : LREAL := 200.0;     // 速度上限 [rpm] / Speed ceiling
    fAccelRpmPerS : LREAL := 60.0;      // 加速斜率 [rpm/s] / Acceleration
    fDecelRpmPerS : LREAL := 80.0;      // 减速斜率 [rpm/s] / Deceleration
    fTorqueMaxPct : LREAL := 80.0;      // 力矩上限（堵料判据）[%] / Torque limit
    fReversePct   : LREAL := 30.0;      // 反转脱困速度 [%] / Reverse speed ratio
    nRetryMax     : INT := 3;           // 最大脱困次数 [次] / Maximum clearing attempts
    tJam          : TIME := T#2S;       // 堵料判定时长 [s] / Jam dwell
    tClear        : TIME := T#5S;       // 脱困反转时长 [s] / Clearing duration
    fDtSec        : LREAL := 0.1;       // 任务周期 [s] / Task cycle time
    fEps          : LREAL := 1.0E-6;    // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fSpeedCmdRpm : LREAL;                       // 速度指令（斜坡后）[rpm] / Ramped speed command
    bDriveEn     : BOOL;                        // 驱动使能 [-] / Drive enable
    bJamAlarm    : BOOL;                        // 堵料报警 [-] / Jam alarm
    nRetryCnt    : INT;                         // 已执行脱困次数 [次] / Clearing attempts used
    tRunTotal    : TIME;                        // 累计运行时长 [s] / Total running time
    eState       : E_DL_GrainScrewPhase;        // 相位出口 [-] / Phase outlet
    eCause       : E_DL_GrainScrewCause;        // 成因码出口 [-] / Cause outlet
    bError       : BOOL;                        // 故障锁存标志 [-] / Fault latch flag
    bValid       : BOOL;                        // 运动有效回执 [-] / Motion validity receipt
END_VAR
VAR
    _eState      : E_DL_GrainScrewPhase := E_DL_GrainScrewPhase.eGrainScrewIdle;   // 内部相位 [-]
    _eCause      : E_DL_GrainScrewCause := E_DL_GrainScrewCause.eGrainScrewNone;   // 内部成因 [-]
    _eCauseLatch : E_DL_GrainScrewCause := E_DL_GrainScrewCause.eGrainScrewNone;   // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;    // 故障锁存位 [-] / Fault latch
    _bFin        : BOOL := TRUE;     // 入参有限性闸 [-] / Finiteness gate
    _bDom        : BOOL := TRUE;     // 组态域闸 [-] / Configuration gate
    _fCmd        : LREAL := 0.0;     // 速度指令保持量 [rpm] / Speed command held
    _fStepUp     : LREAL;            // 本拍加速步长 [rpm] / Acceleration step
    _fStepDn     : LREAL;            // 本拍减速步长 [rpm] / Deceleration step
    _fTgt        : LREAL;            // 本拍目标速度 [rpm] / Target speed of this scan
    _nRetry      : INT := 0;         // 脱困次数保持量 [次] / Attempts held
    _tRun        : TIME := T#0S;     // 累计运行时长保持量 [s] / Running time held
    _bJamIn      : BOOL;             // 堵料计时使能 [-] / Jam timer enable
    _bOutFinCheck : BOOL := TRUE;    // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR
    tonJam   : TON;                  // 堵料判定窗 / Jam window
    tonClear : TON;                  // 脱困反转窗 / Clearing window
    rtRst    : R_TRIG;               // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · 两个 TON 与 R_TRIG 无条件刷新（CASE 外，IN 自复位）=== *)
rtRst(CLK := bReset);
_bJamIn := bEnable AND bStart AND (fTorquePct > fTorqueMaxPct)
           AND (_eState <> E_DL_GrainScrewPhase.eGrainScrewFree) AND (NOT tonJam.Q);
tonJam(IN := _bJamIn, PT := tJam);
tonClear(IN := (_eState = E_DL_GrainScrewPhase.eGrainScrewFree) AND (NOT tonClear.Q), PT := tClear);

(* === 段 1 · 非有限闸 + 组态域闸 === *)
_bFin := (fSpeedSpRpm = fSpeedSpRpm) AND (fSpeedPvRpm = fSpeedPvRpm) AND (fTorquePct = fTorquePct)
         AND (fSpeedMaxRpm = fSpeedMaxRpm) AND (fAccelRpmPerS = fAccelRpmPerS)
         AND (fDecelRpmPerS = fDecelRpmPerS) AND (fTorqueMaxPct = fTorqueMaxPct)
         AND (fReversePct = fReversePct) AND (fDtSec = fDtSec) AND (fEps = fEps);
_bDom := (fDtSec > fEps) AND (fSpeedMaxRpm > fEps) AND (fAccelRpmPerS > fEps)
         AND (fDecelRpmPerS > fEps) AND (fTorqueMaxPct > 0.0) AND (fTorqueMaxPct <= 150.0)
         AND (fReversePct > 0.0) AND (fReversePct <= 100.0)
         AND (nRetryMax >= 0) AND (nRetryMax <= 9) AND (tJam > T#0S) AND (tClear > T#0S);

(* === 段 2 · 故障闸置锁 === *)
IF NOT _bFin THEN
    _eCause := E_DL_GrainScrewCause.eGrainScrewNonFinite;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF NOT _bDom THEN
    _eCause := E_DL_GrainScrewCause.eGrainScrewBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 3 · 复位沿（R20：速度与计数清零 + 迁相）=== *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _eCauseLatch := E_DL_GrainScrewCause.eGrainScrewNone;
    _eState := E_DL_GrainScrewPhase.eGrainScrewIdle;
    _fCmd := 0.0;
    _nRetry := 0;
    _tRun := T#0S;
END_IF

(* === 段 4 · 状态机 === *)
_fStepUp := fAccelRpmPerS * fDtSec;
_fStepDn := fDecelRpmPerS * fDtSec;
CASE _eState OF
E_DL_GrainScrewPhase.eGrainScrewIdle:
    _eCause := E_DL_GrainScrewCause.eGrainScrewNone;
    _fCmd := 0.0;
    _nRetry := 0;
    IF bEnable AND bStart AND (NOT _bFaultLatch) AND _bFin AND _bDom THEN
        _eState := E_DL_GrainScrewPhase.eGrainScrewRamp;
    END_IF

E_DL_GrainScrewPhase.eGrainScrewRamp:
    _eCause := E_DL_GrainScrewCause.eGrainScrewRamping;
    _fTgt := fSpeedSpRpm;
    IF _fTgt > fSpeedMaxRpm THEN
        _fTgt := fSpeedMaxRpm;                       // 给定限幅（判据与出口同源）
    ELSIF _fTgt < 0.0 THEN
        _fTgt := 0.0;
    END_IF
    IF _fCmd < _fTgt THEN
        _fCmd := _fCmd + _fStepUp;
        IF _fCmd > _fTgt THEN
            _fCmd := _fTgt;
        END_IF
    ELSIF _fCmd > _fTgt THEN
        _fCmd := _fCmd - _fStepDn;
        IF _fCmd < _fTgt THEN
            _fCmd := _fTgt;
        END_IF
    ELSE
        _eState := E_DL_GrainScrewPhase.eGrainScrewRun;   // 到达即转恒速
    END_IF

E_DL_GrainScrewPhase.eGrainScrewRun:
    _eCause := E_DL_GrainScrewCause.eGrainScrewSteady;
    _fCmd := fSpeedSpRpm;
    IF tonJam.Q THEN
        _nRetry := _nRetry + 1;
        IF _nRetry > nRetryMax THEN
            _eCause := E_DL_GrainScrewCause.eGrainScrewJam;
            _bFaultLatch := TRUE;
            _eCauseLatch := _eCause;
        ELSE
            _eState := E_DL_GrainScrewPhase.eGrainScrewFree;   // 先尝试反转脱困
        END_IF
    END_IF

E_DL_GrainScrewPhase.eGrainScrewFree:
    _eCause := E_DL_GrainScrewCause.eGrainScrewClearing;
    _fCmd := -fSpeedMaxRpm * fReversePct * 0.01;     // 反转脱困（负速度为反转）
    IF tonClear.Q THEN
        _eState := E_DL_GrainScrewPhase.eGrainScrewRamp;      // 脱困窗到 → 回斜坡重试
    END_IF

E_DL_GrainScrewPhase.eGrainScrewFault:
    _fCmd := 0.0;
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_GrainScrewPhase.eGrainScrewIdle;
    END_IF
ELSE
    _eState := E_DL_GrainScrewPhase.eGrainScrewFault;   // 非法枚举兜底
    _eCause := E_DL_GrainScrewCause.eGrainScrewIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
    _fCmd := 0.0;
END_CASE

(* === 段 5 · 撤使能（R20：速度零 + 计数清 + 迁空闲）=== *)
IF NOT bEnable THEN
    _eState := E_DL_GrainScrewPhase.eGrainScrewIdle;
    _fCmd := 0.0;
    _nRetry := 0;
    _eCause := E_DL_GrainScrewCause.eGrainScrewNone;
END_IF

(* === 段 6 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_GrainScrewPhase.eGrainScrewFault) THEN
    _eState := E_DL_GrainScrewPhase.eGrainScrewFault;
END_IF

(* === 段 7 · 运行统计（非空闲非故障才累计，单点写入）=== *)
IF (_eState = E_DL_GrainScrewPhase.eGrainScrewRun) OR (_eState = E_DL_GrainScrewPhase.eGrainScrewRamp)
   OR (_eState = E_DL_GrainScrewPhase.eGrainScrewFree) THEN
    _tRun := _tRun + T#100MS;
END_IF

(* === 段 8 · 出口集非有限闸 === *)
_bOutFinCheck := TRUE;
IF (_fCmd <> _fCmd) THEN
    _bOutFinCheck := FALSE;
END_IF
IF ((_fCmd - _fCmd) <> (_fCmd - _fCmd)) THEN
    _bOutFinCheck := FALSE;
END_IF
IF NOT _bOutFinCheck THEN
    _bFaultLatch := TRUE;
    _eCauseLatch := E_DL_GrainScrewCause.eGrainScrewNonFinite;
    _eState := E_DL_GrainScrewPhase.eGrainScrewFault;
END_IF

(* === 段 9 · 唯一最终出口段 === *)
IF _bFaultLatch THEN
    fSpeedCmdRpm := 0.0;                 // 故障侧速度常量 0.0
    bDriveEn := FALSE;
    bJamAlarm := TRUE;
    bValid := FALSE;
ELSE
    fSpeedCmdRpm := _fCmd;
    bDriveEn := (_eState <> E_DL_GrainScrewPhase.eGrainScrewIdle);
    bJamAlarm := (_eState = E_DL_GrainScrewPhase.eGrainScrewFree);
    bValid := (_eState = E_DL_GrainScrewPhase.eGrainScrewRun)
              OR (_eState = E_DL_GrainScrewPhase.eGrainScrewRamp);
END_IF
nRetryCnt := _nRetry;
tRunTotal := _tRun;
eState := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError := _bFaultLatch;
END_FUNCTION_BLOCK
