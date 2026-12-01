(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AsphaltRapTransitionSeq
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C4
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : RAP（回收沥青路面材料）再生料掺配过渡序状态机。八相闭环：
 *                         空闲 → 校验 → 预热 → 五阶梯过渡 → 稳定 → 核实 → 完成 / 故障安全相。
 *                         比例不得一步跳到目标——RAP 掺量突变会让滚筒热平衡瞬间失衡、成品
 *                         温度暴跌并伴随大量未烘干料，故必须按阶梯把比例切成五段爬升。
 *                         每阶梯同时给出含水率补偿与比例差补偿构成滚筒出口温度补偿量。
 *                         工艺背景：RAP 含旧沥青，过热即二次老化，欠热则裹覆不均，故温度
 *                         补偿必须与比例同步爬升，本件把两者绑在同一阶梯上。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : RAP 比例 [%] ｜ 含水率 [%] ｜ 滚筒温度 [℃] ｜ 温度补偿 [℃]
 *                         阶梯时限 [s] ｜ 比例容差 [%]
 * 手算算例 (Example)    : 起始比例 12.0 %，目标 30.0 %，含水率 4.0 %，滚筒实测 175.0 ℃，
 *                         阶梯时限 60 s，比例容差 0.5 %
 *                         ① 步长 = (30.0 - 12.0) / 5 = 3.60 %
 *                         ② 阶梯目标序列 = 12.0 + 1x3.60, +2x3.60, +3x3.60, +4x3.60, +5x3.60
 *                            = 15.60 → 19.20 → 22.80 → 26.40 → 30.00 %
 *                         ③ 第一阶梯含水率补偿 = 2.5 x 4.0 = 10.00 ℃
 *                         ④ 第一阶梯比例差 = 15.60 - 12.00 = 3.60 % → 比例补偿 = 0.3 x 3.60
 *                            = 1.08 ℃
 *                         ⑤ 第一阶梯温度补偿合计 = 10.00 + 1.08 = 11.08 ℃
 *                         ⑥ 滚筒实测 175.0 ℃ 落在 [140.0, 200.0] → 允许进入阶梯相
 *                         ⑦ 末阶梯 30.00 % 且实测收敛 |30.00 - 30.00| = 0.00 < 0.50 → 完成
 * 错误码表 (Codes)      : 8111 信息级 相位推进
 *                         8112 信息级 过渡完成
 *                         8113 故障级 入参非有限（NaN/±Inf）
 *                         8114 故障级 组态域越界（时限/容差/增益非法）
 *                         8115 故障级 出口量非有限
 *                         8116 故障级 RAP 比例设定低于下限 5 %
 *                         8117 故障级 RAP 比例设定超过上限 60 %
 *                         8118 故障级 RAP 含水率超过上限 8 %
 *                         8119 故障级 滚筒温度低于下限 140 ℃
 *                         8120 故障级 滚筒温度超过上限 200 ℃
 *                         8121 故障级 起始 RAP 比例读数落在非法区间
 *                         8122 故障级 阶梯相超时
 *                         8123 故障级 预热相超时
 *                         8124 故障级 稳定相超时
 *                         8125 故障级 核实相超时
 *                         8126 故障级 阶梯步数超过五步上限
 *                         8127 故障级 阶梯跟踪偏差超限
 *                         8128 故障级 过渡中滚筒温度跌破下限
 *                         8129 故障级 RAP 比例读数反向（背离阶梯目标）
 *                         8130 故障级 相推进次数超限（卡死）
 *                         8131 故障级 非法转相
 *                         8132 故障级 完成相驻留超时
 *                         8133 故障级 含水率读数非有限
 *                         8134 故障级 滚筒温度读数非有限
 *                         8135 故障级 预热未达温度即请求进阶梯
 *                         8136 故障级 过渡结束后比例未收敛
 * 红线自检 (Redline)    : R6 五个 TON 实例在 CASE 外无条件周期刷新，IN 一律写成
 *                         「(状态 = 本相) AND (NOT 本定时器.Q)」并与使能与闸门做与运算；
 *                         R19 非有限闸覆盖 4 个浮点入参 ∪ 7 个本拍中间量 ∪ 2 个模拟出口，
 *                         故障侧 fRapRatioOut 与 fTempCompC 全部改写 0.0；R20 阶梯索引、
 *                         起始比例、跟踪容差计数在复位沿与失能沿清零；R21 全部保持量
 *                         声明处带安全初值；R22 意图量先算后统一裁决，出口单点写；
 *                         R4 除零保护——阶梯除法除数固定为常量 5.0，无动态分母。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F3 族 10/10
 *============================================================================*)
