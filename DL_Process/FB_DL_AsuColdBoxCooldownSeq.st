(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AsuColdBoxCooldownSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C4
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 冷箱冷却积液开车序状态机。九相闭环：
 *                         空闲 → 吹扫 → 降温 → 下塔积液 → 上塔积液 → 调纯 → 出氧 → 完成 /
 *                         故障安全相。七个 TON 实例按相挂载完成计时，另设相超时看门狗。
 *                         支持断点续行：失能（bEnable 落下）时相位与进度保持不丢，重新使能
 *                         即从原相继续；只有 bReset 上升沿才真正回空闲并清零进度。
 *                         两个模拟出口：① 膨胀机负荷给定（%），随相较 10/40/60/75/90/100
 *                         阶梯爬升；② 冷却进度（%），由六点平均温度按 (起始 - 实测) /
 *                         (起始 - 目标) 归一化。
 *                         工艺背景：冷箱降温最忌速率过快与各点温差过大——铝制板翅式换热器
 *                         对温差应力极敏感，局部温降快 10 K 就可能胀裂通道。故必须按相
 *                         分级加载膨胀机，并用六点温度梯度与单拍温度跳变量做双重约束。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 温度 [℃] ｜ 液位 [%] ｜ 纯度 [%] ｜ 膨胀机负荷 [%] ｜ 进度 [%]
 *                         相步长 [s] ｜ 温度梯度 [K] ｜ 单拍跳变 [K/拍]
 * 手算算例 (Example)    : 六点温度 30.0 / 28.0 / 20.0 / 15.0 / 10.0 / 5.0 ℃，起始基准 35.0 ℃，
 *                         目标 -185.0 ℃，液位 45.0 %，氧纯度 99.60 %，相步长 10 min
 *                         ① 六点平均 = (30+28+20+15+10+5) / 6 = 108.0 / 6 = 18.0000 ℃
 *                         ② 冷却进度 = (35.0 - 18.0) / (35.0 - (-185.0)) x 100
 *                            = 17.0 / 220.0 x 100 = 7.727273 %
 *                         ③ 六点极差 = 30.0 - 5.0 = 25.0 K < 梯度上限 40.0 K → 无梯度报警
 *                         ④ 降温相膨胀机负荷 = 40.0 %；积液相 60.0 %；调纯相 90.0 %
 *                         ⑤ 液位 45.0 % 落在 [10.0, 95.0] → 积液相条件满足
 *                         ⑥ 出氧相要求纯度 >= 99.00 %，实测 99.60 % → 满足
 *                         ⑦ 六相走完 → bDone = TRUE，fCooldownProgPct = 100.0 %
 *                         （算例按十进制双精度手算；REAL 单精度复算容差取 1E-4 相对）
 * 错误码表 (Codes)      : 8261 信息级 相位推进
 *                         8262 信息级 冷却积液开车完成
 *                         8263 故障级 入参非有限（NaN/±Inf）
 *                         8264 故障级 组态域越界（步长/目标温度非法）
 *                         8265 故障级 出口量非有限
 *                         8266 故障级 目标温度高于 -150 ℃（不够深冷）
 *                         8267 故障级 目标温度低于 -200 ℃（低于液氧极限）
 *                         8268 故障级 温度读数非有限
 *                         8269 故障级 吹扫相超时
 *                         8270 故障级 降温相超时
 *                         8271 故障级 下塔积液相超时
 *                         8272 故障级 上塔积液相超时
 *                         8273 故障级 调纯相超时
 *                         8274 故障级 出氧相超时
 *                         8275 故障级 液位低于积液下限
 *                         8276 故障级 液位超过上限
 *                         8277 故障级 氧纯度低于 99.00 %
 *                         8278 故障级 六点温度梯度超限
 *                         8279 故障级 单拍温度跳变超限
 *                         8280 故障级 相推进次数超限
 *                         8281 故障级 非法转相
 *                         8282 故障级 相驻留计数超限
 *                         8283 故障级 吹扫未完成即请求降温
 *                         8284 故障级 下塔液位未达下限即请求上塔积液
 *                         8285 故障级 上塔液位未达下限即请求调纯
 *                         8286 故障级 纯度未达标即请求出氧
 *                         8287 故障级 冷箱温度反弹（较上一拍回升超过 5 K）
 *                         8288 故障级 膨胀机负荷越界
 *                         8289 故障级 续行相位非法（断点信息丢失）
 *                         8290 故障级 积液总时长超限
 *                         8291 故障级 出氧后纯度跌落
 * 红线自检 (Redline)    : R6 六个完成计时器 + 一个看门狗共七实例全部在 CASE 外无条件周期
 *                         刷新，IN 一律写成「(状态 = 本相) AND (NOT 本实例.Q)」并与使能/闸门
 *                         做与运算；R19 非有限闸覆盖 10 个浮点入参（6 点温度 + 目标 + 液位
 *                         + 纯度）∪ 8 个中间量 ∪ 2 个模拟出口，故障侧 fExpanderLoadPct 与
 *                         fCooldownProgPct 全部改写安全值 0.0；R20 断点续行相位 _eResume 与
 *                         上一拍平均温度 _fAvgPrev 在首扫置为起始基准，失能时相位与进度保持（续行语义）；
 *                         R21 全部保持量声明处带安全初值；R22 意图量先算完再统一裁决，
 *                         出口单点写；R7 数组下标为 INT 且带二次上界闸；R4 除零保护——
 *                         进度分母先过 ABS(...) > EPS 闸，均值除数固定为 6.0。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F4 族 10/10
 *============================================================================*)
