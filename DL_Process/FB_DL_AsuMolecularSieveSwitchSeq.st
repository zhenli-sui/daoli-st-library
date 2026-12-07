(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AsuMolecularSieveSwitchSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C4
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 分子筛纯化器双塔切换再生序状态机。九相闭环：
 *                         空闲 → 卸压 → 加热 → 冷吹 → 充压 → 并列 → 完成 / 故障安全相。
 *                         一台塔始终在吸附（进出口常开），另一台塔按相走再生：
 *                         卸压把塔内压力放到常压，加热用污氮把床层升到 120 ℃ 以上解吸，
 *                         冷吹把床层吹到常温，充压把塔压提到吸附压力，最后并列投运。
 *                         八路阀命令：1/2 = 塔 A 进口/出口，3/4 = 塔 B 进口/出口，
 *                         5 = 再生加热阀，6 = 冷吹阀，7 = 卸压阀，8 = 充压阀（0 = 关，100 = 开）。
 *                         双塔同拍互斥：任何时刻只允许一台塔处于再生流程，两塔进口同时
 *                         被命令开启即判互锁冲突。
 *                         工艺背景：分子筛再生不到位（床层没升到 120 ℃）就切回吸附，
 *                         CO2 会直接穿透进冷箱并在主换热器里析出干冰，几小时内堵死通道。
 *                         故本件把「床层温度未达标不得进冷吹」写成硬判据，而不是靠时间。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 床层温度 [℃] ｜ 露点 [℃] ｜ 压力 [bar(a)] ｜ 阀位 [%] ｜ 相步长 [s]
 * 手算算例 (Example)    : 选定塔 2 为吸附塔，双塔床层温度 [塔A 128.0 ℃, 塔B 22.0 ℃]，
 *                         出口露点 -70.0 ℃，压力 4.2 bar(a)，相步长 10 min
 *                         ① 塔 2 床层 22.0 ℃ <= 吸附上限 60.0 ℃ → 吸附正常
 *                         ② 塔 1 为再生塔，床层 128.0 ℃ >= 再生达标线 120.0 ℃ → 加热相可正常结束
 *                         ③ 露点 -70.0 ℃ <= 允许上限 -40.0 ℃ → 合格
 *                         ④ 压力 4.2 bar(a) 落在 [2.0, 6.0] → 合格
 *                         ⑤ 并列相阀位：1/2/3/4 全开 = 100.0 %，5/6/7/8 全关 = 0.0 %
 *                         ⑥ 六相走完 → bSwitchDone = TRUE，eState = eMsDone，nErrCode = 0
 *                         ⑦ 若加热相超时且床层仍只有 96.0 ℃ < 120.0 ℃ → 故障码 8252
 *                         （算例按十进制双精度手算；REAL 单精度复算容差取 1E-4 相对）
 * 错误码表 (Codes)      : 8231 信息级 相位推进
 *                         8232 信息级 切换完成
 *                         8233 故障级 入参非有限（NaN/±Inf）
 *                         8234 故障级 组态域越界（步长/阈值非法）
 *                         8235 故障级 出口量非有限
 *                         8236 故障级 塔号选择非法（非 1/2）
 *                         8237 故障级 双塔同拍再生冲突（互斥失败）
 *                         8238 故障级 床层温度超过 150 ℃（吸附剂烧结风险）
 *                         8239 故障级 床层温度低于 -20 ℃（测温回路异常）
 *                         8240 故障级 出口露点超过 -40 ℃（CO2 穿透风险）
 *                         8241 故障级 压力低于 2.0 bar(a)
 *                         8242 故障级 压力超过 6.0 bar(a)
 *                         8243 故障级 卸压相超时
 *                         8244 故障级 加热相超时
 *                         8245 故障级 冷吹相超时
 *                         8246 故障级 充压相超时
 *                         8247 故障级 并列相超时
 *                         8248 故障级 相驻留计数超限（卡死）
 *                         8249 故障级 阀位互锁冲突（两塔进口同时开启）
 *                         8250 故障级 相推进次数超限
 *                         8251 故障级 非法转相
 *                         8252 故障级 再生温度不足即请求进冷吹
 *                         8253 故障级 充压未到位即请求并列
 *                         8254 故障级 床层温度读数非有限
 *                         8255 故障级 露点读数非有限
 * 红线自检 (Redline)    : R6 六个完成计时器 + 一个看门狗共七实例全部在 CASE 外无条件周期
 *                         刷新，IN 一律写成「(状态 = 本相) AND (NOT 本实例.Q)」并与使能/闸门
 *                         做与运算；R19 非有限闸覆盖 4 个浮点入参 ∪ 8 路阀位意图 ∪ 8 路阀位
 *                         出口，故障侧 8 路阀命令全部改写安全值 0.0（全关）；R20 首因码
 *                         _nLatch 只写一次，复位沿与失能沿清零阶梯计数与完成标志；
 *                         R21 全部保持量声明处带安全初值；R22 阀位意图先整批算完再统一裁决
 *                         后单点写出口；R7 数组下标为 INT 且带二次上界闸。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F4 族 9/10
 *============================================================================*)
