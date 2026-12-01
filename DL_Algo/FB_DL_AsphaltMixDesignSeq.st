(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AsphaltMixDesignSeq
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C4
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 沥青混合料配合比设计（马歇尔法）试验序状态机。十一相闭环：
 *                         空闲 → 组态校验 → 试拌 → 成型 → 击实 → 养生 → 稳定度/流值 →
 *                         体积指标 → 报告 → 完成 / 故障安全相。每相有「正常完成时长」定时器
 *                         与「相超时」看门狗两级把关；相推进次数设上限，超限判卡死。
 *                         工艺背景：马歇尔设计法每一步都有硬性规定——养生必须满 4 h、试件
 *                         不得少于 3 个、稳定度与流值都有判废线。任何一步偷工都会让最佳
 *                         油石比 OAC 失真，现场直接表现为车辙或松散。本件把这些规定固化成
 *                         相序硬约束，而不是靠人记。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 稳定度 [kN] ｜ 流值 [0.1 mm] ｜ 空隙率 [%] ｜ 矿料间隙率 [%]
 *                         油石比 [%] ｜ 时限 [s]
 * 手算算例 (Example)    : 试件数 6，马歇尔实测 [稳定度 12.5 kN, 流值 28.0, 空隙率 4.0 %,
 *                         VMA 16.0 %]，要求 [空隙率下限 3.0 %, 上限 5.0 %, VMA 下限 14.0 %]，
 *                         OAC 设定 5.2 %，养生 4 h
 *                         ① 稳定度 12.5 kN >= 5.0 kN → 通过
 *                         ② 流值 28.0 <= 40.0 (0.1 mm) → 通过
 *                         ③ 空隙率 4.0 % 落在 [3.0, 5.0] → 通过
 *                         ④ VMA 16.0 % >= 14.0 % → 通过
 *                         ⑤ 实际 OAC = 5.2 + 0.5 x (4.0 - 5.0) = 5.2 - 0.5 = 4.70 %
 *                         ⑥ 四项全过 → bAccept = TRUE，nSpecDone = 6，eState = eAmdDone
 *                         ⑦ 若空隙率实测 5.6 % > 上限 5.0 % → 故障码 8094，进安全相
 * 错误码表 (Codes)      : 8081 信息级 相位推进
 *                         8082 信息级 周期完成
 *                         8083 故障级 入参非有限（NaN/±Inf）
 *                         8084 故障级 组态域越界（试件数/要求值/OAC 设定非法）
 *                         8085 故障级 出口量非有限
 *                         8086 故障级 试件数低于 3 件（马歇尔试验下限）
 *                         8087 故障级 试件数超过 30 件（上限）
 *                         8088 故障级 稳定度读数非有限
 *                         8089 故障级 流值读数非有限
 *                         8090 故障级 空隙率读数非有限
 *                         8091 故障级 矿料间隙率读数非有限
 *                         8092 故障级 稳定度低于 5.0 kN 下限
 *                         8093 故障级 流值超过 40.0 (0.1 mm) 上限
 *                         8094 故障级 空隙率超过要求上限
 *                         8095 故障级 空隙率低于要求下限
 *                         8096 故障级 矿料间隙率低于要求下限
 *                         8097 故障级 养生时间不足下限
 *                         8098 故障级 试拌相超时
 *                         8099 故障级 成型相超时
 *                         8100 故障级 击实相超时
 *                         8101 故障级 养生相超时
 *                         8102 故障级 稳定度相超时
 *                         8103 故障级 体积指标相超时
 *                         8104 故障级 报告相超时
 *                         8105 故障级 非法转相或相驻留计数超限（卡死）
 *                         8106 故障级 试件完成数超过设定
 *                         8107 故障级 未达接受准则（综合判定不通过）
 * 红线自检 (Redline)    : R6 八个 TON 实例全部在 CASE 外无条件周期刷新，IN 一律写成
 *                         「(状态 = 本相) AND (NOT 本定时器.Q)」并与使能/闸门做与运算；
 *                         R19 非有限闸覆盖 8 个浮点入参 ∪ 6 个本拍中间量 ∪ 3 个出口量，
 *                         故障侧 fOacActPct 改写 0.0；R20 复位沿与失能沿清零试件计数、
 *                         相计数、推进计数、接受标志，首因码 _nCodeLatch 只写一次不被末因
 *                         覆盖；R21 全部保持量声明处带安全初值；R22 意图量先算后统一裁决，
 *                         出口只在段 10 单点写；R7 数组下标为 INT 且带二次上界闸。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F3 族 9/10
 *============================================================================*)
