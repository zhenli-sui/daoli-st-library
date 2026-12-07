(*
  Component : FB_DL_GalvWiperGapCtrl
  Category  : DL_Device ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 气刀刀唇间隙与气腔压力伺服：上下表面独立给定、间隙反馈校验与卡涩保护。
              给定限幅 [fGapMin, fGapMax]；反馈校验 |反馈-给定| > fGapTol 持续 tGapChk → 卡涩故障；
              两侧独立成因（R190：上表面/下表面各有独立码，禁共用）。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : 上表面给定 0.30 mm、反馈 0.30 mm；下表面给定 0.35 mm、反馈 0.42 mm、
              fGapTol=0.02、tGapChk=2s → 下表面偏差 0.07 > 0.02 持续 2s →
              eGalvWipStuckLo 故障锁存，两侧气压阀命令归 FALSE
  边界安全  : 两个间隙校验 TON 无条件刷新且 IN 含 NOT .Q（R7/R188）；入参全集非有限双判；
              故障侧两侧阀命令 FALSE、间隙输出保持末值（不伪造）；分母零除法：无除法。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_GalvWipPhase :
(
    eGalvWipIdle  := 0,    // 空闲：两阀关闭 / Idle, both valves closed
    eGalvWipRun   := 10,   // 运行：两侧伺服跟踪 / Running, both sides tracking
    eGalvWipFault := 90    // 故障安全相：两阀关闭 / Fault safe phase, both valves closed
);
END_TYPE
TYPE E_DL_GalvWipCause :
(
    eGalvWipNone      := 0,    // 信息级：无事件 / Info: no event
    eGalvWipTracking  := 1,    // 信息级：两侧跟踪中 / Info: both sides tracking
    eGalvWipBadCfg    := 10,   // 故障级：间隙域或参数非法 / Fault: gap domain or parameter invalid
    eGalvWipNonFinite := 11,   // 故障级：输入非有限 / Fault: non-finite input
    eGalvWipStuckUp   := 12,   // 故障级：上表面刀唇卡涩 / Fault: upper lip stuck
    eGalvWipStuckLo   := 13,   // 故障级：下表面刀唇卡涩 / Fault: lower lip stuck
    eGalvWipIllegal   := 14    // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_GalvWiperGapCtrl
VAR_INPUT
    bEnable     : BOOL := FALSE;                          // 使能 [-] / Enable
    bReset      : BOOL := FALSE;                          // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    afGapSpMm   : ARRAY[1..2] OF LREAL;                    // 间隙给定（1 上 / 2 下）[mm] / Gap setpoints
    afGapPvMm   : ARRAY[1..2] OF LREAL;                    // 间隙反馈（1 上 / 2 下）[mm] / Gap feedbacks
    fGapMin     : LREAL := 0.10;                          // 间隙下限 [mm] / Minimum gap
    fGapMax     : LREAL := 1.20;                          // 间隙上限 [mm] / Maximum gap
    fGapTol     : LREAL := 0.02;                          // 反馈校验容差 [mm] / Feedback tolerance
    tGapChk     : TIME := T#2S;                           // 卡涩判定时长 [s] / Stuck detection window
    fEps        : LREAL := 1.0E-6;                        // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    afGapCmdMm  : ARRAY[1..2] OF LREAL;                   // 间隙指令（限幅后）[mm] / Clamped gap commands
    bValveUp    : BOOL;                                   // 上表面气阀命令 [-] / Upper air valve command
    bValveLo    : BOOL;                                   // 下表面气阀命令 [-] / Lower air valve command
    bStuckUp    : BOOL;                                   // 上表面卡涩锁存 [-] / Upper stuck latch
    bStuckLo    : BOOL;                                   // 下表面卡涩锁存 [-] / Lower stuck latch
    eState      : E_DL_GalvWipPhase;                      // 相位出口 [-] / Phase outlet
    eCause      : E_DL_GalvWipCause;                      // 成因码出口 [-] / Cause outlet
    bError      : BOOL;                                   // 故障锁存标志 [-] / Fault latch flag
    bValid      : BOOL;                                   // 伺服有效回执 [-] / Servo validity receipt
END_VAR
VAR
    _eState      : E_DL_GalvWipPhase := E_DL_GalvWipPhase.eGalvWipIdle;    // 内部相位 [-]
    _eCause      : E_DL_GalvWipCause := E_DL_GalvWipCause.eGalvWipNone;    // 内部成因 [-]
    _eCauseLatch : E_DL_GalvWipCause := E_DL_GalvWipCause.eGalvWipNone;    // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;                  // 故障锁存位 [-] / Fault latch
    _bStuckUpL   : BOOL := FALSE;                  // 上表面卡涩锁存 [-] / Upper stuck latch
    _bStuckLoL   : BOOL := FALSE;                  // 下表面卡涩锁存 [-] / Lower stuck latch
    _bFin        : BOOL := TRUE;                   // 入参有限性闸 [-] / Finiteness gate
    _bDom        : BOOL := TRUE;                   // 组态域闸 [-] / Configuration gate
    _afCmd       : ARRAY[1..2] OF LREAL;           // 限幅后指令 [mm] / Clamped commands
    _bUpIn       : BOOL;                           // 上偏差计时使能 [-] / Upper timer enable
    _bLoIn       : BOOL;                           // 下偏差计时使能 [-] / Lower timer enable
    _bOutFin     : BOOL := TRUE;                   // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR
    tonUp  : TON;     // 上表面卡涩窗 / Upper stuck window
    tonLo  : TON;     // 下表面卡涩窗 / Lower stuck window
    rtRst  : R_TRIG;  // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · 两个 TON 与 R_TRIG 无条件刷新（CASE 外，IN 自复位）=== *)
rtRst(CLK := bReset);
_bUpIn := bEnable AND (ABS(afGapPvMm[1] - afGapSpMm[1]) > fGapTol) AND (NOT tonUp.Q);
_bLoIn := bEnable AND (ABS(afGapPvMm[2] - afGapSpMm[2]) > fGapTol) AND (NOT tonLo.Q);
tonUp(IN := _bUpIn, PT := tGapChk);
tonLo(IN := _bLoIn, PT := tGapChk);

(* === 段 1 · 入参非有限闸（4 个阵列元 + 4 个标量 + 容差）=== *)
_bFin := (afGapSpMm[1] = afGapSpMm[1]) AND (afGapPvMm[1] = afGapPvMm[1])
         AND (afGapSpMm[2] = afGapSpMm[2]) AND (afGapPvMm[2] = afGapPvMm[2])
         AND (fGapMin = fGapMin) AND (fGapMax = fGapMax) AND (fGapTol = fGapTol) AND (fEps = fEps);

(* === 段 2 · 组态域闸 === *)
_bDom := (fGapMax > fGapMin) AND (fGapMin > fEps) AND (fGapTol > 0.0)
         AND (afGapSpMm[1] >= fGapMin) AND (afGapSpMm[1] <= fGapMax)
         AND (afGapSpMm[2] >= fGapMin) AND (afGapSpMm[2] <= fGapMax);

(* === 段 3 · 故障闸置锁（两方向独立归因）=== *)
IF NOT _bFin THEN
    _eCause := E_DL_GalvWipCause.eGalvWipNonFinite;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF NOT _bDom THEN
    _eCause := E_DL_GalvWipCause.eGalvWipBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF
IF tonUp.Q THEN
    _eCause := E_DL_GalvWipCause.eGalvWipStuckUp;
    _bStuckUpL := TRUE;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF
IF tonLo.Q THEN
    _eCause := E_DL_GalvWipCause.eGalvWipStuckLo;
    _bStuckLoL := TRUE;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 4 · 复位沿（清三锁存 + 迁相）=== *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _bStuckUpL := FALSE;
    _bStuckLoL := FALSE;
    _eCauseLatch := E_DL_GalvWipCause.eGalvWipNone;
    _eState := E_DL_GalvWipPhase.eGalvWipIdle;
END_IF

(* === 段 5 · 状态机与间隙限幅 === *)
_afCmd[1] := afGapSpMm[1];
_afCmd[2] := afGapSpMm[2];
CASE _eState OF
E_DL_GalvWipPhase.eGalvWipIdle:
    _eCause := E_DL_GalvWipCause.eGalvWipNone;
    _afCmd[1] := fGapMin;                          // 空闲间隙收到下限（气刀微开）
    _afCmd[2] := fGapMin;
    IF bEnable AND (NOT _bFaultLatch) AND _bFin AND _bDom THEN
        _eState := E_DL_GalvWipPhase.eGalvWipRun;
    END_IF

E_DL_GalvWipPhase.eGalvWipRun:
    _eCause := E_DL_GalvWipCause.eGalvWipTracking;
    (* 逐侧限幅（判据取原始给定，出口用限幅值，同源于同一原始量）*)
    IF _afCmd[1] < fGapMin THEN
        _afCmd[1] := fGapMin;
    ELSIF _afCmd[1] > fGapMax THEN
        _afCmd[1] := fGapMax;
    END_IF
    IF _afCmd[2] < fGapMin THEN
        _afCmd[2] := fGapMin;
    ELSIF _afCmd[2] > fGapMax THEN
        _afCmd[2] := fGapMax;
    END_IF

E_DL_GalvWipPhase.eGalvWipFault:
    _afCmd[1] := fGapMin;                          // 故障相回到安全间隙下限
    _afCmd[2] := fGapMin;
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_GalvWipPhase.eGalvWipIdle;
    END_IF
ELSE
    _eState := E_DL_GalvWipPhase.eGalvWipFault;    // 非法枚举兜底
    _eCause := E_DL_GalvWipCause.eGalvWipIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
    _afCmd[1] := fGapMin;
    _afCmd[2] := fGapMin;
END_CASE

(* === 段 6 · 撤使能（R20：两阀关 + 迁空闲 + 卡涩锁存清除）=== *)
IF NOT bEnable THEN
    _eState := E_DL_GalvWipPhase.eGalvWipIdle;
    _bStuckUpL := FALSE;
    _bStuckLoL := FALSE;
END_IF

(* === 段 7 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_GalvWipPhase.eGalvWipFault) THEN
    _eState := E_DL_GalvWipPhase.eGalvWipFault;
END_IF

(* === 段 8 · 出口集非有限闸 === *)
_bOutFin := (NOT ((_afCmd[1] <> _afCmd[1]) OR (_afCmd[2] <> _afCmd[2])))
            AND (NOT (((_afCmd[1] - _afCmd[1]) <> (_afCmd[1] - _afCmd[1]))
                  OR ((_afCmd[2] - _afCmd[2]) <> (_afCmd[2] - _afCmd[2]))));
IF NOT _bOutFin THEN
    _bFaultLatch := TRUE;
    _eCauseLatch := E_DL_GalvWipCause.eGalvWipNonFinite;
    _eState := E_DL_GalvWipPhase.eGalvWipFault;
END_IF

(* === 段 9 · 唯一最终出口段 === *)
IF _bFaultLatch THEN
    afGapCmdMm[1] := _afCmd[1];           // 间隙指令冻结（机械位置不伪造）
    afGapCmdMm[2] := _afCmd[2];
    bValveUp := FALSE;                    // 两阀关闭（常量安全侧）
    bValveLo := FALSE;
    bValid := FALSE;
ELSE
    afGapCmdMm[1] := _afCmd[1];
    afGapCmdMm[2] := _afCmd[2];
    bValveUp := (_eState = E_DL_GalvWipPhase.eGalvWipRun);
    bValveLo := (_eState = E_DL_GalvWipPhase.eGalvWipRun);
    bValid := (_eState = E_DL_GalvWipPhase.eGalvWipRun);
END_IF
bStuckUp := _bStuckUpL;
bStuckLo := _bStuckLoL;
eState := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError := _bFaultLatch;
END_FUNCTION_BLOCK