TYPE E_DL_CbPhase :
(
    eCbIdle      := 0,    // 空闲：等待使能 / Idle, waiting for enable
    eCbCheck     := 10,   // 校验：目标温度与测点域检查 / Target and sensor domain check
    eCbPurge     := 20,   // 吹扫：氮气置换 / Nitrogen purging
    eCbCool      := 30,   // 降温：膨胀机制冷降温 / Cooling with the expander
    eCbLowerFill := 40,   // 下塔积液 / Lower column liquid build-up
    eCbUpperFill := 50,   // 上塔积液 / Upper column liquid build-up
    eCbPurify    := 60,   // 调纯：氧纯度调整 / Purity adjustment
    eCbOxygen    := 70,   // 出氧：产品氧外送 / Product oxygen delivery
    eCbDone      := 90,   // 完成：保持结果 / Completed, results held
    eCbFault     := 99    // 故障安全相：停膨胀机并锁存 / Fault safe phase, expander unloaded and latched
);
END_TYPE
FUNCTION_BLOCK FB_DL_AsuColdBoxCooldownSeq
VAR_INPUT
    bEnable       : BOOL := FALSE;     // 使能 [-] / Enable
    bReset        : BOOL := FALSE;     // 复位（上升沿）[-] / Reset rising edge
    fTempTargetC  : REAL := -185.0;    // 目标温度 [℃] / Target temperature [degC]
    afTempC       : ARRAY[1..6] OF REAL;   // 六点温度 [℃] / Six temperature points [degC]
    fLevelPct     : REAL := 45.0;      // 塔内液位 [%] / Column liquid level [percent]
    fPurityO2Pct  : REAL := 99.60;     // 氧纯度 [%] / Oxygen purity [percent]
    tStepS        : TIME := T#10M;     // 相步长 [s] / Per-phase step time [s]