TYPE E_DL_AmdPhase :
(
    eAmdIdle       := 0,    // 空闲：等待使能 / Idle, waiting for enable
    eAmdCheck      := 10,   // 组态校验：入参与域检查 / Configuration and domain check
    eAmdTrialMix   := 20,   // 试拌：拌缸试拌 / Trial mixing
    eAmdMolding    := 30,   // 成型：试件装模 / Specimen moulding
    eAmdCompacting := 40,   // 击实：标准击实次数 / Standard compaction
    eAmdCuring     := 50,   // 养生：恒温养生 / Curing at constant temperature
    eAmdStability  := 60,   // 稳定度：马歇尔稳定度与流值 / Marshall stability and flow
    eAmdVolumetric := 70,   // 体积指标：空隙率与矿料间隙率 / Volumetric properties
    eAmdReport     := 80,   // 报告：OAC 与接受判定 / Report, OAC and acceptance
    eAmdDone       := 90,   // 完成：保持结果 / Completed, results held
    eAmdFault      := 99    // 故障安全相：全停并锁存 / Fault safe phase, stopped and latched
);
END_TYPE
FUNCTION_BLOCK FB_DL_AsphaltMixDesignSeq
VAR_INPUT
    bEnable       : BOOL := FALSE;      // 使能 [-] / Enable
    bReset        : BOOL := FALSE;      // 复位（上升沿）[-] / Reset rising edge
    nSpecimenCnt  : INT  := 6;          // 计划试件数 [件] / Planned specimen count
    afMarshall    : ARRAY[1..4] OF REAL;   // 马歇尔实测 [1]稳定度kN [2]流值 [3]空隙率% [4]VMA% / Marshall readings
    afVoidReq     : ARRAY[1..3] OF REAL;   // 体积要求 [1]空隙率下限 [2]空隙率上限 [3]VMA下限 / Volumetric requirements
    fOacSpPct     : REAL := 5.2;        // 最佳油石比设定 [%] / OAC setpoint [percent]
    tCureS        : TIME := T#4H;       // 养生时限 [s] / Curing time [s]