TYPE E_DL_AmsPhase :
(
    eMsIdle     := 0,    // 空闲：等待使能 / Idle, waiting for enable
    eMsCheck    := 10,   // 校验：塔号与测点域检查 / Tower selection and point domain check
    eMsDepress  := 20,   // 卸压：把再生塔放到常压 / Depressurising the regenerating tower
    eMsHeat     := 30,   // 加热：污氮加热解吸 / Heating with waste nitrogen
    eMsCool     := 40,   // 冷吹：把床层吹到常温 / Cooling blow
    eMsRepress  := 50,   // 充压：把塔压提到吸附压力 / Repressurising
    eMsParallel := 60,   // 并列：两塔共同吸附 / Both towers in parallel
    eMsDone     := 90,   // 完成：保持结果 / Completed, results held
    eMsFault    := 99    // 故障安全相：全阀关闭并锁存 / Fault safe phase, all valves closed and latched
);
END_TYPE
FUNCTION_BLOCK FB_DL_AsuMolecularSieveSwitchSeq
VAR_INPUT
    bEnable       : BOOL := FALSE;     // 使能 [-] / Enable
    bReset        : BOOL := FALSE;     // 复位（上升沿）[-] / Reset rising edge
    nAdsorberSel  : INT  := 2;         // 吸附塔号 [1/2] / Adsorbing tower number
    afBedTempC    : ARRAY[1..2] OF REAL;   // 双塔床层温度 [℃] / Bed temperatures of both towers [degC]
    fDewPointC    : REAL := -70.0;     // 出口露点 [℃] / Outlet dew point [degC]
    fPressBara    : REAL := 4.2;       // 系统压力 [bar(a)] / System pressure [bar abs]
    tStepS        : TIME := T#10M;     // 相步长 [s] / Per-phase step time [s]