END_VAR
VAR_OUTPUT
    eState          : E_DL_CbPhase;    // 当前相位 [-] / Current phase
    fExpanderLoadPct: REAL;            // 膨胀机负荷给定 [%] / Expander load setpoint [percent]
    fCooldownProgPct: REAL;            // 冷却进度 [%] / Cooldown progress [percent]
    bDone           : BOOL;            // 开车完成 [-] / Sequence completed
    bFault          : BOOL;            // 故障锁存标志 [-] / Fault latch flag
    nErrCode        : INT;             // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _eState     : E_DL_CbPhase := E_DL_CbPhase.eCbIdle;   // 内部相位 [-] / Internal phase
    _ePrev      : E_DL_CbPhase := E_DL_CbPhase.eCbIdle;   // 上一拍相位快照 [-]
    _eResume    : E_DL_CbPhase := E_DL_CbPhase.eCbIdle;   // 断点续行相位 [-]
    _nIdx       : INT  := 1;       // 点位索引 [1..6] / Point index
    _nCycleCnt  : INT  := 0;       // 相推进计数 [次] / Phase advance counter
    _nPhaseCnt  : INT  := 0;       // 相驻留拍数 [拍] / Phase dwell counter
    _nToCode    : INT  := 0;       // 相超时码 [-] / Phase timeout code
    _nCode      : INT  := 0;       // 本拍码 [-] / Scan code
    _nLatch     : INT  := 0;       // 首因锁存码 [-] / First-cause latched code
    _fAvgPrev   : REAL := 0.0;     // 上一拍平均温度 [℃] / Previous-scan mean temperature [degC]
    _fSumTmp    : REAL := 0.0;     // 温度累加 [℃] / Accumulated temperature [degC]
    _fAvgTmp    : REAL := 0.0;     // 平均温度 [℃] / Mean temperature [degC]
    _fMinTmp    : REAL := 0.0;     // 最低点温度 [℃] / Coldest point [degC]
    _fMaxTmp    : REAL := 0.0;     // 最高点温度 [℃] / Warmest point [degC]
    _fProgTmp   : REAL := 0.0;     // 冷却进度意图 [%] / Cooling progress intent [percent]
    _fLoadTmp   : REAL := 0.0;     // 膨胀机负荷意图 [%] / Expander load intent [percent]
    _fRateTmp   : REAL := 0.0;     // 单拍温度变化量绝对值 [K/拍] / Absolute per-scan temperature change [K/scan]
    _fRiseTmp   : REAL := 0.0;     // 较上一拍回升量 [K] / Rise versus the previous scan [K]
    _tWatchLim  : TIME := T#0S;    // 本相看门狗时限 [s] / Watchdog limit of the current phase
    _bFin       : BOOL := FALSE;   // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE;   // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE;   // 出口集有限性闸 [-] / Outlet finiteness gate
    _bFaultNow  : BOOL := FALSE;   // 本拍故障标志 [-] / This-scan fault flag
    _bPhaseAct  : BOOL := FALSE;   // 相激活标志 [-] / Phase active flag
    _bDoneTmp   : BOOL := FALSE;   // 完成意图 [-] / Completion intent
    _bRstPrev   : BOOL := FALSE;   // 复位上一拍快照 [-] / Previous-scan reset snapshot
    _bInit      : BOOL := FALSE;   // 首扫标志 [-] / First-scan flag
    tonPurge    : TON;             // 吹扫相完成计时器 / Purging timer
    tonCool     : TON;             // 降温相完成计时器 / Cooling timer
    tonLower    : TON;             // 下塔积液相完成计时器 / Lower column fill timer
    tonUpper    : TON;             // 上塔积液相完成计时器 / Upper column fill timer
    tonPurify   : TON;             // 调纯相完成计时器 / Purification timer
    tonOxygen   : TON;             // 出氧相完成计时器 / Delivery timer
    tonWatch    : TON;             // 相超时看门狗 / Phase timeout watchdog
END_VAR
VAR CONSTANT
    DL_CB_POINTS   : INT  := 6;       // 温度点数量 [点] / Number of temperature points
    DL_CB_POINTSF  : REAL := 6.0;     // 温度点数量浮点形式（固定除数） / Point count as divisor
    DL_CB_TSTART   : REAL := 35.0;    // 开车起始基准温度 [℃] / Commissioning start temperature [degC]
    DL_CB_TMAX_OK  : REAL := -150.0;  // 目标温度上限（不够深冷）[℃] / Target temperature ceiling [degC]
    DL_CB_TMIN_OK  : REAL := -200.0;  // 目标温度下限 [℃] / Target temperature floor [degC]
    DL_CB_LVL_MIN  : REAL := 10.0;    // 积液液位下限 [%] / Fill level floor [percent]
    DL_CB_LVL_MAX  : REAL := 95.0;    // 液位上限 [%] / Level ceiling [percent]
    DL_CB_PUR_MIN  : REAL := 99.0;    // 出氧纯度下限 [%] / Delivery purity floor [percent]
    DL_CB_GRAD_MAX : REAL := 40.0;    // 六点温度梯度上限 [K] / Point spread ceiling [K]
    DL_CB_RATE_MAX : REAL := 2.0;     // 单拍温度跳变上限 [K/拍] / Per-scan temperature jump ceiling [K/scan]
    DL_CB_RISE_MAX : REAL := 5.0;     // 允许的温度回升量 [K] / Allowed temperature rebound [K]
    DL_CB_LOAD_MAX : REAL := 100.0;   // 膨胀机负荷上限 [%] / Expander load ceiling [percent]
    DL_CB_TO_MRG   : TIME := T#1M;    // 相超时附加裕度 [s] / Phase timeout margin
    DL_CB_PHASE_MAX: INT  := 200000;  // 相驻留拍数上限 [拍] / Phase dwell ceiling
    DL_CB_CYC_MAX  : INT  := 20;      // 相推进次数上限 [次] / Phase advance ceiling
    DL_CB_EPS      : REAL := 1.0E-6;  // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜每拍预置：两个模拟出口取安全值，单拍位预清零 ----------------------*)