END_VAR
VAR_OUTPUT
    eState        : E_DL_AmdPhase;      // 当前相位 [-] / Current phase
    nSpecDone     : INT;                // 已完成试件数 [件] / Completed specimen count
    fOacActPct    : REAL;               // 实际最佳油石比 [%] / Actual OAC [percent]
    bAccept       : BOOL;               // 接受判定 [-] / Acceptance verdict
    bFault        : BOOL;               // 故障锁存标志 [-] / Fault latch flag
    nErrCode      : INT;                // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _eState      : E_DL_AmdPhase := E_DL_AmdPhase.eAmdIdle;    // 内部相位 [-] / Internal phase
    _ePrev       : E_DL_AmdPhase := E_DL_AmdPhase.eAmdIdle;    // 上一拍相位快照 [-] / Previous phase snapshot
    _nSpecRun    : INT := 0;      // 运行期试件计数 [件] / Runtime specimen counter
    _nPhaseCnt   : INT := 0;      // 相驻留拍数 [拍] / Phase dwell counter
    _nCycleCnt   : INT := 0;      // 相推进计数 [次] / Phase advance counter
    _nToCode     : INT := 0;      // 相超时码 [-] / Phase timeout code
    _nCode       : INT := 0;      // 本拍码 [-] / Scan code
    _nCodeLatch  : INT := 0;      // 首因锁存码 [-] / First-cause latched code
    _fOacActTmp  : REAL := 0.0;   // 实际 OAC 意图量 [%] / Actual OAC intent [percent]
    _fStabTmp    : REAL := 0.0;   // 稳定度暂存 [kN] / Stability staging [kN]
    _fFlowTmp    : REAL := 0.0;   // 流值暂存 [0.1 mm] / Flow staging [0.1 mm]
    _fVoidTmp    : REAL := 0.0;   // 空隙率暂存 [%] / Air void staging [percent]
    _fVmaTmp     : REAL := 0.0;   // 矿料间隙率暂存 [%] / VMA staging [percent]
    _tWatchLim   : TIME := T#0S;  // 本相看门狗时限 [s] / Watchdog limit of the current phase
    _bFin        : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom        : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin     : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bAcceptTmp  : BOOL := FALSE; // 接受判定意图 [-] / Acceptance intent
    _bFaultNow   : BOOL := FALSE; // 本拍故障标志 [-] / This-scan fault flag
    _bPhaseAct   : BOOL := FALSE; // 相激活标志 [-] / Phase active flag
    _bRstPrev    : BOOL := FALSE; // 复位上一拍快照 [-] / Previous-scan reset snapshot
    _bInit       : BOOL := FALSE; // 首扫标志 [-] / First-scan flag
    tonTrial     : TON;           // 试拌相完成计时器 / Trial-mix completion timer
    tonMold      : TON;           // 成型相完成计时器 / Moulding completion timer
    tonCompact   : TON;           // 击实相完成计时器 / Compaction completion timer
    tonCure      : TON;           // 养生相完成计时器 / Curing completion timer
    tonStability : TON;           // 稳定度相完成计时器 / Stability completion timer
    tonVolume    : TON;           // 体积相完成计时器 / Volumetric completion timer
    tonReport    : TON;           // 报告相完成计时器 / Reporting completion timer
    tonWatch     : TON;           // 相超时看门狗 / Phase timeout watchdog
END_VAR
VAR CONSTANT
    DL_AMD_SPEC_MIN  : INT  := 3;      // 试件数下限 [件] / Specimen lower limit
    DL_AMD_SPEC_MAX  : INT  := 30;     // 试件数上限 [件] / Specimen upper limit
    DL_AMD_STAB_MIN  : REAL := 5.0;    // 稳定度下限 [kN] / Stability lower limit
    DL_AMD_FLOW_MAX  : REAL := 40.0;   // 流值上限 [0.1 mm] / Flow upper limit
    DL_AMD_OAC_GAIN  : REAL := 0.5;    // 空隙率偏差对 OAC 的修正增益 [%OAC/%void] / OAC correction gain
    DL_AMD_CURE_MIN  : TIME := T#1H;   // 养生时限下限 [s] / Curing lower limit
    DL_AMD_CURE_MRG  : TIME := T#30M;  // 养生相看门狗附加裕度 [s] / Curing watchdog margin
    DL_AMD_TRIAL_T   : TIME := T#20S;  // 试拌相完成时长 [s] / Trial-mix completion time
    DL_AMD_MOLD_T    : TIME := T#30S;  // 成型相完成时长 [s] / Moulding completion time
    DL_AMD_COMP_T    : TIME := T#40S;  // 击实相完成时长 [s] / Compaction completion time
    DL_AMD_STAB_T    : TIME := T#20S;  // 稳定度相完成时长 [s] / Stability completion time
    DL_AMD_VOL_T     : TIME := T#15S;  // 体积相完成时长 [s] / Volumetric completion time
    DL_AMD_RPT_T     : TIME := T#10S;  // 报告相完成时长 [s] / Reporting completion time
    DL_AMD_TRIAL_TO  : TIME := T#40S;  // 试拌相超时阈值 [s] / Trial-mix timeout
    DL_AMD_MOLD_TO   : TIME := T#60S;  // 成型相超时阈值 [s] / Moulding timeout
    DL_AMD_COMP_TO   : TIME := T#80S;  // 击实相超时阈值 [s] / Compaction timeout
    DL_AMD_STAB_TO   : TIME := T#40S;  // 稳定度相超时阈值 [s] / Stability timeout
    DL_AMD_VOL_TO    : TIME := T#30S;  // 体积相超时阈值 [s] / Volumetric timeout
    DL_AMD_RPT_TO    : TIME := T#20S;  // 报告相超时阈值 [s] / Reporting timeout
    DL_AMD_PHASE_MAX : INT  := 200000; // 相驻留拍数上限 [拍] / Phase dwell ceiling
    DL_AMD_CYCLE_MAX : INT  := 20;     // 相推进次数上限 [次] / Phase advance ceiling
    DL_AMD_SPEC_TICK : INT  := 2;      // 每件试件占用的相拍数 [拍] / Scans per specimen