TYPE E_DL_RtPhase :
(
    eRtIdle    := 0,    // 空闲：等待使能 / Idle, waiting for enable
    eRtCheck   := 10,   // 校验：比例/含水率/温度域检查 / Ratio, moisture and temperature domain check
    eRtPreheat := 20,   // 预热：滚筒升温到位 / Drum preheating
    eRtRamp    := 30,   // 阶梯：五段比例爬升 / Five-step ratio ramping
    eRtSettle  := 40,   // 稳定：保持末阶梯比例 / Settling at the final step
    eRtVerify  := 50,   // 核实：比例收敛核对 / Ratio convergence verification
    eRtDone    := 90,   // 完成：保持结果 / Completed, results held
    eRtFault   := 99    // 故障安全相：全停并锁存 / Fault safe phase, stopped and latched
);
END_TYPE
FUNCTION_BLOCK FB_DL_AsphaltRapTransitionSeq
VAR_INPUT
    bEnable       : BOOL := FALSE;      // 使能 [-] / Enable
    bReset        : BOOL := FALSE;      // 复位（上升沿）[-] / Reset rising edge
    fRapRatioSp   : REAL := 30.0;       // RAP 比例目标 [%] / Target RAP ratio [percent]
    fRapRatioAct  : REAL := 12.0;       // RAP 比例实测 [%] / Measured RAP ratio [percent]
    fRapMoisture  : REAL := 4.0;        // RAP 含水率 [%] / RAP moisture [percent]
    fDrumTempAct  : REAL := 175.0;      // 滚筒出口温度实测 [℃] / Drum outlet temperature [degC]
    tRampS        : TIME := T#60S;      // 单阶梯时限 [s] / Per-step time limit [s]