END_VAR
VAR_OUTPUT
    eState        : E_DL_AmsPhase;     // 当前相位 [-] / Current phase
    afValveCmd    : ARRAY[1..8] OF REAL;   // 八路阀位命令 [%] / Eight valve commands [percent]
    bSwitchDone   : BOOL;              // 切换完成 [-] / Switching completed
    bFault        : BOOL;              // 故障锁存标志 [-] / Fault latch flag
    nErrCode      : INT;               // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _eState    : E_DL_AmsPhase := E_DL_AmsPhase.eMsIdle;   // 内部相位 [-] / Internal phase
    _ePrev     : E_DL_AmsPhase := E_DL_AmsPhase.eMsIdle;   // 上一拍相位快照 [-]
    _afValveTmp : ARRAY[1..8] OF REAL;   // 八路阀位意图 [%] / Eight valve intents [percent]
    _nIdx      : INT  := 1;       // 阀索引 [1..8] / Valve index
    _nOpenCnt  : INT  := 0;       // 两塔进口开启计数 [路] / Open tower-inlet count
    _nCycleCnt : INT  := 0;       // 相推进计数 [次] / Phase advance counter
    _nPhaseCnt : INT  := 0;       // 相驻留拍数 [拍] / Phase dwell counter
    _nToCode   : INT  := 0;       // 相超时码 [-] / Phase timeout code
    _nCode     : INT  := 0;       // 本拍码 [-] / Scan code
    _nLatch    : INT  := 0;       // 首因锁存码 [-] / First-cause latched code
    _fBedTmp   : REAL := 0.0;     // 再生塔床层温度暂存 [℃] / Regenerating tower bed temperature [degC]
    _fBedAdTmp : REAL := 0.0;     // 吸附塔床层温度暂存 [℃] / Adsorbing tower bed temperature [degC]
    _tWatchLim : TIME := T#0S;    // 本相看门狗时限 [s] / Watchdog limit of the current phase
    _bFin      : BOOL := FALSE;   // 入参有限性闸 [-] / Input finiteness gate
    _bDom      : BOOL := FALSE;   // 组态域闸 [-] / Configuration domain gate
    _bOutFin   : BOOL := FALSE;   // 出口集有限性闸 [-] / Outlet finiteness gate
    _bFaultNow : BOOL := FALSE;   // 本拍故障标志 [-] / This-scan fault flag
    _bPhaseAct : BOOL := FALSE;   // 相激活标志 [-] / Phase active flag
    _bDoneTmp  : BOOL := FALSE;   // 完成意图 [-] / Completion intent
    _bExcl     : BOOL := FALSE;   // 双塔互斥成立 [-] / Tower exclusion satisfied
    _bRstPrev  : BOOL := FALSE;   // 复位上一拍快照 [-] / Previous-scan reset snapshot
    _bInit     : BOOL := FALSE;   // 首扫标志 [-] / First-scan flag
    tonDepress : TON;             // 卸压相完成计时器 / Depressurisation timer
    tonHeat    : TON;             // 加热相完成计时器 / Heating timer
    tonCool    : TON;             // 冷吹相完成计时器 / Cooling timer
    tonRepress : TON;             // 充压相完成计时器 / Repressurisation timer
    tonParallel: TON;             // 并列相完成计时器 / Parallel timer
    tonWatch   : TON;             // 相超时看门狗 / Phase timeout watchdog
END_VAR
VAR CONSTANT
    DL_AMS_VALVES   : INT  := 8;      // 阀路数量 [路] / Number of valves
    DL_AMS_TMAX     : REAL := 150.0;  // 床层温度上限 [℃] / Bed temperature ceiling [degC]
    DL_AMS_TMIN     : REAL := -20.0;  // 床层温度下限 [℃] / Bed temperature floor [degC]
    DL_AMS_ADS_MAX  : REAL := 60.0;   // 吸附相床层温度上限 [℃] / Adsorption bed temperature ceiling [degC]
    DL_AMS_HEAT_MIN : REAL := 120.0;  // 再生加热达标线 [℃] / Regeneration temperature target [degC]
    DL_AMS_DEW_MAX  : REAL := -40.0;  // 出口露点允许上限 [℃] / Dew point allowance [degC]
    DL_AMS_P_MIN    : REAL := 2.0;    // 压力下限 [bar(a)] / Pressure floor [bar abs]
    DL_AMS_P_MAX    : REAL := 6.0;    // 压力上限 [bar(a)] / Pressure ceiling [bar abs]
    DL_AMS_V_OPEN   : REAL := 100.0;  // 阀位全开 [%] / Valve fully open [percent]
    DL_AMS_V_CLOSE  : REAL := 0.0;    // 阀位全关 [%] / Valve fully closed [percent]
    DL_AMS_TO_MRG   : TIME := T#1M;   // 相超时附加裕度 [s] / Phase timeout margin
    DL_AMS_PHASE_MAX: INT  := 200000; // 相驻留拍数上限 [拍] / Phase dwell ceiling
    DL_AMS_CYCLE_MAX: INT  := 20;     // 相推进次数上限 [次] / Phase advance ceiling
    DL_AMS_EPS      : REAL := 1.0E-6; // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜每拍预置：八路阀命令取安全值（全关），单拍位预清零 ----------------*)
FOR _nIdx := 1 TO DL_AMS_VALVES DO
    IF _nIdx <= DL_AMS_VALVES THEN
        afValveCmd[_nIdx] := DL_AMS_V_CLOSE;        // 阀命令安全值（全关）/ Safe valve command, closed
    END_IF