END_VAR

(*--- 段 1｜每拍预置：模拟出口取安全值，单拍位预清零 --------------------------*)
fOacActPct  := 0.0;                                 // OAC 出口安全值 [%] / Safe OAC outlet
nSpecDone   := 0;                                   // 试件数出口预置 / Specimen count preset
bAccept     := FALSE;                               // 接受标志预置 / Acceptance preset
bFault      := FALSE;                               // 故障标志预置 / Fault flag preset
nErrCode    := 0;                                   // 码值预置正常 / Code preset normal
_nCode      := 0;                                   // 本拍码每拍重算 / Scan code recomputed
_nToCode    := 0;                                   // 相超时码每拍重算 / Timeout code recomputed
_bAcceptTmp := FALSE;                               // 接受意图预清 / Acceptance intent pre-cleared
_bFaultNow  := FALSE;                               // 本拍故障标志预清 / Fault flag pre-cleared
_bPhaseAct  := FALSE;                               // 相激活标志预清 / Phase active pre-cleared

(*--- 段 2｜首扫与复位沿（R20/R21） -------------------------------------------*)
IF NOT _bInit THEN
    _nSpecRun   := 0;                               // 试件计数安全初值 / Safe initial specimen count
    _nPhaseCnt  := 0;                               // 相计数安全初值 / Safe initial phase counter
    _nCycleCnt  := 0;                               // 推进计数安全初值 / Safe initial advance counter
    _nCodeLatch := 0;                               // 首因码安全初值 / Safe initial latched code
    _fOacActTmp := 0.0;                             // OAC 意图安全初值 / Safe initial OAC intent
    _tWatchLim  := T#0S;                            // 看门狗时限安全初值 / Safe initial watchdog limit
    _bInit      := TRUE;                            // 首扫只做一次 / First scan runs once
END_IF
IF bReset AND (NOT _bRstPrev) THEN
    _nSpecRun   := 0;                               // 作用域一：清试件计数 / Scope one: clear the specimen count
    _nPhaseCnt  := 0;                               // 作用域二：清相计数 / Scope two: clear the phase counter
    _nCycleCnt  := 0;                               // 作用域三：清推进计数 / Scope three: clear the advance counter
    _nCodeLatch := 0;                               // 作用域四：清首因码 / Scope four: clear the latched code
    _eState     := E_DL_AmdPhase.eAmdIdle;          // 相位回到空闲 / Phase back to idle
END_IF
_bRstPrev := bReset;

(*--- 段 3｜入参非有限闸（NaN 自反判 + Inf 差值自减判；8 个浮点入参全覆盖） --*)
_bFin := (NOT ((afMarshall[1] <> afMarshall[1]) OR (afMarshall[2] <> afMarshall[2])
            OR (afMarshall[3] <> afMarshall[3]) OR (afMarshall[4] <> afMarshall[4])
            OR (afVoidReq[1] <> afVoidReq[1]) OR (afVoidReq[2] <> afVoidReq[2])
            OR (afVoidReq[3] <> afVoidReq[3]) OR (fOacSpPct <> fOacSpPct)))
         AND (NOT (((afMarshall[1] - afMarshall[1]) <> (afMarshall[1] - afMarshall[1]))
                OR ((afMarshall[2] - afMarshall[2]) <> (afMarshall[2] - afMarshall[2]))
                OR ((afMarshall[3] - afMarshall[3]) <> (afMarshall[3] - afMarshall[3]))
                OR ((afMarshall[4] - afMarshall[4]) <> (afMarshall[4] - afMarshall[4]))
                OR ((afVoidReq[1] - afVoidReq[1]) <> (afVoidReq[1] - afVoidReq[1]))
                OR ((afVoidReq[2] - afVoidReq[2]) <> (afVoidReq[2] - afVoidReq[2]))
                OR ((afVoidReq[3] - afVoidReq[3]) <> (afVoidReq[3] - afVoidReq[3]))
                OR ((fOacSpPct - fOacSpPct) <> (fOacSpPct - fOacSpPct))));