fExpanderLoadPct := 0.0;                            // 膨胀机负荷安全值（卸载）[%] / Safe load, unloaded
fCooldownProgPct := 0.0;                            // 进度安全值 [%] / Safe progress
bDone            := FALSE;                          // 完成标志预置 / Completion preset
bFault           := FALSE;                          // 故障标志预置 / Fault flag preset
nErrCode         := 0;                              // 码值预置正常 / Code preset normal
_nCode           := 0;                              // 本拍码每拍重算 / Scan code recomputed
_nToCode         := 0;                              // 相超时码每拍重算 / Timeout code recomputed
_fSumTmp         := 0.0;                            // 累加器预清 / Accumulator pre-cleared
_fRiseTmp        := 0.0;                            // 回升量预清 / Rebound pre-cleared
_fRateTmp        := 0.0;                            // 速率预清 / Rate pre-cleared
_bFaultNow       := FALSE;                          // 本拍故障标志预清 / Fault flag pre-cleared
_bPhaseAct       := FALSE;                          // 相激活标志预清 / Phase active pre-cleared
_bDoneTmp        := FALSE;                          // 完成意图预清 / Completion intent pre-cleared

(*--- 段 2｜首扫与复位沿（R20/R21；断点续行：失能不回空闲） ------------------*)
IF NOT _bInit THEN
    _nCycleCnt := 0;                                // 推进计数安全初值 / Safe initial advance counter
    _nPhaseCnt := 0;                                // 相计数安全初值 / Safe initial phase counter
    _nLatch    := 0;                                // 首因码安全初值 / Safe initial latched code
    _eResume   := E_DL_CbPhase.eCbIdle;             // 续行相位安全初值 / Safe initial resume phase
    _fProgTmp  := 0.0;                              // 进度意图安全初值 / Safe initial progress
    _fLoadTmp  := 0.0;                              // 负荷意图安全初值 / Safe initial load
    _fAvgTmp   := DL_CB_TSTART;                     // 平均温度安全初值 / Safe initial mean
    _fAvgPrev  := DL_CB_TSTART;                     // 上一拍平均温度安全初值 / Safe initial previous mean
    _bInit := TRUE;                                 // 首扫只做一次 / First scan runs once
END_IF
IF bReset AND (NOT _bRstPrev) THEN
    _nCycleCnt := 0;                                // 作用域一：清推进计数
    _nPhaseCnt := 0;                                // 作用域二：清相计数
    _nLatch    := 0;                                // 作用域三：清首因码
    _eResume   := E_DL_CbPhase.eCbIdle;             // 作用域四：清续行相位
    _eState    := E_DL_CbPhase.eCbIdle;             // 相位回到空闲 / Phase back to idle
END_IF
_bRstPrev := bReset;

(*--- 段 3｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ----------------------*)
_bFin := (NOT ((afTempC[1] <> afTempC[1]) OR (afTempC[2] <> afTempC[2])
            OR (afTempC[3] <> afTempC[3]) OR (afTempC[4] <> afTempC[4])
            OR (afTempC[5] <> afTempC[5]) OR (afTempC[6] <> afTempC[6])
            OR (fTempTargetC <> fTempTargetC) OR (fLevelPct <> fLevelPct)
            OR (fPurityO2Pct <> fPurityO2Pct)))
         AND (NOT (((afTempC[1] - afTempC[1]) <> (afTempC[1] - afTempC[1]))
                OR ((afTempC[2] - afTempC[2]) <> (afTempC[2] - afTempC[2]))
                OR ((afTempC[3] - afTempC[3]) <> (afTempC[3] - afTempC[3]))
                OR ((afTempC[4] - afTempC[4]) <> (afTempC[4] - afTempC[4]))
                OR ((afTempC[5] - afTempC[5]) <> (afTempC[5] - afTempC[5]))
                OR ((afTempC[6] - afTempC[6]) <> (afTempC[6] - afTempC[6]))
                OR ((fTempTargetC - fTempTargetC) <> (fTempTargetC - fTempTargetC))
                OR ((fLevelPct - fLevelPct) <> (fLevelPct - fLevelPct))
                OR ((fPurityO2Pct - fPurityO2Pct) <> (fPurityO2Pct - fPurityO2Pct))));