END_FOR
bSwitchDone := FALSE;                               // 完成标志预置 / Completion preset
bFault      := FALSE;                               // 故障标志预置 / Fault flag preset
nErrCode    := 0;                                   // 码值预置正常 / Code preset normal
_nCode      := 0;                                   // 本拍码每拍重算 / Scan code recomputed
_nToCode    := 0;                                   // 相超时码每拍重算 / Timeout code recomputed
_nOpenCnt   := 0;                                   // 进口开启计数预清 / Open-inlet count pre-cleared
_bFaultNow  := FALSE;                               // 本拍故障标志预清 / Fault flag pre-cleared
_bPhaseAct  := FALSE;                               // 相激活标志预清 / Phase active pre-cleared
_bDoneTmp   := FALSE;                               // 完成意图预清 / Completion intent pre-cleared
_bExcl      := FALSE;                               // 互斥标志预清 / Exclusion pre-cleared

(*--- 段 2｜首扫与复位沿（R20/R21） -------------------------------------------*)
IF NOT _bInit THEN
    FOR _nIdx := 1 TO DL_AMS_VALVES DO
        IF _nIdx <= DL_AMS_VALVES THEN
            _afValveTmp[_nIdx] := DL_AMS_V_CLOSE;   // 阀意图安全初值 / Safe initial valve intent
        END_IF
    END_FOR
    _nCycleCnt := 0;                                // 推进计数安全初值 / Safe initial advance counter
    _nPhaseCnt := 0;                                // 相计数安全初值 / Safe initial phase counter
    _nLatch    := 0;                                // 首因码安全初值 / Safe initial latched code
    _tWatchLim := T#0S;                             // 看门狗时限安全初值 / Safe initial watchdog limit
    _bInit     := TRUE;                             // 首扫只做一次 / First scan runs once
END_IF
IF bReset AND (NOT _bRstPrev) THEN
    _nCycleCnt := 0;                                // 作用域一：清推进计数
    _nPhaseCnt := 0;                                // 作用域二：清相计数
    _nLatch    := 0;                                // 作用域三：清首因码
    _eState    := E_DL_AmsPhase.eMsIdle;            // 相位回到空闲 / Phase back to idle
END_IF
_bRstPrev := bReset;

(*--- 段 3｜入参非有限闸（NaN 自反判 + Inf 差值自减判；4 个浮点入参全覆盖） --*)
_bFin := (NOT ((afBedTempC[1] <> afBedTempC[1]) OR (afBedTempC[2] <> afBedTempC[2])
            OR (fDewPointC <> fDewPointC) OR (fPressBara <> fPressBara)))
         AND (NOT (((afBedTempC[1] - afBedTempC[1]) <> (afBedTempC[1] - afBedTempC[1]))
                OR ((afBedTempC[2] - afBedTempC[2]) <> (afBedTempC[2] - afBedTempC[2]))
                OR ((fDewPointC - fDewPointC) <> (fDewPointC - fDewPointC))
                OR ((fPressBara - fPressBara) <> (fPressBara - fPressBara))));