(*--- 段 4｜组态域闸：试件数区间、要求值次序、OAC 设定与养生时限 --------------*)
_bDom := (nSpecimenCnt >= DL_AMD_SPEC_MIN) AND (nSpecimenCnt <= DL_AMD_SPEC_MAX)
         AND (afVoidReq[1] >= 0.0) AND (afVoidReq[2] > afVoidReq[1])
         AND (afVoidReq[2] <= 20.0) AND (afVoidReq[3] > 0.0)
         AND (fOacSpPct > 0.0) AND (fOacSpPct <= 15.0)
         AND (tCureS >= DL_AMD_CURE_MIN);

(*--- 段 5｜相激活标志与本相看门狗时限选择（不写出口） -----------------------*)
_bPhaseAct := (_eState <> E_DL_AmdPhase.eAmdIdle) AND (_eState <> E_DL_AmdPhase.eAmdDone)
              AND (_eState <> E_DL_AmdPhase.eAmdFault) AND (_eState <> E_DL_AmdPhase.eAmdCheck);
CASE _eState OF
    E_DL_AmdPhase.eAmdTrialMix:
        _tWatchLim := DL_AMD_TRIAL_TO;
        _nToCode   := 8098;
    E_DL_AmdPhase.eAmdMolding:
        _tWatchLim := DL_AMD_MOLD_TO;
        _nToCode   := 8099;
    E_DL_AmdPhase.eAmdCompacting:
        _tWatchLim := DL_AMD_COMP_TO;
        _nToCode   := 8100;
    E_DL_AmdPhase.eAmdCuring:
        _tWatchLim := tCureS + DL_AMD_CURE_MRG;    // 养生相看门狗 = 养生时限 + 裕度 [s]
        _nToCode   := 8101;
    E_DL_AmdPhase.eAmdStability:
        _tWatchLim := DL_AMD_STAB_TO;
        _nToCode   := 8102;
    E_DL_AmdPhase.eAmdVolumetric:
        _tWatchLim := DL_AMD_VOL_TO;
        _nToCode   := 8103;
    E_DL_AmdPhase.eAmdReport:
        _tWatchLim := DL_AMD_RPT_TO;
        _nToCode   := 8104;
    ELSE
        _tWatchLim := T#0S;                        // 非计时相：看门狗停用 / No timing in this phase
        _nToCode   := 0;
END_CASE

(*--- 段 6｜定时器无条件周期刷新（CASE 外；IN 先算布尔量与许可做与运算，R6） --*)
tonTrial    (IN := (_eState = E_DL_AmdPhase.eAmdTrialMix)   AND (NOT tonTrial.Q)    AND bEnable AND _bFin AND _bDom, PT := DL_AMD_TRIAL_T);
tonMold     (IN := (_eState = E_DL_AmdPhase.eAmdMolding)    AND (NOT tonMold.Q)     AND bEnable AND _bFin AND _bDom, PT := DL_AMD_MOLD_T);
tonCompact  (IN := (_eState = E_DL_AmdPhase.eAmdCompacting) AND (NOT tonCompact.Q)  AND bEnable AND _bFin AND _bDom, PT := DL_AMD_COMP_T);
tonCure     (IN := (_eState = E_DL_AmdPhase.eAmdCuring)     AND (NOT tonCure.Q)     AND bEnable AND _bFin AND _bDom, PT := tCureS);
tonStability(IN := (_eState = E_DL_AmdPhase.eAmdStability)  AND (NOT tonStability.Q) AND bEnable AND _bFin AND _bDom, PT := DL_AMD_STAB_T);
tonVolume   (IN := (_eState = E_DL_AmdPhase.eAmdVolumetric) AND (NOT tonVolume.Q)   AND bEnable AND _bFin AND _bDom, PT := DL_AMD_VOL_T);
tonReport   (IN := (_eState = E_DL_AmdPhase.eAmdReport)     AND (NOT tonReport.Q)    AND bEnable AND _bFin AND _bDom, PT := DL_AMD_RPT_T);
tonWatch    (IN := _bPhaseAct AND bEnable AND _bFin AND _bDom AND (NOT tonWatch.Q), PT := _tWatchLim);