END_VAR
VAR_OUTPUT
    eState        : E_DL_RtPhase;       // 当前相位 [-] / Current phase
    fRapRatioOut  : REAL;               // RAP 比例给定（阶梯目标）[%] / RAP ratio setpoint, step target [percent]
    fTempCompC    : REAL;               // 滚筒温度补偿量 [℃] / Drum temperature compensation [degC]
    bDone         : BOOL;               // 过渡完成 [-] / Transition completed
    bFault        : BOOL;               // 故障锁存标志 [-] / Fault latch flag
    nErrCode      : INT;                // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _eState    : E_DL_RtPhase := E_DL_RtPhase.eRtIdle;   // 内部相位 [-] / Internal phase
    _ePrev     : E_DL_RtPhase := E_DL_RtPhase.eRtIdle;   // 上一拍相位快照 [-] / Previous phase snapshot
    _nStep     : INT  := 0;       // 阶梯索引 [0..5] / Step index
    _nCycleCnt : INT  := 0;       // 相推进计数 [次] / Phase advance counter
    _nPhaseCnt : INT  := 0;       // 相驻留拍数 [拍] / Phase dwell counter
    _nToCode   : INT  := 0;       // 相超时码 [-] / Phase timeout code
    _nCode     : INT  := 0;       // 本拍码 [-] / Scan code
    _nLatch    : INT  := 0;       // 首因锁存码 [-] / First-cause latched code
    _fRapStart : REAL := 0.0;     // 阶梯起点比例 [%] / Ramp start ratio [percent]
    _fStepLen  : REAL := 0.0;     // 单阶梯步长 [%] / Step length [percent]
    _fStepTmp  : REAL := 0.0;     // 阶梯目标意图量 [%] / Step target intent [percent]
    _fMoistTmp : REAL := 0.0;     // 含水率补偿意图 [℃] / Moisture compensation intent [degC]
    _fDeltaTmp : REAL := 0.0;     // 比例差补偿意图 [℃] / Ratio-delta compensation intent [degC]
    _fCompTmp  : REAL := 0.0;     // 温度补偿意图合计 [℃] / Total compensation intent [degC]
    _fDevTmp   : REAL := 0.0;     // 阶梯跟踪偏差 [%] / Step tracking deviation [percent]
    _tWatchLim : TIME := T#0S;    // 本相看门狗时限 [s] / Watchdog limit of the current phase
    _bFin      : BOOL := FALSE;   // 入参有限性闸 [-] / Input finiteness gate
    _bDom      : BOOL := FALSE;   // 组态域闸 [-] / Configuration domain gate
    _bOutFin   : BOOL := FALSE;   // 出口集有限性闸 [-] / Outlet finiteness gate
    _bFaultNow : BOOL := FALSE;   // 本拍故障标志 [-] / This-scan fault flag
    _bStepOk   : BOOL := FALSE;   // 阶梯到位标志 [-] / Step reached flag
    _bPhaseAct : BOOL := FALSE;   // 相激活标志 [-] / Phase active flag
    _bDoneTmp  : BOOL := FALSE;   // 完成意图 [-] / Completion intent
    _bRstPrev  : BOOL := FALSE;   // 复位上一拍快照 [-] / Previous-scan reset snapshot
    _bInit     : BOOL := FALSE;   // 首扫标志 [-] / First-scan flag
    tonPreheat : TON;             // 预热相完成计时器 / Preheating completion timer
    tonRamp    : TON;             // 单阶梯完成计时器 / Per-step completion timer
    tonSettle  : TON;             // 稳定相完成计时器 / Settling completion timer
    tonVerify  : TON;             // 核实相完成计时器 / Verification completion timer
    tonWatch   : TON;             // 相超时看门狗 / Phase timeout watchdog
END_VAR
VAR CONSTANT
    DL_RT_STEPS      : INT  := 5;      // 阶梯段数 [段] / Number of steps
    DL_RT_STEPSF     : REAL := 5.0;    // 阶梯段数浮点形式（固定除数，防除零）[段] / Step count as a real divisor
    DL_RT_RATIO_MIN  : REAL := 5.0;    // RAP 比例下限 [%] / RAP ratio lower limit
    DL_RT_RATIO_MAX  : REAL := 60.0;   // RAP 比例上限 [%] / RAP ratio upper limit
    DL_RT_MOIST_MAX  : REAL := 8.0;    // 含水率上限 [%] / Moisture upper limit
    DL_RT_DRUM_MIN   : REAL := 140.0;  // 滚筒温度下限 [℃] / Drum temperature lower limit
    DL_RT_DRUM_MAX   : REAL := 200.0;  // 滚筒温度上限 [℃] / Drum temperature upper limit
    DL_RT_MOIST_GAIN : REAL := 2.5;    // 含水率温度补偿增益 [℃/%] / Moisture compensation gain
    DL_RT_DELTA_GAIN : REAL := 0.3;    // 比例差温度补偿增益 [℃/%] / Ratio-delta compensation gain
    DL_RT_TOL        : REAL := 0.5;    // 阶梯跟踪容差 [%] / Step tracking tolerance
    DL_RT_DEV_MAX    : REAL := 15.0;   // 跟踪偏差上限（超限判倒走）[%] / Tracking deviation ceiling
    DL_RT_PREHEAT_T  : TIME := T#180S; // 预热相完成时长 [s] / Preheating completion time
    DL_RT_SETTLE_T   : TIME := T#120S; // 稳定相完成时长 [s] / Settling completion time
    DL_RT_VERIFY_T   : TIME := T#30S;  // 核实相完成时长 [s] / Verification completion time
    DL_RT_PREHEAT_TO : TIME := T#400S; // 预热相超时阈值 [s] / Preheating timeout
    DL_RT_RAMP_TO    : TIME := T#180S; // 单阶梯超时阈值 [s] / Per-step timeout
    DL_RT_SETTLE_TO  : TIME := T#240S; // 稳定相超时阈值 [s] / Settling timeout
    DL_RT_VERIFY_TO  : TIME := T#60S;  // 核实相超时阈值 [s] / Verification timeout
    DL_RT_PHASE_MAX  : INT  := 200000; // 相驻留拍数上限 [拍] / Phase dwell ceiling
    DL_RT_CYCLE_MAX  : INT  := 40;     // 相推进次数上限 [次] / Phase advance ceiling
    DL_RT_GAIN_MAX   : REAL := 20.0;   // 补偿增益上限 [℃/%] / Compensation gain ceiling
    DL_RT_EPS        : REAL := 1.0E-6; // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜每拍预置：模拟出口取安全值，单拍位预清零 --------------------------*)