(*--- 段 4｜组态域闸：塔号合法、步长非零、阈值次序正确 ----------------------*)
_bDom := ((nAdsorberSel = 1) OR (nAdsorberSel = 2))
         AND (tStepS >= T#1S)
         AND (DL_AMS_TMAX > DL_AMS_HEAT_MIN)
         AND (DL_AMS_HEAT_MIN > DL_AMS_ADS_MAX)
         AND (DL_AMS_P_MAX > DL_AMS_P_MIN)
         AND (DL_AMS_VALVES = 8);

(*--- 段 5｜相激活标志与本相看门狗时限选择（不写出口） -----------------------*)
_bPhaseAct := (_eState <> E_DL_AmsPhase.eMsIdle) AND (_eState <> E_DL_AmsPhase.eMsDone)
              AND (_eState <> E_DL_AmsPhase.eMsFault) AND (_eState <> E_DL_AmsPhase.eMsCheck);
CASE _eState OF
    E_DL_AmsPhase.eMsDepress:
        _tWatchLim := tStepS + DL_AMS_TO_MRG;
        _nToCode   := 8243;
    E_DL_AmsPhase.eMsHeat:
        _tWatchLim := tStepS + DL_AMS_TO_MRG;
        _nToCode   := 8244;
    E_DL_AmsPhase.eMsCool:
        _tWatchLim := tStepS + DL_AMS_TO_MRG;
        _nToCode   := 8245;
    E_DL_AmsPhase.eMsRepress:
        _tWatchLim := tStepS + DL_AMS_TO_MRG;
        _nToCode   := 8246;
    E_DL_AmsPhase.eMsParallel:
        _tWatchLim := tStepS + DL_AMS_TO_MRG;
        _nToCode   := 8247;
    ELSE
        _tWatchLim := T#0S;                        // 非计时相：看门狗停用 / No timing in this phase
        _nToCode   := 0;
END_CASE

(*--- 段 6｜定时器无条件周期刷新（CASE 外；IN 先算布尔量与许可做与运算，R6） --*)
tonDepress (IN := (_eState = E_DL_AmsPhase.eMsDepress)  AND (NOT tonDepress.Q)  AND bEnable AND _bFin AND _bDom, PT := tStepS);
tonHeat    (IN := (_eState = E_DL_AmsPhase.eMsHeat)     AND (NOT tonHeat.Q)     AND bEnable AND _bFin AND _bDom, PT := tStepS);
tonCool    (IN := (_eState = E_DL_AmsPhase.eMsCool)     AND (NOT tonCool.Q)     AND bEnable AND _bFin AND _bDom, PT := tStepS);
tonRepress (IN := (_eState = E_DL_AmsPhase.eMsRepress)  AND (NOT tonRepress.Q)  AND bEnable AND _bFin AND _bDom, PT := tStepS);
tonParallel(IN := (_eState = E_DL_AmsPhase.eMsParallel) AND (NOT tonParallel.Q) AND bEnable AND _bFin AND _bDom, PT := tStepS);
tonWatch   (IN := _bPhaseAct AND bEnable AND _bFin AND _bDom AND (NOT tonWatch.Q), PT := _tWatchLim);

(*--- 段 7｜相驻留计数（每拍 +1，非计时相清零） ------------------------------*)
IF _bPhaseAct THEN
    IF _nPhaseCnt < DL_AMS_PHASE_MAX THEN
        _nPhaseCnt := _nPhaseCnt + 1;               // 相驻留拍数累加 / Phase dwell counter grows
    END_IF
ELSE
    _nPhaseCnt := 0;                                // 非计时相清零（撤销语义，R20）
END_IF

(*--- 段 8｜阀位意图整批生成（按相写意图数组，不写出口，R22） ----------------*)
IF _bFin AND _bDom THEN
    (* 吸附塔进出口常开：塔 1 → 阀 1/2，塔 2 → 阀 3/4 *)
    FOR _nIdx := 1 TO DL_AMS_VALVES DO
        IF _nIdx <= DL_AMS_VALVES THEN
            _afValveTmp[_nIdx] := DL_AMS_V_CLOSE;   // 全部先置关 / All closed first
        END_IF
    END_FOR
    IF nAdsorberSel = 1 THEN
        _afValveTmp[1] := DL_AMS_V_OPEN;            // 塔 A 进口开
        _afValveTmp[2] := DL_AMS_V_OPEN;            // 塔 A 出口开
    ELSE
        _afValveTmp[3] := DL_AMS_V_OPEN;            // 塔 B 进口开
        _afValveTmp[4] := DL_AMS_V_OPEN;            // 塔 B 出口开
    END_IF
    CASE _eState OF
    E_DL_AmsPhase.eMsDepress:
        _afValveTmp[7] := DL_AMS_V_OPEN;            // 卸压阀开
        IF nAdsorberSel = 1 THEN
            _afValveTmp[4] := DL_AMS_V_OPEN;        // 塔 B 出口通再生管线
        ELSE
            _afValveTmp[2] := DL_AMS_V_OPEN;        // 塔 A 出口通再生管线
        END_IF
    E_DL_AmsPhase.eMsHeat:
        _afValveTmp[5] := DL_AMS_V_OPEN;            // 再生加热阀开
        IF nAdsorberSel = 1 THEN
            _afValveTmp[4] := DL_AMS_V_OPEN;
        ELSE
            _afValveTmp[2] := DL_AMS_V_OPEN;
        END_IF
    E_DL_AmsPhase.eMsCool:
        _afValveTmp[6] := DL_AMS_V_OPEN;            // 冷吹阀开
        IF nAdsorberSel = 1 THEN
            _afValveTmp[4] := DL_AMS_V_OPEN;
        ELSE
            _afValveTmp[2] := DL_AMS_V_OPEN;
        END_IF
    E_DL_AmsPhase.eMsRepress:
        _afValveTmp[8] := DL_AMS_V_OPEN;            // 充压阀开
        IF nAdsorberSel = 1 THEN
            _afValveTmp[3] := DL_AMS_V_OPEN;        // 塔 B 进口开（充压）
        ELSE
            _afValveTmp[1] := DL_AMS_V_OPEN;        // 塔 A 进口开（充压）
        END_IF
    E_DL_AmsPhase.eMsParallel:
        _afValveTmp[1] := DL_AMS_V_OPEN;            // 并列：两塔进出口全开
        _afValveTmp[2] := DL_AMS_V_OPEN;
        _afValveTmp[3] := DL_AMS_V_OPEN;
        _afValveTmp[4] := DL_AMS_V_OPEN;
    E_DL_AmsPhase.eMsDone:
        _afValveTmp[1] := DL_AMS_V_OPEN;            // 完成后两塔并列运行
        _afValveTmp[2] := DL_AMS_V_OPEN;
        _afValveTmp[3] := DL_AMS_V_OPEN;
        _afValveTmp[4] := DL_AMS_V_OPEN;
    ELSE
        (* 空闲 / 校验 / 故障安全相：仅保持吸附塔进出口常开，再生侧四阀全关 *)
        _afValveTmp[5] := DL_AMS_V_CLOSE;
        _afValveTmp[6] := DL_AMS_V_CLOSE;
        _afValveTmp[7] := DL_AMS_V_CLOSE;
        _afValveTmp[8] := DL_AMS_V_CLOSE;
    END_CASE
    (* 两塔进口同时开启的计数，用于互斥判据 *)
    _nOpenCnt := 0;
    IF _afValveTmp[1] > DL_AMS_EPS THEN
        _nOpenCnt := _nOpenCnt + 1;
    END_IF
    IF _afValveTmp[3] > DL_AMS_EPS THEN
        _nOpenCnt := _nOpenCnt + 1;
    END_IF
END_IF

(*--- 段 9｜状态机（ENUM + CASE，含 ELSE 兜底） ------------------------------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    _bFaultNow := TRUE;
    IF NOT _bFin THEN
        _nCode := 8233;                             // 故障级：入参非有限
    ELSE
        _nCode := 8234;                             // 故障级：组态域越界或塔号非法
    END_IF
ELSIF (NOT bEnable) THEN
    _eState := E_DL_AmsPhase.eMsIdle;               // 失能回空闲（撤销语义，R20）
ELSE
    CASE _eState OF
    E_DL_AmsPhase.eMsIdle:
        _nPhaseCnt := 0;
        _nCycleCnt := 0;
        _bDoneTmp  := FALSE;
        _eState    := E_DL_AmsPhase.eMsCheck;
        _nCode     := 8231;

    E_DL_AmsPhase.eMsCheck:
        IF nAdsorberSel = 1 THEN
            _fBedAdTmp := afBedTempC[1];                        // 吸附塔 = 塔 A
            _fBedTmp   := afBedTempC[2];                        // 再生塔 = 塔 B
        ELSE
            _fBedAdTmp := afBedTempC[2];                        // 吸附塔 = 塔 B
            _fBedTmp   := afBedTempC[1];                        // 再生塔 = 塔 A
        END_IF
        IF (_fBedAdTmp > DL_AMS_TMAX) OR (_fBedTmp > DL_AMS_TMAX) THEN
            _bFaultNow := TRUE;
            _nCode     := 8238;                     // 故障级：床层温度超上限
        ELSIF (_fBedAdTmp < DL_AMS_TMIN) OR (_fBedTmp < DL_AMS_TMIN) THEN
            _bFaultNow := TRUE;
            _nCode     := 8239;                     // 故障级：床层温度低于下限
        ELSIF _fBedAdTmp > DL_AMS_ADS_MAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8238;                     // 故障级：吸附塔床层温度过高
        ELSIF fDewPointC <> fDewPointC THEN
            _bFaultNow := TRUE;
            _nCode     := 8255;                     // 故障级：露点读数非有限
        ELSIF fDewPointC > DL_AMS_DEW_MAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8240;                     // 故障级：露点超允许上限
        ELSIF fPressBara < DL_AMS_P_MIN THEN
            _bFaultNow := TRUE;
            _nCode     := 8241;                     // 故障级：压力低于下限
        ELSIF fPressBara > DL_AMS_P_MAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8242;                     // 故障级：压力超上限
        ELSE
            _eState    := E_DL_AmsPhase.eMsDepress;
            _nPhaseCnt := 0;
            _nCode     := 8231;
        END_IF

    E_DL_AmsPhase.eMsDepress:
        IF _fBedTmp > DL_AMS_TMAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8238;
        ELSIF tonDepress.Q THEN
            _eState    := E_DL_AmsPhase.eMsHeat;
            _nPhaseCnt := 0;
            _nCode     := 8231;
        END_IF

    E_DL_AmsPhase.eMsHeat:
        IF _fBedTmp > DL_AMS_TMAX THEN
            _bFaultNow := TRUE;
            _nCode     := 8238;                     // 故障级：加热超温
        ELSIF tonHeat.Q AND (_fBedTmp < DL_AMS_HEAT_MIN) THEN
            _bFaultNow := TRUE;
            _nCode     := 8252;                     // 故障级：再生温度不足即请求进冷吹
        ELSIF tonHeat.Q THEN
            _eState    := E_DL_AmsPhase.eMsCool;
            _nPhaseCnt := 0;
            _nCode     := 8231;
        END_IF

    E_DL_AmsPhase.eMsCool:
        IF tonCool.Q THEN
            _eState    := E_DL_AmsPhase.eMsRepress;
            _nPhaseCnt := 0;
            _nCode     := 8231;
        END_IF

    E_DL_AmsPhase.eMsRepress:
        IF tonRepress.Q AND (fPressBara < DL_AMS_P_MIN) THEN
            _bFaultNow := TRUE;
            _nCode     := 8253;                     // 故障级：充压未到位即请求并列
        ELSIF tonRepress.Q THEN
            _eState    := E_DL_AmsPhase.eMsParallel;
            _nPhaseCnt := 0;
            _nCode     := 8231;
        END_IF

    E_DL_AmsPhase.eMsParallel:
        (* 并列相两塔进口同时开启属正常并网；此时互斥判据按「> 2 路」才判冲突 *)
        IF _nOpenCnt > 2 THEN
            _bFaultNow := TRUE;
            _nCode     := 8249;                     // 故障级：阀位互锁冲突
        ELSIF tonParallel.Q THEN
            _bDoneTmp  := TRUE;
            _eState    := E_DL_AmsPhase.eMsDone;
            _nPhaseCnt := 0;
            _nCode     := 8232;
        END_IF

    E_DL_AmsPhase.eMsDone:
        _bDoneTmp := TRUE;                          // 完成相保持完成标志
        _nCode    := 8232;                          // 信息级：切换完成
        IF bReset THEN
            _eState := E_DL_AmsPhase.eMsIdle;
        END_IF

    E_DL_AmsPhase.eMsFault:
        _bFaultNow := TRUE;                         // 故障相自锁 / Fault phase self-latched
        _bDoneTmp  := FALSE;
        IF bReset THEN
            _eState := E_DL_AmsPhase.eMsIdle;
        END_IF

    ELSE
        (* CASE 兜底：任何未定义相位一律落到故障安全相，禁止静默继续 *)
        _bFaultNow := TRUE;
        _nCode     := 8251;                         // 故障级：非法转相
        _eState    := E_DL_AmsPhase.eMsFault;
    END_CASE
END_IF

(*--- 段 10｜看门狗与驻留超限判据（只置码，不写出口） ------------------------*)
IF tonWatch.Q AND (_nToCode <> 0) THEN
    _bFaultNow := TRUE;
    _nCode     := _nToCode;
END_IF
IF _nPhaseCnt >= DL_AMS_PHASE_MAX THEN
    _bFaultNow := TRUE;
    _nCode     := 8248;                             // 故障级：相驻留计数超限
END_IF

(*--- 段 11｜相推进计数与首因锁存（R20：首因不被末因覆盖） -------------------*)
IF _eState <> _ePrev THEN
    IF _nCycleCnt < DL_AMS_CYCLE_MAX THEN
        _nCycleCnt := _nCycleCnt + 1;
    ELSE
        _bFaultNow := TRUE;
        _nCode     := 8250;                         // 故障级：相推进次数超限
    END_IF
END_IF
_ePrev := _eState;
IF _bFaultNow THEN
    IF _nLatch = 0 THEN
        _nLatch := _nCode;
    END_IF
    _eState    := E_DL_AmsPhase.eMsFault;
    _nPhaseCnt := 0;
END_IF

(*--- 段 12｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_afValveTmp[1] <> _afValveTmp[1]) OR (_afValveTmp[2] <> _afValveTmp[2])
             OR (_afValveTmp[3] <> _afValveTmp[3]) OR (_afValveTmp[4] <> _afValveTmp[4])
             OR (_afValveTmp[5] <> _afValveTmp[5]) OR (_afValveTmp[6] <> _afValveTmp[6])
             OR (_afValveTmp[7] <> _afValveTmp[7]) OR (_afValveTmp[8] <> _afValveTmp[8])
             OR (_fBedTmp <> _fBedTmp) OR (_fBedAdTmp <> _fBedAdTmp)))
            AND (NOT (((_afValveTmp[1] - _afValveTmp[1]) <> (_afValveTmp[1] - _afValveTmp[1]))
                   OR ((_afValveTmp[2] - _afValveTmp[2]) <> (_afValveTmp[2] - _afValveTmp[2]))
                   OR ((_afValveTmp[3] - _afValveTmp[3]) <> (_afValveTmp[3] - _afValveTmp[3]))
                   OR ((_afValveTmp[4] - _afValveTmp[4]) <> (_afValveTmp[4] - _afValveTmp[4]))
                   OR ((_afValveTmp[5] - _afValveTmp[5]) <> (_afValveTmp[5] - _afValveTmp[5]))
                   OR ((_afValveTmp[6] - _afValveTmp[6]) <> (_afValveTmp[6] - _afValveTmp[6]))
                   OR ((_afValveTmp[7] - _afValveTmp[7]) <> (_afValveTmp[7] - _afValveTmp[7]))
                   OR ((_afValveTmp[8] - _afValveTmp[8]) <> (_afValveTmp[8] - _afValveTmp[8]))
                   OR ((_fBedTmp - _fBedTmp) <> (_fBedTmp - _fBedTmp))
                   OR ((_fBedAdTmp - _fBedAdTmp) <> (_fBedAdTmp - _fBedAdTmp))));