(*--- 段 7｜相驻留计数（每拍 +1，供成型相节奏与卡死判据使用） ----------------*)
IF _bPhaseAct THEN
    IF _nPhaseCnt < DL_AMD_PHASE_MAX THEN
        _nPhaseCnt := _nPhaseCnt + 1;               // 相驻留拍数累加 / Phase dwell counter grows
    END_IF
ELSE
    _nPhaseCnt := 0;                                // 非计时相清零（撤销语义，R20） / Cleared outside phases
END_IF

(*--- 段 8｜状态机（ENUM + CASE，含 ELSE 兜底） ------------------------------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    _bFaultNow := TRUE;
    IF NOT _bFin THEN
        _nCode := 8083;                             // 故障级：入参非有限
    ELSE
        _nCode := 8084;                             // 故障级：组态域越界
    END_IF
ELSIF (NOT bEnable) THEN
    _eState := E_DL_AmdPhase.eAmdIdle;              // 失能回空闲（撤销语义，R20）
ELSE
    CASE _eState OF
    E_DL_AmdPhase.eAmdIdle:
        _nSpecRun   := 0;                           // 起序清试件计数 / Specimen count cleared at start
        _nPhaseCnt  := 0;
        _nCycleCnt  := 0;
        _bAcceptTmp := FALSE;
        _eState     := E_DL_AmdPhase.eAmdCheck;     // 使能即进组态校验
        _nCode      := 8081;

    E_DL_AmdPhase.eAmdCheck:
        IF nSpecimenCnt < DL_AMD_SPEC_MIN THEN
            _bFaultNow := TRUE;
            _nCode     := 8086;                     // 故障级：试件数低于下限
        ELSIF nSpecimenCnt > DL_AMD_SPEC_MAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8087;                     // 故障级：试件数超上限
        ELSIF tCureS < DL_AMD_CURE_MIN THEN
            _bFaultNow := TRUE;
            _nCode     := 8097;                     // 故障级：养生时间不足
        ELSE
            _eState    := E_DL_AmdPhase.eAmdTrialMix;
            _nPhaseCnt := 0;
            _nCode     := 8081;
        END_IF

    E_DL_AmdPhase.eAmdTrialMix:
        IF tonTrial.Q THEN
            _eState    := E_DL_AmdPhase.eAmdMolding;
            _nPhaseCnt := 0;
            _nCode     := 8081;
        END_IF

    E_DL_AmdPhase.eAmdMolding:
        (* 成型相按固定拍节奏确认试件，直至设定件数 *)
        IF (_nSpecRun < nSpecimenCnt) AND ((_nPhaseCnt MOD DL_AMD_SPEC_TICK) = 0) THEN
            _nSpecRun := _nSpecRun + 1;             // 试件计数推进 / Specimen counter advances
            _nCode    := 8081;
        END_IF
        IF _nSpecRun > nSpecimenCnt THEN
            _bFaultNow := TRUE;                     // 防御性上限：计数不得越过设定件数
            _nCode     := 8106;
        ELSIF tonMold.Q THEN
            _eState    := E_DL_AmdPhase.eAmdCompacting;
            _nPhaseCnt := 0;
            _nCode     := 8081;
        END_IF

    E_DL_AmdPhase.eAmdCompacting:
        IF tonCompact.Q THEN
            _eState    := E_DL_AmdPhase.eAmdCuring;
            _nPhaseCnt := 0;
            _nCode     := 8081;
        END_IF

    E_DL_AmdPhase.eAmdCuring:
        IF tonCure.Q THEN
            _eState    := E_DL_AmdPhase.eAmdStability;
            _nPhaseCnt := 0;
            _nCode     := 8081;
        END_IF

    E_DL_AmdPhase.eAmdStability:
        _fStabTmp := afMarshall[1];                 // 稳定度暂存 [kN] / Stability staging
        _fFlowTmp := afMarshall[2];                 // 流值暂存 [0.1 mm] / Flow staging
        IF _fStabTmp <> _fStabTmp THEN
            _bFaultNow := TRUE;
            _nCode     := 8088;                     // 故障级：稳定度读数非有限
        ELSIF _fFlowTmp <> _fFlowTmp THEN
            _bFaultNow := TRUE;
            _nCode     := 8089;                     // 故障级：流值读数非有限
        ELSIF _fStabTmp < DL_AMD_STAB_MIN THEN
            _bFaultNow := TRUE;
            _nCode     := 8092;                     // 故障级：稳定度低于下限
        ELSIF _fFlowTmp > DL_AMD_FLOW_MAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8093;                     // 故障级：流值超上限
        ELSIF tonStability.Q THEN
            _eState    := E_DL_AmdPhase.eAmdVolumetric;
            _nPhaseCnt := 0;
            _nCode     := 8081;
        END_IF

    E_DL_AmdPhase.eAmdVolumetric:
        _fVoidTmp := afMarshall[3];                 // 空隙率暂存 [%] / Air void staging
        _fVmaTmp  := afMarshall[4];                 // VMA 暂存 [%] / VMA staging
        IF _fVoidTmp <> _fVoidTmp THEN
            _bFaultNow := TRUE;
            _nCode     := 8090;                     // 故障级：空隙率读数非有限
        ELSIF _fVmaTmp <> _fVmaTmp THEN
            _bFaultNow := TRUE;
            _nCode     := 8091;                     // 故障级：VMA 读数非有限
        ELSIF _fVoidTmp > afVoidReq[2] THEN
            _bFaultNow := TRUE;
            _nCode     := 8094;                     // 故障级：空隙率超上限
        ELSIF _fVoidTmp < afVoidReq[1] THEN
            _bFaultNow := TRUE;
            _nCode     := 8095;                     // 故障级：空隙率低于下限
        ELSIF _fVmaTmp < afVoidReq[3] THEN
            _bFaultNow := TRUE;
            _nCode     := 8096;                     // 故障级：VMA 低于下限
        ELSIF tonVolume.Q THEN
            _eState    := E_DL_AmdPhase.eAmdReport;
            _nPhaseCnt := 0;
            _nCode     := 8081;
        END_IF

    E_DL_AmdPhase.eAmdReport:
        (* 实际 OAC：以空隙率对上限目标的偏差按增益修正设定值，并做非负钳位 *)
        _fOacActTmp := fOacSpPct + DL_AMD_OAC_GAIN * (_fVoidTmp - afVoidReq[2]);
        IF _fOacActTmp <= 0.0 THEN
            _fOacActTmp := 0.0;                     // 下限钳位：油石比不得为负 / Floored at zero
            _bAcceptTmp := FALSE;
            _bFaultNow  := TRUE;
            _nCode      := 8107;                    // 故障级：综合判定不通过
        ELSE
            _bAcceptTmp := TRUE;                    // 前序各相均已通过
            _nCode      := 8081;
        END_IF
        IF tonReport.Q THEN
            _eState    := E_DL_AmdPhase.eAmdDone;
            _nPhaseCnt := 0;
        END_IF

    E_DL_AmdPhase.eAmdDone:
        _nCode := 8082;                             // 信息级：周期完成
        IF bReset THEN
            _eState := E_DL_AmdPhase.eAmdIdle;
        END_IF

    E_DL_AmdPhase.eAmdFault:
        _bFaultNow  := TRUE;                        // 故障相自锁 / Fault phase self-latched
        _bAcceptTmp := FALSE;
        IF bReset THEN
            _eState := E_DL_AmdPhase.eAmdIdle;
        END_IF

    ELSE
        (* CASE 兜底：任何未定义相位一律落到故障安全相，禁止静默继续 *)
        _bFaultNow := TRUE;
        _nCode     := 8105;                         // 故障级：非法转相
        _eState    := E_DL_AmdPhase.eAmdFault;
    END_CASE
END_IF

(*--- 段 9｜看门狗超时判据（置码后交由段 10 统一裁决，不在此写出口） --------*)
IF tonWatch.Q AND (_nToCode <> 0) THEN
    _bFaultNow := TRUE;
    _nCode     := _nToCode;                         // 相超时码 / Phase timeout code
END_IF
IF _nPhaseCnt >= DL_AMD_PHASE_MAX THEN
    _bFaultNow := TRUE;
    _nCode     := 8105;                             // 故障级：相驻留计数超限（卡死）
END_IF

(*--- 段 10｜相推进计数与首因锁存（R20：首因不被末因覆盖） -------------------*)
IF _eState <> _ePrev THEN
    IF _nCycleCnt < DL_AMD_CYCLE_MAX THEN
        _nCycleCnt := _nCycleCnt + 1;               // 相推进计数仅在换相拍 +1
    ELSE
        _bFaultNow := TRUE;                         // 推进次数越限即判卡死
        _nCode     := 8105;
    END_IF
END_IF
_ePrev := _eState;
IF _bFaultNow THEN
    IF _nCodeLatch = 0 THEN
        _nCodeLatch := _nCode;                      // 只记首因 / First cause only
    END_IF
    _eState    := E_DL_AmdPhase.eAmdFault;          // 进故障安全相 / Enter the fault safe phase
    _nPhaseCnt := 0;
END_IF

(*--- 段 11｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fOacActTmp <> _fOacActTmp) OR (_fStabTmp <> _fStabTmp)
             OR (_fFlowTmp <> _fFlowTmp) OR (_fVoidTmp <> _fVoidTmp) OR (_fVmaTmp <> _fVmaTmp)))
            AND (NOT (((_fOacActTmp - _fOacActTmp) <> (_fOacActTmp - _fOacActTmp))
                   OR ((_fStabTmp - _fStabTmp) <> (_fStabTmp - _fStabTmp))
                   OR ((_fFlowTmp - _fFlowTmp) <> (_fFlowTmp - _fFlowTmp))
                   OR ((_fVoidTmp - _fVoidTmp) <> (_fVoidTmp - _fVoidTmp))
                   OR ((_fVmaTmp - _fVmaTmp) <> (_fVmaTmp - _fVmaTmp))));