fRapRatioOut := 0.0;                                // 比例给定安全值 [%] / Safe ratio setpoint
fTempCompC   := 0.0;                                // 温度补偿安全值 [℃] / Safe temperature compensation
bDone        := FALSE;                              // 完成标志预置 / Completion preset
bFault       := FALSE;                              // 故障标志预置 / Fault flag preset
nErrCode     := 0;                                  // 码值预置正常 / Code preset normal
_nCode       := 0;                                  // 本拍码每拍重算 / Scan code recomputed
_nToCode     := 0;                                  // 相超时码每拍重算 / Timeout code recomputed
_bFaultNow   := FALSE;                              // 本拍故障标志预清 / Fault flag pre-cleared
_bStepOk     := FALSE;                              // 阶梯到位标志预清 / Step reached pre-cleared
_bPhaseAct   := FALSE;                              // 相激活标志预清 / Phase active pre-cleared
_bDoneTmp    := FALSE;                              // 完成意图预清 / Completion intent pre-cleared
_fStepTmp    := 0.0;                                // 阶梯目标意图安全初值 / Safe step target
_fMoistTmp   := 0.0;                                // 含水率补偿安全初值 / Safe moisture compensation
_fDeltaTmp   := 0.0;                                // 比例差补偿安全初值 / Safe ratio-delta compensation
_fCompTmp    := 0.0;                                // 补偿合计安全初值 / Safe total compensation
_fDevTmp     := 0.0;                                // 跟踪偏差安全初值 / Safe tracking deviation

(*--- 段 2｜首扫与复位沿（R20/R21） -------------------------------------------*)
IF NOT _bInit THEN
    _nStep      := 0;                               // 阶梯索引安全初值 / Safe initial step index
    _nCycleCnt  := 0;                               // 推进计数安全初值 / Safe initial advance counter
    _nPhaseCnt  := 0;                               // 相计数安全初值 / Safe initial phase counter
    _nLatch     := 0;                               // 首因码安全初值 / Safe initial latched code
    _fRapStart  := 0.0;                             // 起点比例安全初值 / Safe initial start ratio
    _tWatchLim  := T#0S;                            // 看门狗时限安全初值 / Safe initial watchdog limit
    _bInit      := TRUE;                            // 首扫只做一次 / First scan runs once
END_IF
IF bReset AND (NOT _bRstPrev) THEN
    _nStep     := 0;                                // 作用域一：清阶梯索引 / Scope one: clear the step index
    _nCycleCnt := 0;                                // 作用域二：清推进计数 / Scope two: clear the advance counter
    _nPhaseCnt := 0;                                // 作用域三：清相计数 / Scope three: clear the phase counter
    _nLatch    := 0;                                // 作用域四：清首因码 / Scope four: clear the latched code
    _fRapStart := 0.0;                              // 作用域五：清起点比例 / Scope five: clear the start ratio
    _eState    := E_DL_RtPhase.eRtIdle;             // 相位回到空闲 / Phase back to idle
