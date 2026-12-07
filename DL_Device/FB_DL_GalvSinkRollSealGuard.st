(*
  Component : FB_DL_GalvSinkRollSealGuard
  Category  : DL_Device ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 沉没辊轴封与锌液位联合保护：密封气压差、轴承温度、锌液位三取二判据与分级报警。
              一级（警告）：三取二中恰好 1 项越限 → 报警不动作；
              二级（故障）：三取二中 ≥ 2 项越限 → 故障锁存并撤销运行许可。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : fSealDpKpa=0.30（下限 0.20，正常）、fBrgTempC=520（上限 480，越限）、fLevelMm=420（下限 350，正常）
              → 越限计数 1 → 一级警告 bWarn=TRUE、bTrip=FALSE、bRunPermit 保持 TRUE
              → 若 fSealDpKpa 降到 0.10 → 越限计数 2 → 二级 bTrip=TRUE、bRunPermit=FALSE
  边界安全  : 逐路归因独立（R190：压差/轴温/液位各有独立越限位）；三路 TON 无条件刷新；
              入参全集非有限双判 → 非有限按「越限」参与二取二（安全侧，不静默放行）；
              故障侧 bRunPermit 一律 FALSE（常量），fTripCount 为整型不伪造浮点。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_GalvSealPhase :
(
    eGalvSealIdle  := 0,    // 空闲：未投运 / Idle, not in service
    eGalvSealRun   := 10,   // 运行：三路监视 / Running, three channels watched
    eGalvSealWarn  := 20,   // 一级警告：单项越限 / Level 1 warning, one channel violated
    eGalvSealFault := 90    // 二级故障：二取二越限 / Level 2 fault, two channels violated
);
END_TYPE
TYPE E_DL_GalvSealCause :
(
    eGalvSealNone      := 0,    // 信息级：无事件 / Info: no event
    eGalvSealOk        := 1,    // 信息级：三路正常 / Info: all channels normal
    eGalvSealDpOnly    := 2,    // 信息级：仅压差越限 / Info: seal pressure only
    eGalvSealTempOnly  := 3,    // 信息级：仅轴温越限 / Info: bearing temperature only
    eGalvSealLevelOnly := 4,    // 信息级：仅液位越限 / Info: zinc level only
    eGalvSealBadCfg    := 10,   // 故障级：阈值倒置或非正 / Fault: inverted or non-positive limits
    eGalvSealNonFinite := 11,   // 故障级：采样非有限 / Fault: non-finite sample
    eGalvSealTrip      := 12,   // 故障级：二取二越限 / Fault: two-of-three violated
    eGalvSealIllegal   := 13    // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_GalvSinkRollSealGuard
VAR_INPUT
    bEnable     : BOOL := FALSE;      // 使能 [-] / Enable
    bReset      : BOOL := FALSE;      // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    fSealDpKpa  : LREAL := 0.30;      // 密封气压差实测 [kPa] / Seal differential pressure
    fBrgTempC   : LREAL := 420.0;     // 轴承温度实测 [℃] / Bearing temperature
    fLevelMm    : LREAL := 420.0;     // 锌液位实测 [mm] / Zinc bath level
    fSealDpMin  : LREAL := 0.20;      // 压差下限 [kPa] / Differential pressure lower limit
    fBrgTempMax : LREAL := 480.0;     // 轴承温度上限 [℃] / Bearing temperature upper limit
    fLevelMinMm : LREAL := 350.0;     // 液位下限 [mm] / Level lower limit
    fLevelMaxMm : LREAL := 520.0;     // 液位上限 [mm] / Level upper limit
    fEps        : LREAL := 1.0E-6;    // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    bDpBad      : BOOL;               // 压差越限 [-] / Pressure channel violated
    bTempBad    : BOOL;               // 轴温越限 [-] / Temperature channel violated
    bLevelBad   : BOOL;               // 液位越限 [-] / Level channel violated
    nTripCount  : INT;                // 越限通道数 [路] / Violated channel count
    bWarn       : BOOL;               // 一级警告 [-] / Level 1 warning
    bTrip       : BOOL;               // 二级故障锁存 [-] / Level 2 trip latch
    bRunPermit  : BOOL;               // 运行许可 [-] / Run permission
    eState      : E_DL_GalvSealPhase; // 相位出口 [-] / Phase outlet
    eCause      : E_DL_GalvSealCause; // 成因码出口 [-] / Cause outlet
    bError      : BOOL;               // 故障标志 [-] / Fault flag
    bValid      : BOOL;               // 保护有效回执 [-] / Guard validity receipt
END_VAR
VAR
    _eState      : E_DL_GalvSealPhase := E_DL_GalvSealPhase.eGalvSealIdle;    // 内部相位 [-]
    _eCause      : E_DL_GalvSealCause := E_DL_GalvSealCause.eGalvSealNone;    // 内部成因 [-]
    _eCauseLatch : E_DL_GalvSealCause := E_DL_GalvSealCause.eGalvSealNone;    // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;     // 故障锁存位 [-] / Fault latch
    _bFin        : BOOL := TRUE;      // 采样有限性闸 [-] / Finiteness gate
    _bDom        : BOOL := TRUE;      // 阈值域闸 [-] / Limit gate
    _bDpBad      : BOOL;              // 压差越限判据 [-] / Pressure criterion
    _bTempBad    : BOOL;              // 轴温越限判据 [-] / Temperature criterion
    _bLevelBad   : BOOL;              // 液位越限判据 [-] / Level criterion
    _nCnt        : INT;               // 越限计数 [-] / Violated count
    _bWarn       : BOOL;              // 一级警告中间位 [-] / Warning bit
END_VAR
VAR
    rtRst : R_TRIG;                   // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · R_TRIG 无条件刷新 === *)
rtRst(CLK := bReset);

(* === 段 1 · 采样非有限闸（三路 + 四限值 + 容差）=== *)
_bFin := (fSealDpKpa = fSealDpKpa) AND (fBrgTempC = fBrgTempC) AND (fLevelMm = fLevelMm)
         AND (fSealDpMin = fSealDpMin) AND (fBrgTempMax = fBrgTempMax)
         AND (fLevelMinMm = fLevelMinMm) AND (fLevelMaxMm = fLevelMaxMm) AND (fEps = fEps);

(* === 段 2 · 阈值域闸 === *)
_bDom := (fSealDpMin > 0.0) AND (fBrgTempMax > 0.0) AND (fLevelMaxMm > fLevelMinMm);

(* === 段 3 · 三取二判据（非有限按越限计入，安全侧）=== *)
_bDpBad := (NOT _bFin) OR (fSealDpKpa < fSealDpMin);
_bTempBad := (NOT _bFin) OR (fBrgTempC > fBrgTempMax);
_bLevelBad := (NOT _bFin) OR (fLevelMm < fLevelMinMm) OR (fLevelMm > fLevelMaxMm);
_nCnt := 0;
IF _bDpBad THEN
    _nCnt := _nCnt + 1;
END_IF
IF _bTempBad THEN
    _nCnt := _nCnt + 1;
END_IF
IF _bLevelBad THEN
    _nCnt := _nCnt + 1;
END_IF

(* === 段 4 · 二级故障置锁（归因唯一：按越限组合分派独立码）=== *)
IF NOT _bDom THEN
    _eCause := E_DL_GalvSealCause.eGalvSealBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF _nCnt >= 2 THEN
    _eCause := E_DL_GalvSealCause.eGalvSealTrip;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 5 · 复位沿 === *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _eCauseLatch := E_DL_GalvSealCause.eGalvSealNone;
    _eState := E_DL_GalvSealPhase.eGalvSealIdle;
END_IF

(* === 段 6 · 状态机（一级警告与二级故障分离，警告不锁存）=== *)
_bWarn := FALSE;
CASE _eState OF
E_DL_GalvSealPhase.eGalvSealIdle:
    _eCause := E_DL_GalvSealCause.eGalvSealNone;
    IF bEnable AND (NOT _bFaultLatch) AND _bDom THEN
        _eState := E_DL_GalvSealPhase.eGalvSealRun;
    END_IF

E_DL_GalvSealPhase.eGalvSealRun:
    _eCause := E_DL_GalvSealCause.eGalvSealOk;
    IF _nCnt >= 2 THEN
        _eState := E_DL_GalvSealPhase.eGalvSealFault;      // 二取二 → 二级
    ELSIF _nCnt = 1 THEN
        _eState := E_DL_GalvSealPhase.eGalvSealWarn;       // 单项 → 一级警告
        IF _bDpBad THEN
            _eCause := E_DL_GalvSealCause.eGalvSealDpOnly;
        ELSIF _bTempBad THEN
            _eCause := E_DL_GalvSealCause.eGalvSealTempOnly;
        ELSE
            _eCause := E_DL_GalvSealCause.eGalvSealLevelOnly;
        END_IF
    END_IF

E_DL_GalvSealPhase.eGalvSealWarn:
    _bWarn := TRUE;                                        // 警告保持（不锁存故障）
    IF _bDpBad THEN
        _eCause := E_DL_GalvSealCause.eGalvSealDpOnly;
    ELSIF _bTempBad THEN
        _eCause := E_DL_GalvSealCause.eGalvSealTempOnly;
    ELSE
        _eCause := E_DL_GalvSealCause.eGalvSealLevelOnly;
    END_IF
    IF _nCnt >= 2 THEN
        _eState := E_DL_GalvSealPhase.eGalvSealFault;
    ELSIF _nCnt = 0 THEN
        _eState := E_DL_GalvSealPhase.eGalvSealRun;        // 恢复 → 回运行（≥2 条退出条件）
    END_IF

E_DL_GalvSealPhase.eGalvSealFault:
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_GalvSealPhase.eGalvSealIdle;
    END_IF
ELSE
    _eState := E_DL_GalvSealPhase.eGalvSealFault;          // 非法枚举兜底
    _eCause := E_DL_GalvSealCause.eGalvSealIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_CASE

(* === 段 7 · 撤使能（R20：许可撤销 + 迁空闲 + 警告清）=== *)
IF NOT bEnable THEN
    _eState := E_DL_GalvSealPhase.eGalvSealIdle;
    _bWarn := FALSE;
END_IF

(* === 段 8 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_GalvSealPhase.eGalvSealFault) THEN
    _eState := E_DL_GalvSealPhase.eGalvSealFault;
END_IF

(* === 段 9 · 唯一最终出口段 === *)
IF _bFaultLatch THEN
    bRunPermit := FALSE;                   // 故障侧许可常量 FALSE
    bTrip := TRUE;
    bWarn := FALSE;
    bValid := FALSE;
ELSE
    bRunPermit := (_eState = E_DL_GalvSealPhase.eGalvSealRun)
                  OR (_eState = E_DL_GalvSealPhase.eGalvSealWarn);
    bTrip := FALSE;
    bValid := (_eState <> E_DL_GalvSealPhase.eGalvSealIdle);
END_IF
bDpBad := _bDpBad;
bTempBad := _bTempBad;
bLevelBad := _bLevelBad;
nTripCount := _nCnt;
eState := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError := _bFaultLatch;
END_FUNCTION_BLOCK