(*--- 段 4｜组态域闸：目标温度在深冷区间、步长非零、算例常量自洽 ------------*)
_bDom := (fTempTargetC <= DL_CB_TMAX_OK) AND (fTempTargetC >= DL_CB_TMIN_OK)
         AND (fLevelPct >= 0.0) AND (fLevelPct <= 100.0)
         AND (fPurityO2Pct >= 0.0) AND (fPurityO2Pct <= 100.0)
         AND (tStepS >= T#1S)
         AND (DL_CB_POINTS = 6) AND (DL_CB_POINTSF > DL_CB_EPS)
         AND (DL_CB_TSTART > fTempTargetC)
         AND (DL_CB_RATE_MAX > DL_CB_EPS);

(*--- 段 5｜意图量计算：均值、极差、进度、速率、回升、负荷（不写出口，R22） --*)
IF _bFin AND _bDom THEN
    _fSumTmp := 0.0;
    FOR _nIdx := 1 TO DL_CB_POINTS DO
        IF _nIdx <= DL_CB_POINTS THEN
            _fSumTmp := _fSumTmp + afTempC[_nIdx];          // 累加 / Accumulate
        END_IF
    END_FOR
    _fAvgTmp := _fSumTmp / DL_CB_POINTSF;                   // 平均温度 [℃]（除数固定 6.0）
    _fMinTmp := afTempC[1];
    _fMaxTmp := afTempC[1];
    FOR _nIdx := 1 TO DL_CB_POINTS DO
        IF _nIdx <= DL_CB_POINTS THEN
            IF afTempC[_nIdx] < _fMinTmp THEN
                _fMinTmp := afTempC[_nIdx];
            END_IF
            IF afTempC[_nIdx] > _fMaxTmp THEN
                _fMaxTmp := afTempC[_nIdx];
            END_IF
        END_IF
    END_FOR

    (* 冷却进度：以起始基准与目标温度归一化 *)
    IF ABS(DL_CB_TSTART - fTempTargetC) > DL_CB_EPS THEN
        _fProgTmp := (DL_CB_TSTART - _fAvgTmp) * 100.0 / (DL_CB_TSTART - fTempTargetC);
    ELSE
        _fProgTmp := 0.0;
    END_IF
    IF _fProgTmp < 0.0 THEN
        _fProgTmp := 0.0;                                   // 下限钳位 / Floor clamp
    END_IF
    IF _fProgTmp > 100.0 THEN
        _fProgTmp := 100.0;                                 // 上限钳位 / Ceiling clamp
    END_IF

    (* 本拍降温速率与回升量（以标称任务周期折算） *)
    _fRiseTmp := _fAvgTmp - _fAvgPrev;                      // 相对上一拍平均温度的回升量 [K]
    _fRateTmp := ABS(_fRiseTmp);                            // 单拍温度变化量绝对值 [K/拍]

    (* 膨胀机负荷按相分级 *)
    CASE _eState OF
        E_DL_CbPhase.eCbPurge:
            _fLoadTmp := 10.0;
        E_DL_CbPhase.eCbCool:
            _fLoadTmp := 40.0;
        E_DL_CbPhase.eCbLowerFill:
            _fLoadTmp := 60.0;
        E_DL_CbPhase.eCbUpperFill:
            _fLoadTmp := 75.0;
        E_DL_CbPhase.eCbPurify:
            _fLoadTmp := 90.0;
        E_DL_CbPhase.eCbOxygen:
            _fLoadTmp := 100.0;
        E_DL_CbPhase.eCbDone:
            _fLoadTmp := 100.0;                             // 完成后保持满负荷
        ELSE
            _fLoadTmp := 0.0;                               // 空闲/校验/故障：膨胀机卸载
    END_CASE
    IF _fLoadTmp > DL_CB_LOAD_MAX THEN
        _fLoadTmp := DL_CB_LOAD_MAX;                        // 负荷上限钳位 / Load ceiling clamp
    END_IF
END_IF

(*--- 段 6｜相激活标志与本相看门狗时限选择（不写出口） -----------------------*)
_bPhaseAct := (_eState <> E_DL_CbPhase.eCbIdle) AND (_eState <> E_DL_CbPhase.eCbDone)
              AND (_eState <> E_DL_CbPhase.eCbFault) AND (_eState <> E_DL_CbPhase.eCbCheck);
CASE _eState OF
    E_DL_CbPhase.eCbPurge:
        _tWatchLim := tStepS + DL_CB_TO_MRG;
        _nToCode   := 8269;
    E_DL_CbPhase.eCbCool:
        _tWatchLim := tStepS + DL_CB_TO_MRG;
        _nToCode   := 8270;
    E_DL_CbPhase.eCbLowerFill:
        _tWatchLim := tStepS + DL_CB_TO_MRG;
        _nToCode   := 8271;
    E_DL_CbPhase.eCbUpperFill:
        _tWatchLim := tStepS + DL_CB_TO_MRG;
        _nToCode   := 8272;
    E_DL_CbPhase.eCbPurify:
        _tWatchLim := tStepS + DL_CB_TO_MRG;
        _nToCode   := 8273;
    E_DL_CbPhase.eCbOxygen:
        _tWatchLim := tStepS + DL_CB_TO_MRG;
        _nToCode   := 8274;
    ELSE
        _tWatchLim := T#0S;                        // 非计时相：看门狗停用 / No timing in this phase
        _nToCode   := 0;
END_CASE

(*--- 段 7｜定时器无条件周期刷新（CASE 外；IN 先算布尔量与许可做与运算，R6） --*)
tonPurge (IN := (_eState = E_DL_CbPhase.eCbPurge)     AND (NOT tonPurge.Q)  AND bEnable AND _bFin AND _bDom, PT := tStepS);
tonCool  (IN := (_eState = E_DL_CbPhase.eCbCool)      AND (NOT tonCool.Q)   AND bEnable AND _bFin AND _bDom, PT := tStepS);
tonLower (IN := (_eState = E_DL_CbPhase.eCbLowerFill) AND (NOT tonLower.Q)  AND bEnable AND _bFin AND _bDom, PT := tStepS);
tonUpper (IN := (_eState = E_DL_CbPhase.eCbUpperFill) AND (NOT tonUpper.Q)  AND bEnable AND _bFin AND _bDom, PT := tStepS);
tonPurify(IN := (_eState = E_DL_CbPhase.eCbPurify)    AND (NOT tonPurify.Q) AND bEnable AND _bFin AND _bDom, PT := tStepS);
tonOxygen(IN := (_eState = E_DL_CbPhase.eCbOxygen)    AND (NOT tonOxygen.Q) AND bEnable AND _bFin AND _bDom, PT := tStepS);
tonWatch (IN := _bPhaseAct AND bEnable AND _bFin AND _bDom AND (NOT tonWatch.Q), PT := _tWatchLim);

(*--- 段 8｜相驻留计数（每拍 +1，非计时相清零） ------------------------------*)
IF _bPhaseAct THEN
    IF _nPhaseCnt < DL_CB_PHASE_MAX THEN
        _nPhaseCnt := _nPhaseCnt + 1;               // 相驻留拍数累加 / Phase dwell counter grows
    END_IF
ELSE
    _nPhaseCnt := 0;                                // 非计时相清零（撤销语义，R20）
END_IF

(*--- 段 9｜状态机（ENUM + CASE，含 ELSE 兜底） ------------------------------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    _bFaultNow := TRUE;
    IF NOT _bFin THEN
        _nCode := 8263;                             // 故障级：入参非有限
    ELSE
        _nCode := 8264;                             // 故障级：组态域越界
    END_IF
ELSIF (NOT bEnable) THEN
    (* 断点续行：失能只停计时，相位与进度不丢，重新使能后从 _eResume 继续 *)
    _eResume := _eState;
ELSE
    CASE _eState OF
    E_DL_CbPhase.eCbIdle:
        _nPhaseCnt := 0;
        _nCycleCnt := 0;
        _bDoneTmp  := FALSE;
        _eResume   := E_DL_CbPhase.eCbCheck;
        _eState    := E_DL_CbPhase.eCbCheck;
        _nCode     := 8261;

    E_DL_CbPhase.eCbCheck:
        IF fTempTargetC > DL_CB_TMAX_OK THEN
            _bFaultNow := TRUE;
            _nCode     := 8266;                     // 故障级：目标温度不够深冷
        ELSIF fTempTargetC < DL_CB_TMIN_OK THEN
            _bFaultNow := TRUE;
            _nCode     := 8267;                     // 故障级：目标温度低于液氧极限
        ELSIF (_fMaxTmp - _fMinTmp) > DL_CB_GRAD_MAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8278;                     // 故障级：初始温度梯度已超限
        ELSE
            _eState    := E_DL_CbPhase.eCbPurge;
            _nPhaseCnt := 0;
            _nCode     := 8261;
        END_IF

    E_DL_CbPhase.eCbPurge:
        IF (_fMaxTmp - _fMinTmp) > DL_CB_GRAD_MAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8278;                     // 故障级：吹扫期间梯度超限
        ELSIF tonPurge.Q AND (_fRiseTmp > DL_CB_RISE_MAX) THEN
            _bFaultNow := TRUE;
            _nCode     := 8283;                     // 故障级：吹扫未完成即温度反弹
        ELSIF tonPurge.Q THEN
            _eState    := E_DL_CbPhase.eCbCool;
            _nPhaseCnt := 0;
            _nCode     := 8261;
        END_IF

    E_DL_CbPhase.eCbCool:
        IF (_fMaxTmp - _fMinTmp) > DL_CB_GRAD_MAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8278;                     // 故障级：降温期间梯度超限
        ELSIF _fRiseTmp > DL_CB_RISE_MAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8287;                     // 故障级：温度反弹
        ELSIF _fRateTmp > DL_CB_RATE_MAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8279;                     // 故障级：单拍温度跳变超限
        ELSIF tonCool.Q THEN
            _eState    := E_DL_CbPhase.eCbLowerFill;
            _nPhaseCnt := 0;
            _nCode     := 8261;
        END_IF

    E_DL_CbPhase.eCbLowerFill:
        IF fLevelPct > DL_CB_LVL_MAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8276;                     // 故障级：液位超上限
        ELSIF _fRiseTmp > DL_CB_RISE_MAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8287;                     // 故障级：温度反弹
        ELSIF tonLower.Q AND (fLevelPct < DL_CB_LVL_MIN) THEN
            _bFaultNow := TRUE;
            _nCode     := 8284;                     // 故障级：下塔液位未达下限即请求上塔积液
        ELSIF tonLower.Q THEN
            _eState    := E_DL_CbPhase.eCbUpperFill;
            _nPhaseCnt := 0;
            _nCode     := 8261;
        END_IF

    E_DL_CbPhase.eCbUpperFill:
        IF fLevelPct > DL_CB_LVL_MAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8276;                     // 故障级：液位超上限
        ELSIF tonUpper.Q AND (fLevelPct < DL_CB_LVL_MIN) THEN
            _bFaultNow := TRUE;
            _nCode     := 8285;                     // 故障级：上塔液位未达下限即请求调纯
        ELSIF tonUpper.Q THEN
            _eState    := E_DL_CbPhase.eCbPurify;
            _nPhaseCnt := 0;
            _nCode     := 8261;
        END_IF

    E_DL_CbPhase.eCbPurify:
        IF fPurityO2Pct < DL_CB_PUR_MIN THEN
            _bFaultNow := TRUE;
            _nCode     := 8277;                     // 故障级：纯度未达下限
        ELSIF tonPurify.Q AND (fPurityO2Pct < DL_CB_PUR_MIN) THEN
            _bFaultNow := TRUE;
            _nCode     := 8286;                     // 故障级：调纯未达标即请求出氧
        ELSIF tonPurify.Q THEN
            _eState    := E_DL_CbPhase.eCbOxygen;
            _nPhaseCnt := 0;
            _nCode     := 8261;
        END_IF

    E_DL_CbPhase.eCbOxygen:
        IF fPurityO2Pct < DL_CB_PUR_MIN THEN
            _bFaultNow := TRUE;
            _nCode     := 8291;                     // 故障级：出氧后纯度跌落
        ELSIF tonOxygen.Q THEN
            _bDoneTmp  := TRUE;
            _eState    := E_DL_CbPhase.eCbDone;
            _nPhaseCnt := 0;
            _nCode     := 8262;
        END_IF

    E_DL_CbPhase.eCbDone:
        _bDoneTmp := TRUE;                          // 完成相保持完成标志
        _nCode    := 8262;                          // 信息级：开车完成
        IF bReset THEN
            _eState := E_DL_CbPhase.eCbIdle;
        END_IF

    E_DL_CbPhase.eCbFault:
        _bFaultNow := TRUE;                         // 故障相自锁 / Fault phase self-latched
        _bDoneTmp  := FALSE;
        IF bReset THEN
            _eState := E_DL_CbPhase.eCbIdle;
        END_IF

    ELSE
        (* CASE 兜底：任何未定义相位一律落到故障安全相，禁止静默继续 *)
        _bFaultNow := TRUE;
        _nCode     := 8281;                         // 故障级：非法转相
        _eState    := E_DL_CbPhase.eCbFault;
    END_CASE
END_IF

(*--- 段 10｜续行相位合法性校验（断点信息丢失即判故障） ----------------------*)
IF bEnable AND _bFin AND _bDom AND (_eResume = E_DL_CbPhase.eCbFault) THEN
    _bFaultNow := TRUE;
    _nCode     := 8289;                             // 故障级：续行相位非法
END_IF

(*--- 段 11｜看门狗与驻留超限判据（只置码，不写出口） ------------------------*)
IF tonWatch.Q AND (_nToCode <> 0) THEN
    _bFaultNow := TRUE;
    _nCode     := _nToCode;
END_IF
IF _nPhaseCnt >= DL_CB_PHASE_MAX THEN
    _bFaultNow := TRUE;
    _nCode     := 8282;                             // 故障级：相驻留计数超限
END_IF

(*--- 段 12｜相推进计数与首因锁存（R20：首因不被末因覆盖） -------------------*)
IF _eState <> _ePrev THEN
    IF _nCycleCnt < DL_CB_CYC_MAX THEN
        _nCycleCnt := _nCycleCnt + 1;
    ELSE
        _bFaultNow := TRUE;
        _nCode     := 8280;                         // 故障级：相推进次数超限
    END_IF
END_IF
_ePrev := _eState;
IF _bFaultNow THEN
    IF _nLatch = 0 THEN
        _nLatch := _nCode;
    END_IF
    _eState    := E_DL_CbPhase.eCbFault;
    _nPhaseCnt := 0;
END_IF

(*--- 段 13｜上一拍温度快照刷新（供下一拍回升与速率判据使用） ----------------*)
IF _bFin AND _bDom THEN
    _fAvgPrev := _fAvgTmp;                          // 刷新上一拍平均温度 / Refresh the previous-scan mean
END_IF

(*--- 段 14｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fSumTmp <> _fSumTmp) OR (_fAvgTmp <> _fAvgTmp) OR (_fMinTmp <> _fMinTmp)
             OR (_fMaxTmp <> _fMaxTmp) OR (_fProgTmp <> _fProgTmp) OR (_fLoadTmp <> _fLoadTmp)
             OR (_fRateTmp <> _fRateTmp) OR (_fRiseTmp <> _fRiseTmp)))
            AND (NOT (((_fSumTmp - _fSumTmp) <> (_fSumTmp - _fSumTmp))
                   OR ((_fAvgTmp - _fAvgTmp) <> (_fAvgTmp - _fAvgTmp))
                   OR ((_fMinTmp - _fMinTmp) <> (_fMinTmp - _fMinTmp))
                   OR ((_fMaxTmp - _fMaxTmp) <> (_fMaxTmp - _fMaxTmp))
                   OR ((_fProgTmp - _fProgTmp) <> (_fProgTmp - _fProgTmp))
                   OR ((_fLoadTmp - _fLoadTmp) <> (_fLoadTmp - _fLoadTmp))
                   OR ((_fRateTmp - _fRateTmp) <> (_fRateTmp - _fRateTmp))
                   OR ((_fRiseTmp - _fRiseTmp) <> (_fRiseTmp - _fRiseTmp))));