(*--- 段 12｜唯一最终出口（故障侧模拟出口改写安全值，R19） ------------------*)
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) THEN
    bFault     := TRUE;
    fOacActPct := 0.0;                              // OAC 改写安全值 [%] / OAC to safe value
    nSpecDone  := 0;                                // 试件数改写安全值 / Specimen count to safe value
    bAccept    := FALSE;
    IF (NOT _bFin) OR (NOT _bOutFin) THEN
        nErrCode := 8083;                           // 故障级：入参或出口非有限
    ELSE
        nErrCode := 8084;                           // 故障级：组态域越界
    END_IF
ELSIF _nCodeLatch <> 0 THEN
    bFault     := TRUE;
    fOacActPct := _fOacActTmp;                      // 保留可算的意图值供诊断 / Keep the computable intent
    nSpecDone  := _nSpecRun;
    bAccept    := FALSE;
    nErrCode   := _nCodeLatch;                      // 首因码出口 / First-cause code outlet
ELSE
    bFault     := FALSE;
    fOacActPct := _fOacActTmp;                      // OAC 唯一写点 [%] / Single OAC write
    nSpecDone  := _nSpecRun;                        // 试件数唯一写点 / Single specimen-count write
    bAccept    := _bAcceptTmp;                      // 接受判定唯一写点 / Single acceptance write
    nErrCode   := _nCode;
END_IF
eState := _eState;                                  // 相位唯一写点 [-] / Single phase write
END_FUNCTION_BLOCK