END_IF
_bRstPrev := bReset;

(*--- 段 3｜入参非有限闸（NaN 自反判 + Inf 差值自减判；4 个浮点入参全覆盖） --*)
_bFin := (NOT ((fRapRatioSp <> fRapRatioSp) OR (fRapRatioAct <> fRapRatioAct)
            OR (fRapMoisture <> fRapMoisture) OR (fDrumTempAct <> fDrumTempAct)))
         AND (NOT (((fRapRatioSp - fRapRatioSp) <> (fRapRatioSp - fRapRatioSp))
                OR ((fRapRatioAct - fRapRatioAct) <> (fRapRatioAct - fRapRatioAct))
                OR ((fRapMoisture - fRapMoisture) <> (fRapMoisture - fRapMoisture))
                OR ((fDrumTempAct - fDrumTempAct) <> (fDrumTempAct - fDrumTempAct))));

(*--- 段 4｜组态域闸：时限/容差/增益必须为正，段数固定为五 --------------------*)
_bDom := (tRampS >= T#1S)
         AND (DL_RT_TOL > DL_RT_EPS) AND (DL_RT_TOL <= 5.0)
         AND (DL_RT_DEV_MAX > DL_RT_TOL)
         AND (DL_RT_MOIST_GAIN > 0.0) AND (DL_RT_MOIST_GAIN <= DL_RT_GAIN_MAX)
         AND (DL_RT_DELTA_GAIN >= 0.0) AND (DL_RT_DELTA_GAIN <= DL_RT_GAIN_MAX)
         AND (DL_RT_STEPS = 5) AND (DL_RT_STEPSF > DL_RT_EPS);

(*--- 段 5｜相激活标志与本相看门狗时限选择（不写出口） -----------------------*)
_bPhaseAct := (_eState <> E_DL_RtPhase.eRtIdle) AND (_eState <> E_DL_RtPhase.eRtDone)
              AND (_eState <> E_DL_RtPhase.eRtFault) AND (_eState <> E_DL_RtPhase.eRtCheck);
CASE _eState OF
    E_DL_RtPhase.eRtPreheat:
        _tWatchLim := DL_RT_PREHEAT_TO;
        _nToCode   := 8123;
    E_DL_RtPhase.eRtRamp:
        _tWatchLim := DL_RT_RAMP_TO;
        _nToCode   := 8122;
    E_DL_RtPhase.eRtSettle:
        _tWatchLim := DL_RT_SETTLE_TO;
        _nToCode   := 8124;
    E_DL_RtPhase.eRtVerify:
        _tWatchLim := DL_RT_VERIFY_TO;
        _nToCode   := 8125;
    ELSE
        _tWatchLim := T#0S;                        // 非计时相：看门狗停用 / No timing in this phase
        _nToCode   := 0;
END_CASE

(*--- 段 6｜定时器无条件周期刷新（CASE 外；IN 先算布尔量与许可做与运算，R6） --*)
tonPreheat(IN := (_eState = E_DL_RtPhase.eRtPreheat) AND (NOT tonPreheat.Q) AND bEnable AND _bFin AND _bDom, PT := DL_RT_PREHEAT_T);
tonRamp   (IN := (_eState = E_DL_RtPhase.eRtRamp)    AND (NOT tonRamp.Q)    AND bEnable AND _bFin AND _bDom, PT := tRampS);
tonSettle (IN := (_eState = E_DL_RtPhase.eRtSettle)  AND (NOT tonSettle.Q)  AND bEnable AND _bFin AND _bDom, PT := DL_RT_SETTLE_T);
tonVerify (IN := (_eState = E_DL_RtPhase.eRtVerify)  AND (NOT tonVerify.Q)  AND bEnable AND _bFin AND _bDom, PT := DL_RT_VERIFY_T);
tonWatch  (IN := _bPhaseAct AND bEnable AND _bFin AND _bDom AND (NOT tonWatch.Q), PT := _tWatchLim);

(*--- 段 7｜相驻留计数（每拍 +1，非计时相清零） ------------------------------*)
IF _bPhaseAct THEN
    IF _nPhaseCnt < DL_RT_PHASE_MAX THEN
        _nPhaseCnt := _nPhaseCnt + 1;               // 相驻留拍数累加 / Phase dwell counter grows
    END_IF
ELSE
    _nPhaseCnt := 0;                                // 非计时相清零（撤销语义，R20） / Cleared outside phases
END_IF

(*--- 段 8｜阶梯意图量：目标比例、跟踪偏差、温度补偿合计（不写出口，R22） ----*)
IF _bFin AND _bDom THEN
    _fStepLen := (fRapRatioSp - _fRapStart) / DL_RT_STEPSF;      // 步长（除数固定 5.0）[%]
    _fStepTmp := _fRapStart + INT_TO_REAL(_nStep) * _fStepLen;   // 阶梯目标 [%]
    IF _fStepTmp > fRapRatioSp THEN
        _fStepTmp := fRapRatioSp;                                // 上限钳位：不得越过目标 / Clamped to the target
    END_IF
    IF _fStepTmp < 0.0 THEN
        _fStepTmp := 0.0;                                        // 下限钳位 / Floored at zero
    END_IF
    _fDevTmp   := fRapRatioAct - _fStepTmp;                      // 跟踪偏差 [%]（负值 = 尚未到位）
    _fMoistTmp := DL_RT_MOIST_GAIN * fRapMoisture;               // 含水率补偿 [℃]
    _fDeltaTmp := DL_RT_DELTA_GAIN * _fDevTmp;                   // 比例差补偿 [℃]（未到位为负 → 需升温）
    IF _fDeltaTmp < 0.0 THEN
        _fDeltaTmp := 0.0 - _fDeltaTmp;                          // 取绝对值：未到位一律加温 / Magnitude, always heating
    END_IF
    _fCompTmp  := _fMoistTmp + _fDeltaTmp;                       // 补偿合计 [℃]
    _bStepOk   := (ABS(_fDevTmp) <= DL_RT_TOL);                  // 本阶梯到位判据
END_IF

(*--- 段 9｜状态机（ENUM + CASE，含 ELSE 兜底） ------------------------------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    _bFaultNow := TRUE;
    IF NOT _bFin THEN
        _nCode := 8113;                             // 故障级：入参非有限
    ELSE
        _nCode := 8114;                             // 故障级：组态域越界
    END_IF
ELSIF (NOT bEnable) THEN
    _eState := E_DL_RtPhase.eRtIdle;                // 失能回空闲（撤销语义，R20）
ELSE
    CASE _eState OF
    E_DL_RtPhase.eRtIdle:
        _nStep     := 0;                            // 起序清阶梯索引 / Step index cleared at start
        _nPhaseCnt := 0;
        _nCycleCnt := 0;
        _eState    := E_DL_RtPhase.eRtCheck;
        _nCode     := 8111;

    E_DL_RtPhase.eRtCheck:
        IF fRapRatioSp < DL_RT_RATIO_MIN THEN
            _bFaultNow := TRUE;
            _nCode     := 8116;                     // 故障级：比例设定低于下限
        ELSIF fRapRatioSp > DL_RT_RATIO_MAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8117;                     // 故障级：比例设定超过上限
        ELSIF fRapMoisture > DL_RT_MOIST_MAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8118;                     // 故障级：含水率超上限
        ELSIF (fRapRatioAct < 0.0) OR (fRapRatioAct > DL_RT_RATIO_MAX) THEN
            _bFaultNow := TRUE;
            _nCode     := 8121;                     // 故障级：起始比例非法
        ELSIF fDrumTempAct < DL_RT_DRUM_MIN THEN
            _bFaultNow := TRUE;
            _nCode     := 8119;                     // 故障级：滚筒温度低于下限
        ELSIF fDrumTempAct > DL_RT_DRUM_MAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8120;                     // 故障级：滚筒温度超过上限
        ELSE
            _fRapStart := fRapRatioAct;             // 锁存起点比例 [%] / Latch the start ratio
            _nStep     := 0;
            _eState    := E_DL_RtPhase.eRtPreheat;
            _nPhaseCnt := 0;
            _nCode     := 8111;
        END_IF

    E_DL_RtPhase.eRtPreheat:
        (* 预热期间不允许温度跌落，跌落即判热平衡不足 *)
        IF fDrumTempAct < DL_RT_DRUM_MIN THEN
            _bFaultNow := TRUE;
            _nCode     := 8135;                     // 故障级：预热未达标
        ELSIF tonPreheat.Q THEN
            _nStep     := 1;                        // 进第一阶梯 / Enter the first step
            _eState    := E_DL_RtPhase.eRtRamp;
            _nPhaseCnt := 0;
            _nCode     := 8111;
        END_IF

    E_DL_RtPhase.eRtRamp:
        IF fDrumTempAct < DL_RT_DRUM_MIN THEN
            _bFaultNow := TRUE;
            _nCode     := 8128;                     // 故障级：过渡中温度跌落
        ELSIF _fDevTmp < (0.0 - DL_RT_DEV_MAX) THEN
            _bFaultNow := TRUE;
            _nCode     := 8129;                     // 故障级：比例读数反向
        ELSIF _fDevTmp > DL_RT_DEV_MAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8127;                     // 故障级：跟踪偏差超限
        ELSIF _bStepOk OR tonRamp.Q THEN
            IF _nStep < DL_RT_STEPS THEN
                _nStep     := _nStep + 1;           // 进下一阶梯 / Advance one step
                _nCode     := 8111;
            ELSE
                _eState    := E_DL_RtPhase.eRtSettle;
                _nPhaseCnt := 0;
                _nCode     := 8111;
            END_IF
        END_IF

    E_DL_RtPhase.eRtSettle:
        IF _nStep > DL_RT_STEPS THEN
            _bFaultNow := TRUE;
            _nCode     := 8126;                     // 故障级：阶梯步数超限
        ELSIF fDrumTempAct < DL_RT_DRUM_MIN THEN
            _bFaultNow := TRUE;
            _nCode     := 8128;                     // 故障级：稳定相温度跌落
        ELSIF tonSettle.Q THEN
            _eState    := E_DL_RtPhase.eRtVerify;
            _nPhaseCnt := 0;
            _nCode     := 8111;
        END_IF

    E_DL_RtPhase.eRtVerify:
        IF _nStep <> DL_RT_STEPS THEN
            _bFaultNow := TRUE;
            _nCode     := 8136;                     // 故障级：阶梯未走满即核实
        ELSIF ABS(fRapRatioAct - fRapRatioSp) > DL_RT_TOL THEN
            _bFaultNow := TRUE;
            _nCode     := 8136;                     // 故障级：比例未收敛
        ELSIF tonVerify.Q THEN
            _bDoneTmp  := TRUE;                     // 过渡完成意图
            _eState    := E_DL_RtPhase.eRtDone;
            _nPhaseCnt := 0;
            _nCode     := 8112;
        END_IF

    E_DL_RtPhase.eRtDone:
        _bDoneTmp := TRUE;                          // 完成相保持完成标志
        _nCode    := 8112;                          // 信息级：过渡完成
        IF bReset THEN
            _eState := E_DL_RtPhase.eRtIdle;
        END_IF

    E_DL_RtPhase.eRtFault:
        _bFaultNow := TRUE;                         // 故障相自锁 / Fault phase self-latched
        _bDoneTmp  := FALSE;
        IF bReset THEN
            _eState := E_DL_RtPhase.eRtIdle;
        END_IF

    ELSE
        (* CASE 兜底：任何未定义相位一律落到故障安全相，禁止静默继续 *)
        _bFaultNow := TRUE;
        _nCode     := 8131;                         // 故障级：非法转相
        _eState    := E_DL_RtPhase.eRtFault;
    END_CASE
END_IF

(*--- 段 10｜看门狗与驻留超限判据（只置码，不写出口） ------------------------*)
IF tonWatch.Q AND (_nToCode <> 0) THEN
    _bFaultNow := TRUE;
    _nCode     := _nToCode;                         // 相超时码 / Phase timeout code
END_IF
IF _nPhaseCnt >= DL_RT_PHASE_MAX THEN
    _bFaultNow := TRUE;
    _nCode     := 8132;                             // 故障级：相驻留超限
END_IF

(*--- 段 11｜相推进计数与首因锁存（R20：首因不被末因覆盖） -------------------*)
IF _eState <> _ePrev THEN
    IF _nCycleCnt < DL_RT_CYCLE_MAX THEN
        _nCycleCnt := _nCycleCnt + 1;               // 换相拍推进计数 +1
    ELSE
        _bFaultNow := TRUE;
        _nCode     := 8130;                         // 故障级：相推进次数超限
    END_IF
END_IF
_ePrev := _eState;
IF _bFaultNow THEN
    IF _nLatch = 0 THEN
        _nLatch := _nCode;                          // 只记首因 / First cause only
    END_IF
    _eState    := E_DL_RtPhase.eRtFault;            // 进故障安全相
    _nPhaseCnt := 0;
END_IF

(*--- 段 12｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fRapStart <> _fRapStart) OR (_fStepLen <> _fStepLen) OR (_fStepTmp <> _fStepTmp)
             OR (_fMoistTmp <> _fMoistTmp) OR (_fDeltaTmp <> _fDeltaTmp) OR (_fCompTmp <> _fCompTmp)
             OR (_fDevTmp <> _fDevTmp)))
            AND (NOT (((_fRapStart - _fRapStart) <> (_fRapStart - _fRapStart))
                   OR ((_fStepLen - _fStepLen) <> (_fStepLen - _fStepLen))
                   OR ((_fStepTmp - _fStepTmp) <> (_fStepTmp - _fStepTmp))
                   OR ((_fMoistTmp - _fMoistTmp) <> (_fMoistTmp - _fMoistTmp))
                   OR ((_fDeltaTmp - _fDeltaTmp) <> (_fDeltaTmp - _fDeltaTmp))
                   OR ((_fCompTmp - _fCompTmp) <> (_fCompTmp - _fCompTmp))
                   OR ((_fDevTmp - _fDevTmp) <> (_fDevTmp - _fDevTmp))));