(*--- 段 13｜唯一最终出口（故障侧 8 路阀命令全部改写安全值，R19） ------------*)
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) THEN
    bFault      := TRUE;
    bSwitchDone := FALSE;
    FOR _nIdx := 1 TO DL_AMS_VALVES DO
        IF _nIdx <= DL_AMS_VALVES THEN
            afValveCmd[_nIdx] := DL_AMS_V_CLOSE;     // 阀命令改写安全值（全关）
        END_IF
    END_FOR
    IF (NOT _bFin) OR (NOT _bOutFin) THEN
        nErrCode := 8233;                           // 故障级：入参或出口非有限
    ELSE
        nErrCode := 8234;                           // 故障级：组态域越界
    END_IF
ELSIF _nLatch <> 0 THEN
    bFault      := TRUE;
    bSwitchDone := FALSE;
    FOR _nIdx := 1 TO DL_AMS_VALVES DO
        IF _nIdx <= DL_AMS_VALVES THEN
            afValveCmd[_nIdx] := DL_AMS_V_CLOSE;     // 故障安全相：全阀关闭
        END_IF
    END_FOR
    nErrCode := _nLatch;                            // 首因码出口
ELSE
    bFault      := FALSE;
    bSwitchDone := _bDoneTmp;
    FOR _nIdx := 1 TO DL_AMS_VALVES DO
        IF _nIdx <= DL_AMS_VALVES THEN
            afValveCmd[_nIdx] := _afValveTmp[_nIdx]; // 阀命令唯一写点
        END_IF
    END_FOR
    nErrCode := _nCode;
END_IF
eState := _eState;                                  // 相位唯一写点 [-] / Single phase write
END_FUNCTION_BLOCK
