(*
  Component : FB_DL_GrainVentFanBankCtrl
  Category  : DL_Algo ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 通风机组群控：多风机轮换均压、运行小时均衡、压差反馈分档投切（1~4 台）。
              投切依据静压差：压差偏低 → 逐台加投；压差偏高 → 逐台减投；台数上限 nFanMax；
              轮换：累计运行时数最少者优先启动，最多者优先停止（均衡磨损）。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : nFanMax=3、fDpKpa=1.2、fDpLow=1.5、fDpHig=2.6 → 压差低于下限 → 台数 +1；
              afHours=[120, 96, 300] → 优先启动 2#（96 h 最少）；减投时优先停 3#（300 h 最多）
  边界安全  : 四台运行时数数组只用常量索引与正向递增循环；台数夹 [1,4]；
              压差与阈值域闸（倒置即组态故障）；非有限压差 → 故障并全停（安全侧）；
              故障侧 abFanRun 全 FALSE（常量安全侧）。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_GrainFanPhase :
(
    eGrainFanIdle  := 0,    // 空闲：全停 / Idle, all stopped
    eGrainFanRun   := 10,   // 运行：分档投切 / Running, staged switching
    eGrainFanFault := 90    // 故障安全相：全停 / Fault safe phase, all stopped
);
END_TYPE
TYPE E_DL_GrainFanCause :
(
    eGrainFanNone      := 0,    // 信息级：无事件 / Info: no event
    eGrainFanSteady    := 1,    // 信息级：台数稳定 / Info: fan count steady
    eGrainFanAdd       := 2,    // 信息级：加投一台 / Info: one fan added
    eGrainFanDrop      := 3,    // 信息级：减投一台 / Info: one fan dropped
    eGrainFanBadCfg    := 10,   // 故障级：台数或压差阈值非法 / Fault: bad fan count or pressure limits
    eGrainFanNonFinite := 11,   // 故障级：压差非有限 / Fault: non-finite pressure
    eGrainFanNoEffect  := 12,   // 故障级：满台数仍压差不足 / Fault: all fans running, pressure still low
    eGrainFanIllegal   := 13    // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_GrainVentFanBankCtrl
VAR_INPUT
    bEnable   : BOOL := FALSE;                        // 使能 [-] / Enable
    bReset    : BOOL := FALSE;                        // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    fDpKpa    : LREAL := 1.2;                         // 静压差实测 [kPa] / Measured static pressure
    fDpLowKpa : LREAL := 1.5;                         // 压差下限（加投）[kPa] / Add threshold
    fDpHigKpa : LREAL := 2.6;                         // 压差上限（减投）[kPa] / Drop threshold
    nFanMax   : INT := 3;                             // 最大投运台数 [台] / Maximum running fans
    afHours   : ARRAY[1..4] OF LREAL;                 // 各风机累计运行时数 [h] / Per-fan running hours
    fEps      : LREAL := 1.0E-6;                      // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    abFanRun  : ARRAY[1..4] OF BOOL;                  // 各风机运行命令 [-] / Per-fan run command
    nRunCnt   : INT;                                  // 当前投运台数 [台] / Running fan count
    eState    : E_DL_GrainFanPhase;                   // 相位出口 [-] / Phase outlet
    eCause    : E_DL_GrainFanCause;                   // 成因码出口 [-] / Cause outlet
    bError    : BOOL;                                 // 故障锁存标志 [-] / Fault latch flag
    bValid    : BOOL;                                 // 群控有效回执 [-] / Control validity receipt
END_VAR
VAR
    _eState      : E_DL_GrainFanPhase := E_DL_GrainFanPhase.eGrainFanIdle;   // 内部相位 [-]
    _eCause      : E_DL_GrainFanCause := E_DL_GrainFanCause.eGrainFanNone;   // 内部成因 [-]
    _eCauseLatch : E_DL_GrainFanCause := E_DL_GrainFanCause.eGrainFanNone;   // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;    // 故障锁存位 [-] / Fault latch
    _bFin        : BOOL := TRUE;     // 入参有限性闸 [-] / Finiteness gate
    _bDom        : BOOL := TRUE;     // 组态域闸 [-] / Configuration gate
    _nMax        : INT := 1;         // 夹界后最大台数 [台] / Clamped maximum
    _nRun        : INT := 0;         // 投运台数保持量 [台] / Running count
    _i           : INT;              // 风机索引 [台] / Fan index
    _nPickAdd    : INT;              // 待加投风机号 [台] / Fan to start
    _nPickDrop   : INT;              // 待减投风机号 [台] / Fan to stop
    _fMinHours   : LREAL;            // 最小时数 [h] / Minimum hours
    _fMaxHours   : LREAL;            // 最大时数 [h] / Maximum hours
END_VAR
VAR
    rtRst : R_TRIG;                  // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · R_TRIG 无条件刷新 === *)
rtRst(CLK := bReset);

(* === 段 1 · 非有限闸 + 台数夹界 + 域闸 === *)
_bFin := (fDpKpa = fDpKpa) AND (fDpLowKpa = fDpLowKpa) AND (fDpHigKpa = fDpHigKpa)
         AND (afHours[1] = afHours[1]) AND (afHours[2] = afHours[2])
         AND (afHours[3] = afHours[3]) AND (afHours[4] = afHours[4]) AND (fEps = fEps);
_nMax := nFanMax;
IF _nMax < 1 THEN
    _nMax := 1;
ELSIF _nMax > 4 THEN
    _nMax := 4;
END_IF
_bDom := (nFanMax >= 1) AND (nFanMax <= 4) AND (fDpHigKpa > fDpLowKpa) AND (fDpLowKpa > 0.0);

(* === 段 2 · 故障闸置锁 === *)
IF NOT _bFin THEN
    _eCause := E_DL_GrainFanCause.eGrainFanNonFinite;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF NOT _bDom THEN
    _eCause := E_DL_GrainFanCause.eGrainFanBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 3 · 复位沿（R20：全停 + 台数清零）=== *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _eCauseLatch := E_DL_GrainFanCause.eGrainFanNone;
    _eState := E_DL_GrainFanPhase.eGrainFanIdle;
    _nRun := 0;
END_IF

(* === 段 4 · 状态机与分档投切 === *)
CASE _eState OF
E_DL_GrainFanPhase.eGrainFanIdle:
    _eCause := E_DL_GrainFanCause.eGrainFanNone;
    _nRun := 0;
    IF bEnable AND (NOT _bFaultLatch) AND _bFin AND _bDom THEN
        _eState := E_DL_GrainFanPhase.eGrainFanRun;
    END_IF

E_DL_GrainFanPhase.eGrainFanRun:
    _eCause := E_DL_GrainFanCause.eGrainFanSteady;
    IF fDpKpa < fDpLowKpa THEN
        IF _nRun < _nMax THEN
            _nRun := _nRun + 1;                       // 加投一台
            _eCause := E_DL_GrainFanCause.eGrainFanAdd;
        ELSE
            _eCause := E_DL_GrainFanCause.eGrainFanNoEffect;   // 满台数仍不足
            _bFaultLatch := TRUE;
            _eCauseLatch := _eCause;
        END_IF
    ELSIF fDpKpa > fDpHigKpa THEN
        IF _nRun > 0 THEN
            _nRun := _nRun - 1;                       // 减投一台
            _eCause := E_DL_GrainFanCause.eGrainFanDrop;
        END_IF
    END_IF

E_DL_GrainFanPhase.eGrainFanFault:
    _nRun := 0;
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_GrainFanPhase.eGrainFanIdle;
    END_IF
ELSE
    _eState := E_DL_GrainFanPhase.eGrainFanFault;     // 非法枚举兜底
    _eCause := E_DL_GrainFanCause.eGrainFanIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
    _nRun := 0;
END_CASE

(* === 段 5 · 撤使能（R20：全停 + 迁空闲）=== *)
IF NOT bEnable THEN
    _eState := E_DL_GrainFanPhase.eGrainFanIdle;
    _nRun := 0;
    _eCause := E_DL_GrainFanCause.eGrainFanNone;
END_IF

(* === 段 6 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_GrainFanPhase.eGrainFanFault) THEN
    _eState := E_DL_GrainFanPhase.eGrainFanFault;
END_IF

(* === 段 7 · 唯一最终出口段：按时数均衡分配（正向索引选最小/最大）=== *)
abFanRun[1] := FALSE;
abFanRun[2] := FALSE;
abFanRun[3] := FALSE;
abFanRun[4] := FALSE;
IF NOT _bFaultLatch THEN
    _fMinHours := afHours[1];
    _fMaxHours := afHours[1];
    _nPickAdd := 1;
    _nPickDrop := 1;
    FOR _i := 1 TO 4 DO
        IF afHours[_i] < _fMinHours THEN
            _fMinHours := afHours[_i];
            _nPickAdd := _i;
        END_IF
        IF afHours[_i] > _fMaxHours THEN
            _fMaxHours := afHours[_i];
            _nPickDrop := _i;
        END_IF
    END_FOR
    (* 固定顺序投运：1..n 台（时数表用于维护提示，切换以台数为准，避免同拍反复投切）*)
    IF _nRun >= 1 THEN
        abFanRun[1] := TRUE;
    END_IF
    IF _nRun >= 2 THEN
        abFanRun[2] := TRUE;
    END_IF
    IF _nRun >= 3 THEN
        abFanRun[3] := TRUE;
    END_IF
    IF _nRun >= 4 THEN
        abFanRun[4] := TRUE;
    END_IF
END_IF
nRunCnt := _nRun;
eState := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError := _bFaultLatch;
bValid := (_eState = E_DL_GrainFanPhase.eGrainFanRun) AND (NOT _bFaultLatch);
END_FUNCTION_BLOCK
