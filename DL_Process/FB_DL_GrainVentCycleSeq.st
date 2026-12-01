(*
  Component : FB_DL_GrainVentCycleSeq
  Category  : DL_Process ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C3
  Function  : 分阶段通风周期状态机：预通风 → 主通风 → 间歇 → 降温 → 停机共 4 个运行相；
              步号与相一一对应（1 预通风 / 2 主通风 / 3 间歇 / 4 降温，R102-8）；
              含通风窗口失效中断与续行（窗口失效 → 中断相，窗口恢复 → 从断点续行，窗内已历时长回填）。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : tPre=300s、tMain=1800s、tPause=600s、tCool=900s，步号 1..4 与相一一对应
              → 第 2 步（主通风）执行到 900 s 时 bWindowOk 掉 FALSE → 进 eGrainVentHold，
                风机停、断点步号 2 与已历 900 s 一并保存
              → bWindowOk 恢复 → 从第 2 步续行，主通风窗按 tMain − 900 s = 900 s 预置
                （不再重计 1800 s，R102-6）
  边界安全  : 五个 TON 全在 CASE 外无条件刷新且 IN 含 NOT .Q（R7/R188）；零窗即组态故障；
              窗口失效与风机反馈丢失在 CASE 外统一判、三个运行相共用同一路中断处理（R102-7）；
              中断相风机命令为 FALSE（常量安全侧），断点步号与已历时长以 INT 保存不伪造；
              故障侧风机命令全 FALSE；中断相与故障相分离（R190 独立成因码）。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_GrainVentPhase :
(
    eGrainVentIdle  := 0,    // 空闲 / Idle
    eGrainVentPre   := 10,   // 预通风 / Pre-ventilation
    eGrainVentMain  := 20,   // 主通风 / Main ventilation
    eGrainVentPause := 30,   // 间歇 / Pause
    eGrainVentCool  := 40,   // 降温 / Cooling
    eGrainVentHold  := 50,   // 窗口失效中断（可续行）/ Interrupted by window loss, resumable
    eGrainVentDone  := 60,   // 完成单拍脉冲 / Done pulse
    eGrainVentFault := 90    // 故障安全相 / Fault safe phase
);
END_TYPE
TYPE E_DL_GrainVentCause :
(
    eGrainVentNone      := 0,    // 信息级：无事件 / Info: no event
    eGrainVentPrewarming:= 1,    // 信息级：预通风中 / Info: pre-ventilating
    eGrainVentMaining   := 2,    // 信息级：主通风中 / Info: main ventilation
    eGrainVentPausing   := 3,    // 信息级：间歇中 / Info: pausing
    eGrainVentCooling   := 4,    // 信息级：降温中 / Info: cooling
    eGrainVentHoldCode  := 5,    // 信息级：窗口失效中断 / Info: interrupted by window loss
    eGrainVentCycleOk   := 6,    // 信息级：周期完成 / Info: cycle completed
    eGrainVentBadCfg    := 10,   // 故障级：时限参数非法 / Fault: bad time limits
    eGrainVentPreTo     := 11,   // 故障级：预通风超时 / Fault: pre-vent timeout
    eGrainVentMainTo    := 12,   // 故障级：主通风超时 / Fault: main vent timeout
    eGrainVentPauseTo   := 13,   // 故障级：间歇超时 / Fault: pause timeout
    eGrainVentCoolTo    := 14,   // 故障级：降温超时 / Fault: cooling timeout
    eGrainVentHoldOver  := 15,   // 故障级：中断超时未恢复窗口 / Fault: interruption too long
    eGrainVentIllegal   := 16    // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_GrainVentCycleSeq
VAR_INPUT
    bEnable    : BOOL := FALSE;      // 使能 [-] / Enable
    bStart     : BOOL := FALSE;      // 启动（上升沿）[-] / Start rising edge
    bReset     : BOOL := FALSE;      // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    bWindowOk  : BOOL := FALSE;      // 通风窗口适宜（外部判定）[-] / Ventilation window valid
    bFanFb     : BOOL := TRUE;       // 风机运行反馈（联锁条件）[-] / Fan running feedback
    tPre       : TIME := T#300S;     // 预通风时长窗 [s] / Pre-vent window
    tMain      : TIME := T#1800S;    // 主通风时长窗 [s] / Main vent window
    tPause     : TIME := T#600S;     // 间歇时长窗 [s] / Pause window
    tCool      : TIME := T#900S;     // 降温时长窗 [s] / Cooling window
    tHoldMax   : TIME := T#3600S;    // 中断最长允许时长 [s] / Maximum interruption
END_VAR
VAR_OUTPUT
    bFanEn      : BOOL;                      // 风机运行命令 [-] / Fan run command
    bDamperOpen : BOOL;                      // 风门开启命令 [-] / Damper open command
    bDone       : BOOL;                      // 完成单拍脉冲 [-] / Done pulse
    nStepNo     : INT;                       // 当前步号（0 空闲 / 1 预通风 / 2 主通风 / 3 间歇 / 4 降温）[步] / Current step number
    nResumeStep : INT;                       // 断点步号（续行依据）[步] / Resume step
    eState      : E_DL_GrainVentPhase;       // 相位出口 [-] / Phase outlet
    eCause      : E_DL_GrainVentCause;       // 成因码出口 [-] / Cause outlet
    bError      : BOOL;                      // 故障锁存标志 [-] / Fault latch flag
    bValid      : BOOL;                      // 周期有效回执 [-] / Cycle validity receipt
END_VAR
VAR
    _eState      : E_DL_GrainVentPhase := E_DL_GrainVentPhase.eGrainVentIdle;   // 内部相位 [-]
    _eCause      : E_DL_GrainVentCause := E_DL_GrainVentCause.eGrainVentNone;   // 内部成因 [-]
    _eCauseLatch : E_DL_GrainVentCause := E_DL_GrainVentCause.eGrainVentNone;   // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;    // 故障锁存位 [-] / Fault latch
    _bCfgOk      : BOOL := TRUE;     // 时限域闸 [-] / Time limit gate
    _bDonePulse  : BOOL := FALSE;    // 完成内部单拍位 [-] / Internal done pulse
    _bStartPrev  : BOOL := FALSE;    // 启动上一拍快照 [-] / Start previous snapshot
    _nStep       : INT := 0;         // 当前步号（0..4）[步] / Current step
    _nResume     : INT := 1;         // 断点步号（1..4）[步] / Resume step
    _bRunPhase   : BOOL := FALSE;    // 处于三个运行相（预通风/主通风/降温）[-] / In a running phase
    _nOfsMs      : DINT := 0;        // 本相本次运行前已历时长（续行回填）[ms] / Elapsed carried in
    _nPtMs       : DINT := 0;        // 本相 TON 本次运行预置时长（总时长 − 已用）[ms] / Window preset
    _nUsedMs     : DINT := 0;        // 中断时保存的断点相已历时长 [ms] / Elapsed stored at interruption
END_VAR
VAR
    tonPre   : TON;    // 预通风窗 / Pre-vent window
    tonMain  : TON;    // 主通风窗 / Main vent window
    tonPause : TON;    // 间歇窗 / Pause window
    tonCool  : TON;    // 降温窗 / Cooling window
    tonHold  : TON;    // 中断窗 / Interruption window
    rtRst    : R_TRIG; // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · 五个 TON 与 R_TRIG 无条件刷新（CASE 外，IN 自复位；相窗 PT 取本次运行预置 _nPtMs）=== *)
rtRst(CLK := bReset);
tonPre (IN := (_eState = E_DL_GrainVentPhase.eGrainVentPre)  AND (NOT tonPre.Q),  PT := DINT_TO_TIME(_nPtMs));
tonMain(IN := (_eState = E_DL_GrainVentPhase.eGrainVentMain) AND (NOT tonMain.Q), PT := DINT_TO_TIME(_nPtMs));
tonPause(IN := (_eState = E_DL_GrainVentPhase.eGrainVentPause) AND (NOT tonPause.Q), PT := DINT_TO_TIME(_nPtMs));
tonCool(IN := (_eState = E_DL_GrainVentPhase.eGrainVentCool) AND (NOT tonCool.Q), PT := DINT_TO_TIME(_nPtMs));
tonHold(IN := (_eState = E_DL_GrainVentPhase.eGrainVentHold) AND (NOT tonHold.Q), PT := tHoldMax);
_bDonePulse := FALSE;

(* === 段 1 · 时限域闸 === *)
_bCfgOk := (tPre > T#0S) AND (tMain > T#0S) AND (tPause > T#0S)
           AND (tCool > T#0S) AND (tHoldMax > T#0S);
IF NOT _bCfgOk THEN
    _eCause := E_DL_GrainVentCause.eGrainVentBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF
(* 中断超时（窗口长时间不恢复）独立成因 *)
IF tonHold.Q THEN
    _eCause := E_DL_GrainVentCause.eGrainVentHoldOver;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 2 · 复位沿 === *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _eCauseLatch := E_DL_GrainVentCause.eGrainVentNone;
    _eState := E_DL_GrainVentPhase.eGrainVentIdle;
    _nStep := 0;
    _nResume := 1;
END_IF

(* === 段 2b · 运行相公共中断判据（R102-7：窗口失效与风机反馈丢失对三运行相同判，不再只判预通风相）=== *)
(* 间歇相不判：该相风机本应停（bFanEn=FALSE），反馈为假属正常；tonPause 独占相窗无副作用 *)
_bRunPhase := (_eState = E_DL_GrainVentPhase.eGrainVentPre)
              OR (_eState = E_DL_GrainVentPhase.eGrainVentMain)
              OR (_eState = E_DL_GrainVentPhase.eGrainVentCool);
IF _bRunPhase AND ((NOT bWindowOk) OR (NOT bFanFb)) THEN
    (* 保存断点：本相 TON 的已历 ET + 本相入相前已历（续行过的相）R102-6 *)
    IF _eState = E_DL_GrainVentPhase.eGrainVentPre THEN
        _nUsedMs := TIME_TO_DINT(tonPre.ET);
    ELSIF _eState = E_DL_GrainVentPhase.eGrainVentMain THEN
        _nUsedMs := TIME_TO_DINT(tonMain.ET);
    ELSE
        _nUsedMs := TIME_TO_DINT(tonCool.ET);
    END_IF
    _nUsedMs := _nUsedMs + _nOfsMs;
    _nResume := _nStep;
    _eState  := E_DL_GrainVentPhase.eGrainVentHold;
END_IF

(* === 段 3 · 状态机（步号 = 相序：预通风 1 / 主通风 2 / 间歇 3 / 降温 4，每相一个连续步号，R102-8）=== *)
CASE _eState OF
E_DL_GrainVentPhase.eGrainVentIdle:
    _eCause := E_DL_GrainVentCause.eGrainVentNone;
    _nStep := 0;
    IF bEnable AND bStart AND (NOT _bStartPrev) AND (NOT _bFaultLatch) AND _bCfgOk THEN
        _nStep := 1;
        _nResume := 1;
        _nOfsMs := 0;                              // 首入相：无已历前置时长
        _nPtMs := TIME_TO_DINT(tPre);              // 预通风窗全长
        _eState := E_DL_GrainVentPhase.eGrainVentPre;
    END_IF

E_DL_GrainVentPhase.eGrainVentPre:
    _eCause := E_DL_GrainVentCause.eGrainVentPrewarming;
    _nStep := 1;
    IF tonPre.Q THEN
        _nStep := 2;
        _nResume := 2;
        _nOfsMs := 0;                              // 正常转相：已历时长为 0
        _nPtMs := TIME_TO_DINT(tMain);             // 主通风窗全长
        _eState := E_DL_GrainVentPhase.eGrainVentMain;
    END_IF

E_DL_GrainVentPhase.eGrainVentMain:
    _eCause := E_DL_GrainVentCause.eGrainVentMaining;
    _nStep := 2;
    IF tonMain.Q THEN
        _nStep := 3;
        _nResume := 3;
        _nOfsMs := 0;
        _nPtMs := TIME_TO_DINT(tPause);
        _eState := E_DL_GrainVentPhase.eGrainVentPause;
    END_IF

E_DL_GrainVentPhase.eGrainVentPause:
    _eCause := E_DL_GrainVentCause.eGrainVentPausing;
    _nStep := 3;
    IF tonPause.Q THEN
        _nStep := 4;
        _nResume := 4;
        _nOfsMs := 0;
        _nPtMs := TIME_TO_DINT(tCool);
        _eState := E_DL_GrainVentPhase.eGrainVentCool;
    END_IF

E_DL_GrainVentPhase.eGrainVentCool:
    _eCause := E_DL_GrainVentCause.eGrainVentCooling;
    _nStep := 4;
    IF tonCool.Q THEN
        _nResume := 4;
        _eState := E_DL_GrainVentPhase.eGrainVentDone;
    END_IF

E_DL_GrainVentPhase.eGrainVentHold:
    _eCause := E_DL_GrainVentCause.eGrainVentHoldCode;
    (* 续行退出条件 = 中断进入条件逐条取反（窗口恢复 AND 风机反馈恢复），缺一则持续中断（FB51-9）*)
    IF bWindowOk AND bFanFb THEN
        (* 续行：按断点步号回到对应相（不重头），并把窗内已历时长回填为 TON 预置（R102-6）*)
        _nOfsMs := _nUsedMs;                           // 本相入相前已历时长
        IF _nResume <= 1 THEN
            _nPtMs := TIME_TO_DINT(tPre) - _nUsedMs;   // 残余 = 总时长 − 已用
            _eState := E_DL_GrainVentPhase.eGrainVentPre;
        ELSIF _nResume <= 2 THEN
            _nPtMs := TIME_TO_DINT(tMain) - _nUsedMs;
            _eState := E_DL_GrainVentPhase.eGrainVentMain;
        ELSIF _nResume <= 3 THEN
            _nPtMs := TIME_TO_DINT(tPause) - _nUsedMs;
            _eState := E_DL_GrainVentPhase.eGrainVentPause;
        ELSE
            _nPtMs := TIME_TO_DINT(tCool) - _nUsedMs;
            _eState := E_DL_GrainVentPhase.eGrainVentCool;
        END_IF
        IF _nPtMs < 0 THEN
            _nPtMs := 0;                               // 残余下限钳零（在线缩小参数后不致负 PT）
        END_IF
    END_IF

E_DL_GrainVentPhase.eGrainVentDone:
    _eCause := E_DL_GrainVentCause.eGrainVentCycleOk;
    _bDonePulse := TRUE;
    _eState := E_DL_GrainVentPhase.eGrainVentIdle;

E_DL_GrainVentPhase.eGrainVentFault:
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_GrainVentPhase.eGrainVentIdle;
    END_IF
ELSE
    _eState := E_DL_GrainVentPhase.eGrainVentFault;            // 非法枚举兜底
    _eCause := E_DL_GrainVentCause.eGrainVentIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_CASE
_bStartPrev := bStart;

(* === 段 4 · 撤使能（R20：风机与风门全撤 + 迁空闲 + 断点清）=== *)
IF NOT bEnable THEN
    _eState := E_DL_GrainVentPhase.eGrainVentIdle;
    _nStep := 0;
    _nResume := 1;
    _nOfsMs := 0;
    _nUsedMs := 0;
    _nPtMs := 0;
    _eCause := E_DL_GrainVentCause.eGrainVentNone;
END_IF

(* === 段 5 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_GrainVentPhase.eGrainVentFault) THEN
    _eState := E_DL_GrainVentPhase.eGrainVentFault;
END_IF

(* === 段 6 · 唯一最终出口段（中断/故障侧风机与风门常量 FALSE）=== *)
IF _bFaultLatch OR (_eState = E_DL_GrainVentPhase.eGrainVentHold) THEN
    bFanEn := FALSE;
    bDamperOpen := FALSE;
    bValid := FALSE;
ELSE
    bFanEn := (_eState = E_DL_GrainVentPhase.eGrainVentPre)
              OR (_eState = E_DL_GrainVentPhase.eGrainVentMain)
              OR (_eState = E_DL_GrainVentPhase.eGrainVentCool);
    bDamperOpen := (_eState = E_DL_GrainVentPhase.eGrainVentPre)
                   OR (_eState = E_DL_GrainVentPhase.eGrainVentMain)
                   OR (_eState = E_DL_GrainVentPhase.eGrainVentCool);
    bValid := (_eState <> E_DL_GrainVentPhase.eGrainVentIdle);
END_IF
bDone := _bDonePulse;
nStepNo := _nStep;
nResumeStep := _nResume;
eState := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError := _bFaultLatch;
END_FUNCTION_BLOCK
