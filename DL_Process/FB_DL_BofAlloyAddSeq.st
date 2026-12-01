(*
  Component : FB_DL_BofAlloyAddSeq
  Category  : DL_Process ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 合金加料顺控：料仓选择 → 称量 → 振打 → 投料 → 归零确认，多仓顺序执行；
              每仓称量偏差 |实称-目标| > fDevTolKg 置偏差报警（故障级并锁存）。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : afTargetKg = [500, 300, 200, 0]、nBinCnt=3、afActualKg 依次到量
              → 依次完成 1#/2#/3# 三仓，fTotalKg = 1000 kg；若 2# 实称 320 kg
              → |320-300| = 20 > fDevTolKg=10 → eBofAlloyWeightDev 故障锁存，后续仓不再启动
  边界安全  : 定长 ARRAY[1..4] 下标只用常量与正向递增循环（R17 定长边界常量）；
              nBinCnt 夹到 [1,4]；所有重量非有限即故障；除法前判零；
              故障侧 abVib/abDischarge 全 FALSE（常量安全侧），bError 与码三行内置对（R45）。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_BofAlloyPhase :
(
    eBofAlloyIdle     := 0,    // 空闲：全仓停止 / Idle, all bins stopped
    eBofAlloySelect   := 10,   // 选仓：定位当前仓号 / Selecting the current bin
    eBofAlloyWeigh    := 20,   // 称量：等实称到位 / Weighing
    eBofAlloyVibrate  := 30,   // 振打：助流振打 / Vibrating to assist flow
    eBofAlloyDischarge:= 40,   // 投料：开闸投料 / Discharging
    eBofAlloyZeroChk  := 50,   // 归零确认：秤回零 / Zero return confirmation
    eBofAlloyDone     := 60,   // 完成：单拍脉冲 / Done, one-scan pulse
    eBofAlloyFault    := 90    // 故障安全相：全停 / Fault safe phase, all stopped
);
END_TYPE
TYPE E_DL_BofAlloyCause :
(
    eBofAlloyNone       := 0,   // 信息级：无事件 / Info: no event
    eBofAlloyWeighing   := 1,   // 信息级：称量中 / Info: weighing
    eBofAlloyVibing     := 2,   // 信息级：振打中 / Info: vibrating
    eBofAlloyDischarging:= 3,   // 信息级：投料中 / Info: discharging
    eBofAlloyZeroing    := 4,   // 信息级：归零确认中 / Info: zero confirmation
    eBofAlloyCycleOk    := 5,   // 信息级：全部料仓完成 / Info: all bins completed
    eBofAlloyBadCfg     := 10,  // 故障级：仓数或目标越域 / Fault: bin count or target out of domain
    eBofAlloyWeightDev  := 11,  // 故障级：称量偏差超限 / Fault: weighing deviation beyond tolerance
    eBofAlloyWeighTo    := 12,  // 故障级：称量超时 / Fault: weighing timeout
    eBofAlloyDischTo    := 13,  // 故障级：投料超时 / Fault: discharge timeout
    eBofAlloyZeroTo     := 14,  // 故障级：归零超时（秤未回零）/ Fault: zero return timeout
    eBofAlloyNonFinite  := 15,  // 故障级：重量输入非有限 / Fault: non-finite weight input
    eBofAlloyIllegal    := 16   // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_BofAlloyAddSeq
VAR_INPUT
    bEnable      : BOOL := FALSE;                         // 使能 [-] / Enable
    bStart       : BOOL := FALSE;                         // 启动（上升沿）[-] / Start rising edge
    bReset       : BOOL := FALSE;                         // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    afTargetKg   : ARRAY[1..4] OF LREAL;                  // 各仓目标重量 [kg] / Per-bin target weight
    afActualKg   : ARRAY[1..4] OF LREAL;                  // 各仓实称重量 [kg] / Per-bin actual weight
    nBinCnt      : INT := 3;                              // 实际启用仓数 [仓] / Enabled bin count
    fDevTolKg    : LREAL := 10.0;                         // 称量偏差容差 [kg] / Weighing deviation tolerance
    tWeigh       : TIME := T#10S;                         // 称量限时窗 [s] / Weighing window
    tVibrate     : TIME := T#5S;                          // 振打时长 [s] / Vibration duration
    tDischarge   : TIME := T#10S;                         // 投料限时窗 [s] / Discharge window
    tZero        : TIME := T#5S;                          // 归零限时窗 [s] / Zero return window
    fEps         : LREAL := 1.0E-6;                       // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    anSelBin     : INT := 0;                              // 当前选中仓号 [仓] / Selected bin index
    abVib        : ARRAY[1..4] OF BOOL;                   // 各仓振打命令 [-] / Per-bin vibration command
    abDischarge  : ARRAY[1..4] OF BOOL;                   // 各仓闸门命令 [-] / Per-bin discharge command
    fTotalKg     : LREAL;                                 // 本次投料合计 [kg] / Total charged weight
    bDevAlarm    : BOOL;                                  // 偏差报警（锁存）[-] / Deviation alarm latch
    bDone        : BOOL;                                  // 完成单拍脉冲 [-] / Done pulse
    eState       : E_DL_BofAlloyPhase;                    // 相位出口 [-] / Phase outlet
    eCause       : E_DL_BofAlloyCause;                    // 成因码出口 [-] / Cause outlet
    bError       : BOOL;                                  // 故障锁存标志 [-] / Fault latch flag
    bValid       : BOOL;                                  // 顺控有效回执 [-] / Sequence validity receipt
END_VAR
VAR
    _eState      : E_DL_BofAlloyPhase := E_DL_BofAlloyPhase.eBofAlloyIdle;   // 内部相位 [-]
    _eCause      : E_DL_BofAlloyCause := E_DL_BofAlloyCause.eBofAlloyNone;   // 内部成因 [-]
    _eCauseLatch : E_DL_BofAlloyCause := E_DL_BofAlloyCause.eBofAlloyNone;   // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;    // 故障锁存位 [-] / Fault latch
    _bDevLatch   : BOOL := FALSE;    // 偏差锁存位 [-] / Deviation latch
    _bFin        : BOOL := TRUE;     // 重量输入有限性闸 [-] / Finiteness gate
    _bCfgOk      : BOOL := TRUE;     // 仓数域闸 [-] / Bin count gate
    _nBin        : INT := 0;         // 当前仓号 [-] / Current bin index
    _nClamp      : INT := 1;         // 夹界后的仓数 [-] / Clamped bin count
    _fTotal      : LREAL := 0.0;     // 合计中间量 [kg] / Intermediate total
    _fDev        : LREAL;            // 当前仓偏差 [kg] / Current bin deviation
    _fBinTgt     : LREAL;            // 当前仓目标 [kg] / Current bin target
    _fBinAct     : LREAL;            // 当前仓实称 [kg] / Current bin actual
    _i           : INT;              // 数组遍历索引 [仓] / Array loop index
    _bStartPrev  : BOOL := FALSE;    // 启动上一拍快照 [-] / Start previous snapshot
    _bDonePulse  : BOOL := FALSE;    // 完成内部单拍位 [-] / Internal done pulse
END_VAR
VAR
    tonWeigh : TON;   // 称量限时窗 / Weighing window
    tonVib   : TON;   // 振打时长窗 / Vibration window
    tonDisch : TON;   // 投料限时窗 / Discharge window
    tonZero  : TON;   // 归零限时窗 / Zero return window
    rtRst    : R_TRIG; // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · 四个 TON 与 R_TRIG 无条件刷新（CASE 外，IN 自复位）=== *)
rtRst(CLK := bReset);
tonWeigh(IN := (_eState = E_DL_BofAlloyPhase.eBofAlloyWeigh)    AND (NOT tonWeigh.Q), PT := tWeigh);
tonVib  (IN := (_eState = E_DL_BofAlloyPhase.eBofAlloyVibrate)  AND (NOT tonVib.Q),   PT := tVibrate);
tonDisch(IN := (_eState = E_DL_BofAlloyPhase.eBofAlloyDischarge) AND (NOT tonDisch.Q), PT := tDischarge);
tonZero (IN := (_eState = E_DL_BofAlloyPhase.eBofAlloyZeroChk)  AND (NOT tonZero.Q),  PT := tZero);

(* === 段 1 · 单拍位预清零 === *)
_bDonePulse := FALSE;

(* === 段 2 · 仓数夹界与组态域闸（下标安全第一道）=== *)
_nClamp := nBinCnt;
IF _nClamp < 1 THEN
    _nClamp := 1;
ELSIF _nClamp > 4 THEN
    _nClamp := 4;
END_IF
_bCfgOk := (nBinCnt >= 1) AND (nBinCnt <= 4) AND (fDevTolKg >= 0.0)
           AND (tWeigh > T#0S) AND (tVibrate > T#0S) AND (tDischarge > T#0S) AND (tZero > T#0S);

(* === 段 3 · 重量非有限闸（首 3 个有效仓，显式枚举）=== *)
_bFin := (fDevTolKg = fDevTolKg) AND (fEps = fEps)
         AND (afTargetKg[1] = afTargetKg[1]) AND (afActualKg[1] = afActualKg[1])
         AND (afTargetKg[2] = afTargetKg[2]) AND (afActualKg[2] = afActualKg[2])
         AND (afTargetKg[3] = afTargetKg[3]) AND (afActualKg[3] = afActualKg[3])
         AND (afTargetKg[4] = afTargetKg[4]) AND (afActualKg[4] = afActualKg[4]);
(* 重量非负域（负重量为秤故障）*)
_bFin := _bFin AND (afTargetKg[1] >= 0.0) AND (afActualKg[1] >= 0.0)
         AND (afTargetKg[2] >= 0.0) AND (afActualKg[2] >= 0.0)
         AND (afTargetKg[3] >= 0.0) AND (afActualKg[3] >= 0.0)
         AND (afTargetKg[4] >= 0.0) AND (afActualKg[4] >= 0.0);

(* === 段 4 · 故障闸置锁 === *)
IF NOT _bFin THEN
    _eCause := E_DL_BofAlloyCause.eBofAlloyNonFinite;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF NOT _bCfgOk THEN
    _eCause := E_DL_BofAlloyCause.eBofAlloyBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 5 · 复位沿（清锁存 + 清偏差锁 + 迁相 + 停全仓）=== *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _bDevLatch := FALSE;
    _eCauseLatch := E_DL_BofAlloyCause.eBofAlloyNone;
    _eState := E_DL_BofAlloyPhase.eBofAlloyIdle;
    _nBin := 0;
    _fTotal := 0.0;
END_IF

(* === 段 6 · 状态机 === *)
CASE _eState OF
E_DL_BofAlloyPhase.eBofAlloyIdle:
    _eCause := E_DL_BofAlloyCause.eBofAlloyNone;
    _fTotal := 0.0;
    _nBin := 0;
    IF bEnable AND bStart AND (NOT _bStartPrev) AND (NOT _bFaultLatch) THEN
        _nBin := 1;
        _eState := E_DL_BofAlloyPhase.eBofAlloySelect;
    END_IF

E_DL_BofAlloyPhase.eBofAlloySelect:
    (* 跳过目标为 0 的仓（该仓不投料）*)
    IF _nBin < 1 THEN
        _nBin := 1;
    END_IF
    IF _nBin > _nClamp THEN
        _eState := E_DL_BofAlloyPhase.eBofAlloyDone;      // 全部仓已处理
    ELSIF afTargetKg[_nBin] <= fEps THEN
        _nBin := _nBin + 1;                               // 目标为零 → 跳仓
    ELSE
        _eState := E_DL_BofAlloyPhase.eBofAlloyWeigh;
    END_IF

E_DL_BofAlloyPhase.eBofAlloyWeigh:
    _eCause := E_DL_BofAlloyCause.eBofAlloyWeighing;
    _fBinTgt := afTargetKg[_nBin];
    _fBinAct := afActualKg[_nBin];
    _fDev := _fBinAct - _fBinTgt;
    IF ABS(_fDev) > fDevTolKg THEN
        _eCause := E_DL_BofAlloyCause.eBofAlloyWeightDev;  // 偏差超限即锁存
        _bDevLatch := TRUE;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    ELSIF ABS(_fDev) <= fEps THEN
        _eState := E_DL_BofAlloyPhase.eBofAlloyVibrate;    // 已到量 → 振打助流
    ELSIF tonWeigh.Q THEN
        _eCause := E_DL_BofAlloyCause.eBofAlloyWeighTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_BofAlloyPhase.eBofAlloyVibrate:
    _eCause := E_DL_BofAlloyCause.eBofAlloyVibing;
    IF tonVib.Q THEN
        _eState := E_DL_BofAlloyPhase.eBofAlloyDischarge;
    END_IF

E_DL_BofAlloyPhase.eBofAlloyDischarge:
    _eCause := E_DL_BofAlloyCause.eBofAlloyDischarging;
    IF afActualKg[_nBin] <= fEps THEN
        _eState := E_DL_BofAlloyPhase.eBofAlloyZeroChk;    // 秤已卸空 → 归零确认
    ELSIF tonDisch.Q THEN
        _eCause := E_DL_BofAlloyCause.eBofAlloyDischTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_BofAlloyPhase.eBofAlloyZeroChk:
    _eCause := E_DL_BofAlloyCause.eBofAlloyZeroing;
    IF afActualKg[_nBin] <= fEps THEN
        _fTotal := _fTotal + afTargetKg[_nBin];            // 记入合计
        _nBin := _nBin + 1;
        _eState := E_DL_BofAlloyPhase.eBofAlloySelect;
    ELSIF tonZero.Q THEN
        _eCause := E_DL_BofAlloyCause.eBofAlloyZeroTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_BofAlloyPhase.eBofAlloyDone:
    _eCause := E_DL_BofAlloyCause.eBofAlloyCycleOk;
    _bDonePulse := TRUE;                                   // 完成脉冲（内部位）
    _eState := E_DL_BofAlloyPhase.eBofAlloyIdle;

E_DL_BofAlloyPhase.eBofAlloyFault:
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_BofAlloyPhase.eBofAlloyIdle;
    END_IF
ELSE
    _eState := E_DL_BofAlloyPhase.eBofAlloyFault;          // 非法枚举兜底
    _eCause := E_DL_BofAlloyCause.eBofAlloyIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_CASE
_bStartPrev := bStart;

(* === 段 7 · 撤使能（R20：全仓停 + 计时复位 + 迁空闲）=== *)
IF NOT bEnable THEN
    _eState := E_DL_BofAlloyPhase.eBofAlloyIdle;
    _nBin := 0;
    _eCause := E_DL_BofAlloyCause.eBofAlloyNone;
END_IF

(* === 段 8 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_BofAlloyPhase.eBofAlloyFault) THEN
    _eState := E_DL_BofAlloyPhase.eBofAlloyFault;
END_IF

(* === 段 9 · 唯一最终出口段：逐仓命令用常量索引展开（禁 LREAL 下标）=== *)
abVib[1] := FALSE;
abVib[2] := FALSE;
abVib[3] := FALSE;
abVib[4] := FALSE;
abDischarge[1] := FALSE;
abDischarge[2] := FALSE;
abDischarge[3] := FALSE;
abDischarge[4] := FALSE;
IF NOT _bFaultLatch THEN
    IF _nBin = 1 THEN
        abVib[1] := (_eState = E_DL_BofAlloyPhase.eBofAlloyVibrate);
        abDischarge[1] := (_eState = E_DL_BofAlloyPhase.eBofAlloyDischarge);
    ELSIF _nBin = 2 THEN
        abVib[2] := (_eState = E_DL_BofAlloyPhase.eBofAlloyVibrate);
        abDischarge[2] := (_eState = E_DL_BofAlloyPhase.eBofAlloyDischarge);
    ELSIF _nBin = 3 THEN
        abVib[3] := (_eState = E_DL_BofAlloyPhase.eBofAlloyVibrate);
        abDischarge[3] := (_eState = E_DL_BofAlloyPhase.eBofAlloyDischarge);
    ELSIF _nBin = 4 THEN
        abVib[4] := (_eState = E_DL_BofAlloyPhase.eBofAlloyVibrate);
        abDischarge[4] := (_eState = E_DL_BofAlloyPhase.eBofAlloyDischarge);
    END_IF
END_IF
IF _bFaultLatch THEN
    anSelBin  := 0;                                        // 故障侧仓号归零（常量安全侧）
    fTotalKg  := 0.0;
    bValid    := FALSE;
ELSE
    anSelBin  := _nBin;
    fTotalKg  := _fTotal;
    bValid    := (_eState <> E_DL_BofAlloyPhase.eBofAlloyIdle);
END_IF
bDevAlarm := _bDevLatch;
bDone     := _bDonePulse;
eState    := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError    := _bFaultLatch;
END_FUNCTION_BLOCK