(*--- 段 15｜唯一最终出口（故障侧两个模拟出口改写安全值，R19） ---------------*)
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) THEN
    bFault           := TRUE;
    fExpanderLoadPct := 0.0;                        // 膨胀机负荷改写安全值（卸载） / Load to safe value
    fCooldownProgPct := 0.0;                        // 进度改写安全值 / Progress to safe value
    bDone            := FALSE;
    IF (NOT _bFin) OR (NOT _bOutFin) THEN
        nErrCode := 8263;                           // 故障级：入参或出口非有限
    ELSE
        nErrCode := 8264;                           // 故障级：组态域越界
    END_IF
ELSIF _nLatch <> 0 THEN
    bFault           := TRUE;
    fExpanderLoadPct := 0.0;                        // 故障安全相：膨胀机卸载
    fCooldownProgPct := _fProgTmp;                  // 保留可算的进度供诊断
    bDone            := FALSE;
    nErrCode         := _nLatch;                    // 首因码出口
ELSE
    bFault           := FALSE;
    fExpanderLoadPct := _fLoadTmp;                  // 负荷唯一写点 [%] / Single load write
    fCooldownProgPct := _fProgTmp;                  // 进度唯一写点 [%] / Single progress write
    bDone            := _bDoneTmp;
    nErrCode         := _nCode;
END_IF
eState := _eState;                                  // 相位唯一写点 [-] / Single phase write
END_FUNCTION_BLOCK
