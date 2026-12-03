(*
  Component : FB_DL_BofBlowCycleSeq
  Category  : DL_Process ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C4
  Function  : 转炉吹炼全周期状态机：准备 → 兑铁 → 吹炼 → 测温取样 → 补吹 → 出钢 → 溅渣 → 复位。
              10 个相位（含空闲/完成/故障），19 项故障码（10..28）+ 9 项信息码（0..8）。
              终点判据：碳 ≤ fCTargetPct 且温度 ∈ [fTempLoC, fTempHiC]；补吹次数上限 nReblowMax。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : fHmWeightT=200、fCarbonPct=4.2、fTempC=1650、fO2PressKpa=1100、fO2FlowSp=36000
              → eBofBlowPrepare 组态通过 → eBofBlowChargeHm（兑铁 120s）→ eBofBlowBlow
                （氧压 1100 ≥ fO2PressMinKpa=800、流量偏差 <5%）持续至熔池碳 ≤ fCTargetPct
              → eBofBlowSubProbe 给出 bProbeEn，tProbe 窗内收到 bProbeDone → 测碳 0.04 ≤ 0.05、
                温度 1680 ∈ [1640,1700] → 直接 eBofBlowTap（整窗无 bProbeDone → eBofBlowProbeFail）
              → 出钢完成 bTapDone → eBofBlowSlagSplash → bSplashDone → eBofBlowReset → eBofBlowIdle
  边界安全  : 8 个 TON 与 R_TRIG 全在 CASE 外无条件刷新，IN 含 NOT .Q 自复位（R7/R188）；
              15 个浮点入参全枚举（含 fHmMinT / fHmMinTempC / fO2PressMinKpa 三个阈值）∪ 中间量 ∪
              出口三集合并集非有限双判；流量与时长分母先判零；非有限累计量在出口改写 0.0（不出 NaN/Inf）；
              故障侧 bBlowEn/bO2FlowEn 一律 FALSE、fO2AccNm3 有限时保持（累计量不伪造）、bValid=FALSE；
              故障相不 RETURN，出口唯一在段末（R22 二选一：选块尾出口，故全文件无 RETURN）。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_BofBlowPhase :
(
    eBofBlowIdle      := 0,    // 空闲：全设备停 / Idle, all equipment stopped
    eBofBlowPrepare   := 10,   // 准备：组态与联锁校验 / Preparing, configuration and interlock check
    eBofBlowChargeHm  := 20,   // 兑铁：铁水兑入 / Charging hot metal
    eBofBlowBlow      := 30,   // 吹炼：主吹氧 / Main oxygen blow
    eBofBlowSubProbe  := 40,   // 测温取样：副枪检测 / Sub-lance temperature and sampling
    eBofBlowReblow    := 50,   // 补吹：二次吹炼 / Reblow
    eBofBlowTap       := 60,   // 出钢：倾动出钢 / Tapping
    eBofBlowSplash    := 70,   // 溅渣：炉渣护炉 / Slag splashing
    eBofBlowReset     := 80,   // 复位：回到待机 / Return to standby
    eBofBlowFault     := 90    // 故障安全相：全停并锁存 / Fault safe phase, all stopped and latched
);
END_TYPE
TYPE E_DL_BofBlowCause :
(
    eBofBlowNone        := 0,   // 信息级：无事件 / Info: no event
    eBofBlowPreparing   := 1,   // 信息级：准备中 / Info: preparing
    eBofBlowCharging    := 2,   // 信息级：兑铁中 / Info: charging
    eBofBlowBlowing     := 3,   // 信息级：吹炼中 / Info: blowing
    eBofBlowProbing     := 4,   // 信息级：测温取样中 / Info: probing
    eBofBlowReblowing   := 5,   // 信息级：补吹中 / Info: reblowing
    eBofBlowTapping     := 6,   // 信息级：出钢中 / Info: tapping
    eBofBlowSplashing   := 7,   // 信息级：溅渣中 / Info: splashing
    eBofBlowCycleOk     := 8,   // 信息级：周期完成 / Info: cycle completed
    eBofBlowBadCfg      := 10,  // 故障级：阈值或时限倒置 / Fault: inverted thresholds or time limits
    eBofBlowHmWeightLow := 11,  // 故障级：铁水量不足 / Fault: hot metal weight too low
    eBofBlowHmTempLow   := 12,  // 故障级：铁水温度过低 / Fault: hot metal temperature too low
    eBofBlowLanceNotRdy := 13,  // 故障级：氧枪未就绪 / Fault: lance not ready
    eBofBlowO2PressLow  := 14,  // 故障级：氧压不足 / Fault: oxygen pressure too low
    eBofBlowFlowDevHigh := 15,  // 故障级：氧流量偏差超限 / Fault: oxygen flow deviation too high
    eBofBlowBlowTo      := 16,  // 故障级：吹炼超时 / Fault: blow timeout
    eBofBlowProbeFail   := 17,  // 故障级：副枪检测失败 / Fault: sub-lance probing failed
    eBofBlowCarbonHigh  := 18,  // 故障级：终点碳超上限 / Fault: end-point carbon above limit
    eBofBlowTempLow     := 19,  // 故障级：终点温度低于下限 / Fault: end-point temperature below limit
    eBofBlowTempHigh    := 20,  // 故障级：终点温度高于上限 / Fault: end-point temperature above limit
    eBofBlowReblowLimit := 21,  // 故障级：补吹次数超限 / Fault: reblow count exceeded
    eBofBlowTapTo       := 22,  // 故障级：出钢超时 / Fault: tapping timeout
    eBofBlowLadleNotRdy := 23,  // 故障级：钢包未就绪 / Fault: ladle not ready
    eBofBlowSplashTo    := 24,  // 故障级：溅渣超时 / Fault: splash timeout
    eBofBlowSlagNotRdy  := 25,  // 故障级：渣罐未就绪 / Fault: slag pot not ready
    eBofBlowChargeTo    := 26,  // 故障级：兑铁超时 / Fault: charging timeout
    eBofBlowNonFinite   := 27,  // 故障级：输入或出口非有限 / Fault: non-finite input or outlet
    eBofBlowInterlock   := 28,  // 故障级：运行中联锁丢失 / Fault: interlock lost during operation
    eBofBlowIllegal     := 29   // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_BofBlowCycleSeq
VAR_INPUT
    bEnable       : BOOL := FALSE;      // 使能 [-] / Enable
    bStart        : BOOL := FALSE;      // 启动（上升沿）[-] / Start rising edge
    bReset        : BOOL := FALSE;      // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    bLanceReady   : BOOL := FALSE;      // 氧枪就绪反馈 [-] / Lance ready feedback
    bLadleReady   : BOOL := FALSE;      // 钢包就绪反馈 [-] / Ladle ready feedback
    bSlagReady    : BOOL := FALSE;      // 渣罐就绪反馈 [-] / Slag pot ready feedback
    bChargeDone   : BOOL := FALSE;      // 兑铁完成反馈 [-] / Charging done feedback
    bProbeDone    : BOOL := FALSE;      // 副枪检测完成反馈 [-] / Probing done feedback
    bTapDone      : BOOL := FALSE;      // 出钢完成反馈 [-] / Tapping done feedback
    bSplashDone   : BOOL := FALSE;      // 溅渣完成反馈 [-] / Splash done feedback
    fHmWeightT    : LREAL := 200.0;     // 入炉铁水量 [t] / Hot metal weight
    fHmTempC      : LREAL := 1350.0;    // 入炉铁水温度 [℃] / Hot metal temperature
    fCarbonPct    : LREAL := 4.20;      // 当前熔池碳含量 [%] / Bath carbon content
    fTempC        : LREAL := 1650.0;    // 当前熔池温度 [℃] / Bath temperature
    fO2PressKpa   : LREAL := 1100.0;    // 吹氧压力实测 [kPa] / Oxygen pressure measured
    fO2FlowNm3h   : LREAL := 36000.0;   // 吹氧流量实测 [Nm3/h] / Oxygen flow measured
    fO2FlowSp     : LREAL := 36000.0;   // 吹氧流量设定 [Nm3/h] / Oxygen flow setpoint
    fCTargetPct   : LREAL := 0.05;      // 终点碳上限 [%] / End-point carbon upper limit
    fTempLoC      : LREAL := 1640.0;    // 终点温度下限 [℃] / End-point temperature lower limit
    fTempHiC      : LREAL := 1700.0;    // 终点温度上限 [℃] / End-point temperature upper limit
    fHmMinT       : LREAL := 100.0;     // 最小铁水量 [t] / Minimum hot metal weight
    fHmMinTempC   : LREAL := 1250.0;    // 最小铁水温度 [℃] / Minimum hot metal temperature
    fO2PressMinKpa: LREAL := 800.0;     // 最小吹氧压力 [kPa] / Minimum oxygen pressure
    fFlowDevTolPct: LREAL := 5.0;       // 流量偏差容差 [%] / Flow deviation tolerance
    nReblowMax    : INT := 2;           // 最大补吹次数 [次] / Maximum reblow count
    tCharge       : TIME := T#120S;     // 兑铁限时窗 [s] / Charging window
    tBlow         : TIME := T#900S;     // 吹炼限时窗 [s] / Blow window
    tProbe        : TIME := T#90S;      // 副枪限时窗 [s] / Probing window
    tReblow       : TIME := T#180S;     // 补吹限时窗 [s] / Reblow window
    tTap          : TIME := T#300S;     // 出钢限时窗 [s] / Tapping window
    tSplash       : TIME := T#120S;     // 溅渣限时窗 [s] / Splash window
    fEps          : LREAL := 1.0E-6;    // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    bChargeEn     : BOOL;                       // 兑铁执行命令 [-] / Charging command
    bBlowEn       : BOOL;                       // 吹炼执行命令 [-] / Blow command
    bO2FlowEn     : BOOL;                       // 吹氧流量许可 [-] / Oxygen flow permission
    bProbeEn      : BOOL;                       // 副枪检测命令 [-] / Probing command
    bTapEn        : BOOL;                       // 出钢倾动命令 [-] / Tapping command
    bSplashEn     : BOOL;                       // 溅渣命令 [-] / Splash command
    nReblowCnt    : INT := 0;                   // 已执行补吹次数 [次] / Executed reblow count
    fO2AccNm3     : LREAL;                      // 累计吹氧量 [Nm3] / Accumulated oxygen volume
    bDone         : BOOL;                       // 周期完成单拍脉冲 [-] / Cycle done pulse
    eState        : E_DL_BofBlowPhase;          // 相位出口 [-] / Phase outlet
    eCause        : E_DL_BofBlowCause;          // 成因码出口 [-] / Cause outlet
    bError        : BOOL;                       // 故障锁存标志 [-] / Fault latch flag
    bValid        : BOOL;                       // 周期有效回执 [-] / Cycle validity receipt
END_VAR
VAR
    _eState      : E_DL_BofBlowPhase := E_DL_BofBlowPhase.eBofBlowIdle;     // 内部相位 [-]
    _eCause      : E_DL_BofBlowCause := E_DL_BofBlowCause.eBofBlowNone;     // 内部成因 [-]
    _eCauseLatch : E_DL_BofBlowCause := E_DL_BofBlowCause.eBofBlowNone;     // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;    // 故障锁存位 [-] / Fault latch
    _bFin        : BOOL := TRUE;     // 入参有限性闸 [-] / Finiteness gate
    _bDom        : BOOL := TRUE;     // 组态域闸 [-] / Configuration gate
    _bOutFin     : BOOL := TRUE;     // 出口集有限性闸 [-] / Outlet finiteness gate
    _bStartPrev  : BOOL := FALSE;    // 启动上一拍快照 [-] / Start previous snapshot
    _bDonePulse  : BOOL := FALSE;    // 完成内部单拍位 [-] / Internal done pulse
    _fFlowDevPct : LREAL;            // 流量偏差百分比 [%] / Flow deviation percentage
    _fO2Acc      : LREAL := 0.0;     // 累计氧量保持量 [Nm3] / Accumulated oxygen
    _fFlowAdd    : LREAL;            // 本拍氧量增量 [Nm3] / Oxygen increment of this scan
    _fDtSec      : LREAL := 0.1;     // 标称任务周期 [s] / Nominal task cycle
    _bProbeOk    : BOOL;             // 终点判据通过标志 [-] / End-point criterion passed
    _nReblow     : INT := 0;         // 补吹次数保持量 [次] / Reblow counter
END_VAR
VAR CONSTANT
    DL_BBC_S2H       : LREAL := 0.000277777777778;  // 秒到小时 [h/s] / Seconds to hours
    DL_BBC_DT        : LREAL := 0.1;                // 标称任务周期常量 [s] / Nominal cycle constant
    DL_BBC_REBLOWMAX : INT := 9;                    // 补吹次数硬上限 [次] / Hard reblow ceiling
END_VAR
VAR
    tonCharge : TON;    // 兑铁限时窗 / Charging window
    tonBlow   : TON;    // 吹炼限时窗 / Blow window
    tonProbe  : TON;    // 副枪限时窗 / Probing window
    tonReblow : TON;    // 补吹限时窗 / Reblow window
    tonTap    : TON;    // 出钢限时窗 / Tapping window
    tonSplash : TON;    // 溅渣限时窗 / Splash window
    rtRst     : R_TRIG; // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · 六个 TON 与 R_TRIG 无条件刷新（CASE 外，IN 自复位，R7/R188）=== *)
rtRst(CLK := bReset);
tonCharge(IN := (_eState = E_DL_BofBlowPhase.eBofBlowChargeHm) AND (NOT tonCharge.Q), PT := tCharge);
tonBlow  (IN := (_eState = E_DL_BofBlowPhase.eBofBlowBlow)     AND (NOT tonBlow.Q),   PT := tBlow);
tonProbe (IN := (_eState = E_DL_BofBlowPhase.eBofBlowSubProbe) AND (NOT tonProbe.Q),  PT := tProbe);
tonReblow(IN := (_eState = E_DL_BofBlowPhase.eBofBlowReblow)   AND (NOT tonReblow.Q), PT := tReblow);
tonTap   (IN := (_eState = E_DL_BofBlowPhase.eBofBlowTap)      AND (NOT tonTap.Q),    PT := tTap);
tonSplash(IN := (_eState = E_DL_BofBlowPhase.eBofBlowSplash)   AND (NOT tonSplash.Q), PT := tSplash);

(* === 段 1 · 单拍位预清零 === *)
_bDonePulse := FALSE;

(* === 段 2 · 入参非有限闸（全部 15 个浮点入参，含 fHmMinT / fHmMinTempC / fO2PressMinKpa 三个阈值，R272）=== *)
_bFin := (NOT ((fHmWeightT <> fHmWeightT) OR (fHmTempC <> fHmTempC) OR (fCarbonPct <> fCarbonPct)
          OR (fTempC <> fTempC) OR (fO2PressKpa <> fO2PressKpa) OR (fO2FlowNm3h <> fO2FlowNm3h)
          OR (fO2FlowSp <> fO2FlowSp) OR (fCTargetPct <> fCTargetPct) OR (fTempLoC <> fTempLoC)
          OR (fTempHiC <> fTempHiC) OR (fHmMinT <> fHmMinT) OR (fHmMinTempC <> fHmMinTempC)
          OR (fO2PressMinKpa <> fO2PressMinKpa) OR (fFlowDevTolPct <> fFlowDevTolPct) OR (fEps <> fEps)))
        AND (NOT (((fHmWeightT - fHmWeightT) <> (fHmWeightT - fHmWeightT))
              OR ((fHmTempC - fHmTempC) <> (fHmTempC - fHmTempC))
              OR ((fCarbonPct - fCarbonPct) <> (fCarbonPct - fCarbonPct))
              OR ((fTempC - fTempC) <> (fTempC - fTempC))
              OR ((fO2PressKpa - fO2PressKpa) <> (fO2PressKpa - fO2PressKpa))
              OR ((fO2FlowNm3h - fO2FlowNm3h) <> (fO2FlowNm3h - fO2FlowNm3h))
              OR ((fO2FlowSp - fO2FlowSp) <> (fO2FlowSp - fO2FlowSp))
              OR ((fCTargetPct - fCTargetPct) <> (fCTargetPct - fCTargetPct))
              OR ((fTempLoC - fTempLoC) <> (fTempLoC - fTempLoC))
              OR ((fTempHiC - fTempHiC) <> (fTempHiC - fTempHiC))
              OR ((fHmMinT - fHmMinT) <> (fHmMinT - fHmMinT))
              OR ((fHmMinTempC - fHmMinTempC) <> (fHmMinTempC - fHmMinTempC))
              OR ((fO2PressMinKpa - fO2PressMinKpa) <> (fO2PressMinKpa - fO2PressMinKpa))
              OR ((fFlowDevTolPct - fFlowDevTolPct) <> (fFlowDevTolPct - fFlowDevTolPct))
              OR ((fEps - fEps) <> (fEps - fEps))));

(* === 段 3 · 组态域闸（阈值不倒置、时限非零、分母非零）=== *)
_bDom := (fTempHiC > fTempLoC) AND (fCTargetPct >= 0.0) AND (fO2FlowSp > fEps)
         AND (fHmMinT > 0.0) AND (fO2PressMinKpa > fEps) AND (fFlowDevTolPct > fEps)
         AND (nReblowMax >= 0) AND (nReblowMax <= DL_BBC_REBLOWMAX)
         AND (tCharge > T#0S) AND (tBlow > T#0S) AND (tProbe > T#0S) AND (tReblow > T#0S)
         AND (tTap > T#0S) AND (tSplash > T#0S);

(* === 段 4 · 故障闸置锁（组态 / 非有限）=== *)
IF NOT _bFin THEN
    _eCause := E_DL_BofBlowCause.eBofBlowNonFinite;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF NOT _bDom THEN
    _eCause := E_DL_BofBlowCause.eBofBlowBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 5 · 流量偏差与氧量累计（仅吹炼/补吹相；单点写入累计量）=== *)
_fFlowDevPct := 0.0;
_fFlowAdd := 0.0;
IF (fO2FlowSp > fEps) AND _bFin THEN
    _fFlowDevPct := ABS(fO2FlowNm3h - fO2FlowSp) * 100.0 / fO2FlowSp;   // 分母已闸
END_IF
IF ((_eState = E_DL_BofBlowPhase.eBofBlowBlow) OR (_eState = E_DL_BofBlowPhase.eBofBlowReblow))
   AND _bFin THEN
    _fFlowAdd := fO2FlowNm3h * DL_BBC_DT * DL_BBC_S2H;                  // 本拍氧量 [Nm3]
    _fO2Acc := _fO2Acc + _fFlowAdd;
END_IF

(* === 段 6 · 复位沿（清锁存 + 清计数 + 清累计 + 迁相，R20）=== *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _eCauseLatch := E_DL_BofBlowCause.eBofBlowNone;
    _eState := E_DL_BofBlowPhase.eBofBlowIdle;
    _nReblow := 0;
    _fO2Acc := 0.0;
END_IF

(* === 段 7 · 状态机（每个枚举成员独立 CASE 标签，ELSE 只兜非法值）=== *)
CASE _eState OF
E_DL_BofBlowPhase.eBofBlowIdle:
    _eCause := E_DL_BofBlowCause.eBofBlowNone;
    IF bEnable AND bStart AND (NOT _bStartPrev) THEN
        _eState := E_DL_BofBlowPhase.eBofBlowPrepare;
    END_IF

E_DL_BofBlowPhase.eBofBlowPrepare:
    _eCause := E_DL_BofBlowCause.eBofBlowPreparing;
    (* 准备相联锁逐条判（每成因独立码，禁共用码位，R190）*)
    IF fHmWeightT < fHmMinT THEN
        _eCause := E_DL_BofBlowCause.eBofBlowHmWeightLow;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    ELSIF fHmTempC < fHmMinTempC THEN
        _eCause := E_DL_BofBlowCause.eBofBlowHmTempLow;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    ELSIF NOT bLanceReady THEN
        _eCause := E_DL_BofBlowCause.eBofBlowLanceNotRdy;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    ELSIF fO2PressKpa < fO2PressMinKpa THEN
        _eCause := E_DL_BofBlowCause.eBofBlowO2PressLow;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    ELSE
        _eState := E_DL_BofBlowPhase.eBofBlowChargeHm;
    END_IF

E_DL_BofBlowPhase.eBofBlowChargeHm:
    _eCause := E_DL_BofBlowCause.eBofBlowCharging;
    IF bChargeDone THEN
        _eState := E_DL_BofBlowPhase.eBofBlowBlow;
    ELSIF tonCharge.Q THEN
        _eCause := E_DL_BofBlowCause.eBofBlowChargeTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_BofBlowPhase.eBofBlowBlow:
    _eCause := E_DL_BofBlowCause.eBofBlowBlowing;
    IF NOT bLanceReady THEN
        _eCause := E_DL_BofBlowCause.eBofBlowInterlock;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    ELSIF fO2PressKpa < fO2PressMinKpa THEN
        _eCause := E_DL_BofBlowCause.eBofBlowO2PressLow;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    ELSIF _fFlowDevPct > fFlowDevTolPct THEN
        _eCause := E_DL_BofBlowCause.eBofBlowFlowDevHigh;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    ELSIF (fCarbonPct <= fCTargetPct) THEN
        (* 碳到量即入测温取样相（R102-5）：入相不再要求 bProbeDone —— 同电平既作入相条件又作相内判决，
           会把相内 tProbe 等待整段短路，eBofBlowProbeFail 永不可达 *)
        _eState := E_DL_BofBlowPhase.eBofBlowSubProbe;
    ELSIF tonBlow.Q THEN
        _eCause := E_DL_BofBlowCause.eBofBlowBlowTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_BofBlowPhase.eBofBlowSubProbe:
    _eCause := E_DL_BofBlowCause.eBofBlowProbing;
    IF bProbeDone THEN
        (* 终点三项判据分别归因（分方向拆分，R146）*)
        IF fCarbonPct > fCTargetPct THEN
            IF _nReblow >= nReblowMax THEN
                _eCause := E_DL_BofBlowCause.eBofBlowReblowLimit;
                _bFaultLatch := TRUE;
                _eCauseLatch := _eCause;
            ELSE
                _eState := E_DL_BofBlowPhase.eBofBlowReblow;
            END_IF
        ELSIF fTempC < fTempLoC THEN
            _eCause := E_DL_BofBlowCause.eBofBlowTempLow;
            _bFaultLatch := TRUE;
            _eCauseLatch := _eCause;
        ELSIF fTempC > fTempHiC THEN
            _eCause := E_DL_BofBlowCause.eBofBlowTempHigh;
            _bFaultLatch := TRUE;
            _eCauseLatch := _eCause;
        ELSE
            _eState := E_DL_BofBlowPhase.eBofBlowTap;
        END_IF
    ELSIF tonProbe.Q THEN
        (* 已达相且整窗 tProbe 未收到 bProbeDone → 副枪检测失败。可达性证明：吹炼相碳到量入相后
           bProbeDone 整窗为 FALSE，tonProbe（IN 含 NOT .Q 自复位）到 tProbe 即置 Q → 本分支必被命中 *)
        _eCause := E_DL_BofBlowCause.eBofBlowProbeFail;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_BofBlowPhase.eBofBlowReblow:
    _eCause := E_DL_BofBlowCause.eBofBlowReblowing;
    IF bProbeDone AND (fCarbonPct <= fCTargetPct) THEN
        _nReblow := _nReblow + 1;                            // 补吹计数（成功后累加）
        _eState := E_DL_BofBlowPhase.eBofBlowSubProbe;
    ELSIF tonReblow.Q THEN
        _nReblow := _nReblow + 1;                            // 超时也计入一次，防无限补吹
        _eState := E_DL_BofBlowPhase.eBofBlowSubProbe;
    END_IF

E_DL_BofBlowPhase.eBofBlowTap:
    _eCause := E_DL_BofBlowCause.eBofBlowTapping;
    IF NOT bLadleReady THEN
        _eCause := E_DL_BofBlowCause.eBofBlowLadleNotRdy;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    ELSIF bTapDone THEN
        _eState := E_DL_BofBlowPhase.eBofBlowSplash;
    ELSIF tonTap.Q THEN
        _eCause := E_DL_BofBlowCause.eBofBlowTapTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_BofBlowPhase.eBofBlowSplash:
    _eCause := E_DL_BofBlowCause.eBofBlowSplashing;
    IF NOT bSlagReady THEN
        _eCause := E_DL_BofBlowCause.eBofBlowSlagNotRdy;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    ELSIF bSplashDone THEN
        _eState := E_DL_BofBlowPhase.eBofBlowReset;
    ELSIF tonSplash.Q THEN
        _eCause := E_DL_BofBlowCause.eBofBlowSplashTo;
        _bFaultLatch := TRUE;
        _eCauseLatch := _eCause;
    END_IF

E_DL_BofBlowPhase.eBofBlowReset:
    _eCause := E_DL_BofBlowCause.eBofBlowCycleOk;
    _bDonePulse := TRUE;                                     // 完成脉冲（内部位 → 段 10 单点映射）
    _eState := E_DL_BofBlowPhase.eBofBlowIdle;

E_DL_BofBlowPhase.eBofBlowFault:
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_BofBlowPhase.eBofBlowIdle;
    END_IF
ELSE
    _eState := E_DL_BofBlowPhase.eBofBlowFault;               // 非法枚举兜底
    _eCause := E_DL_BofBlowCause.eBofBlowIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_CASE
_bStartPrev := bStart;

(* === 段 8 · 撤使能（R20：全动作撤销 + 累计与计数清零 + 迁空闲）=== *)
IF NOT bEnable THEN
    _eState := E_DL_BofBlowPhase.eBofBlowIdle;
    _nReblow := 0;
    _fO2Acc := 0.0;
    _eCause := E_DL_BofBlowCause.eBofBlowNone;
END_IF

(* === 段 9 · 锁存迁相闸（解除段之后）=== *)
IF _bFaultLatch AND (_eState <> E_DL_BofBlowPhase.eBofBlowFault) THEN
    _eState := E_DL_BofBlowPhase.eBofBlowFault;
END_IF

(* === 段 10 · 出口集非有限闸 === *)
_bOutFin := (NOT ((_fO2Acc <> _fO2Acc) OR (_fFlowDevPct <> _fFlowDevPct)))
            AND (NOT (((_fO2Acc - _fO2Acc) <> (_fO2Acc - _fO2Acc))
                  OR ((_fFlowDevPct - _fFlowDevPct) <> (_fFlowDevPct - _fFlowDevPct))));
IF NOT _bOutFin THEN
    _bFaultLatch := TRUE;
    _eCauseLatch := E_DL_BofBlowCause.eBofBlowNonFinite;
    _eState := E_DL_BofBlowPhase.eBofBlowFault;
END_IF

(* === 段 11 · 唯一最终出口段（故障侧动作常量 FALSE，累计量保持不伪造）=== *)
IF _bFaultLatch THEN
    bChargeEn := FALSE;
    bBlowEn   := FALSE;
    bO2FlowEn := FALSE;
    bProbeEn  := FALSE;
    bTapEn    := FALSE;
    bSplashEn := FALSE;
    bDone     := FALSE;
    bValid    := FALSE;
ELSE
    bChargeEn := (_eState = E_DL_BofBlowPhase.eBofBlowChargeHm);
    bBlowEn   := (_eState = E_DL_BofBlowPhase.eBofBlowBlow)
                 OR (_eState = E_DL_BofBlowPhase.eBofBlowReblow);
    bO2FlowEn := bBlowEn AND bLanceReady AND (fO2PressKpa >= fO2PressMinKpa);
    bProbeEn  := (_eState = E_DL_BofBlowPhase.eBofBlowSubProbe);
    bTapEn    := (_eState = E_DL_BofBlowPhase.eBofBlowTap);
    bSplashEn := (_eState = E_DL_BofBlowPhase.eBofBlowSplash);
    bDone     := _bDonePulse;
    bValid    := (_eState <> E_DL_BofBlowPhase.eBofBlowIdle);
END_IF
nReblowCnt := _nReblow;
fO2AccNm3  := _fO2Acc;
IF (_fO2Acc <> _fO2Acc) OR ((_fO2Acc - _fO2Acc) <> (_fO2Acc - _fO2Acc)) THEN
    fO2AccNm3 := 0.0;                                        // 非有限累计量不得出口：实值出口改写安全值（R273/R133）
END_IF
eState     := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;                                  // 故障期锁存回放（首因不被末因覆盖）
ELSE
    eCause := _eCause;
END_IF
bError     := _bFaultLatch;
END_FUNCTION_BLOCK