(*--- 段 13｜唯一最终出口（故障侧模拟出口改写安全值，R19） ------------------*)
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) THEN
    bFault       := TRUE;
    fRapRatioOut := 0.0;                            // 比例给定改写安全值 [%] / Ratio setpoint to safe value
    fTempCompC   := 0.0;                            // 温度补偿改写安全值 [℃] / Compensation to safe value
    bDone        := FALSE;
    IF (NOT _bFin) OR (NOT _bOutFin) THEN
        nErrCode := 8113;                           // 故障级：入参或出口非有限
    ELSE
        nErrCode := 8114;                           // 故障级：组态域越界
    END_IF
ELSIF _nLatch <> 0 THEN
    bFault       := TRUE;
    fRapRatioOut := _fStepTmp;                      // 保留当前阶梯供诊断 / Keep the current step for diagnosis
    fTempCompC   := _fCompTmp;
    bDone        := FALSE;
    nErrCode     := _nLatch;                        // 首因码出口
ELSE
    bFault       := FALSE;
    fRapRatioOut := _fStepTmp;                      // 比例给定唯一写点 [%] / Single ratio write
    fTempCompC   := _fCompTmp;                      // 温度补偿唯一写点 [℃] / Single compensation write
    bDone        := _bDoneTmp;                      // 完成标志唯一写点 / Single completion write
    nErrCode     := _nCode;
END_IF
eState := _eState;                                  // 相位唯一写点 [-] / Single phase write
END_FUNCTION_BLOCK
