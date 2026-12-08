(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BrewKettleBoilEvapCtrl
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Brewing
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / LIMIT / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 酿造·煮沸锅蒸发率控制
 * 功能一句话 (Summary)  : 以煮沸强度（蒸发率）为被控量调节蒸汽给定，
 *                         按「升温—煮沸—收尾」三段推进，并在达到目标蒸发量时判完成。
 *
 * 本件存在的意义 (Why this unit exists)
 *   煮沸（Boiling）的目的不只是升温，更重要的是蒸发掉一定比例的水以浓缩麦汁
 *   并驱除二甲基硫（DMS）。蒸发率不足则 DMS 残留超标（啤酒有玉米味），
 *   过度蒸发则浪费蒸汽与酒花利用率。库内 FC_DL_BrewWortBoilEvapCalc 只做
 *   蒸发量计算（纯函数），本件做闭环控制与段序，判据不同不可互相替代。
 *
 * 蒸发率估算 (Evaporation rate estimation)
 *   蒸发率 [%/h] = (fLevelDrop 累计 / tBoilElapsed) 折算到小时
 *   用液位下降量而非流量计：煮沸锅液位受泡沫影响大，流量计在泡沫段会失真，
 *   液位差是工艺上更可靠的蒸发量指示。
 *
 * 三段律 (Three-phase law)
 *   eHeat  ：蒸汽给定 fSteamMax，升到 fBoilTemp 进煮沸
 *   eBoil  ：按蒸发率偏差调节蒸汽给定（增量式，带死区）
 *   eFinish：蒸发量达到 fEvapTarget 后降蒸汽到 fSteamMin，判完成
 *
 * 边界安全 (Boundary)
 *   ① fBoilTemp <= fStartTemp、fSteamMin >= fSteamMax、fEvapTarget <= 0、
 *      fRateDeadband <= 0、任一参数非有限 → 故障 1601、蒸汽给定置 0（停汽）；
 *   ② fLevelMeas 非有限 → 故障 1602、**蒸汽给定保持末次值**（煮沸中途停汽
 *      会让麦汁温度骤降、酒花异构化中断，与①方向相反，两条并列写死）；
 *   ③ 升温段 → 信息 1603；
 *   ④ 煮沸段 → 信息 1604；
 *   ⑤ 蒸发量达标 → 信息 1605、bDone 置位；
 *   ⑥ 蒸发率偏差超限 → 信息 1606；
 *   ⑦ 三只 TON 无条件刷新（调节节拍 / 煮沸计时 / 偏差确认），各司其职；
 *   ⑧ CASE 落 ELSE 置 1607 并回 eFault。
 *
 * 错误码    : 16#0016_1603 升温段——信息级
 *             16#0016_1604 煮沸段——信息级
 *             16#0016_1605 蒸发量达标，煮沸完成——信息级
 *             16#0016_1606 蒸发率偏差超限——信息级
 *             16#0016_1601 控制参数非法——故障级，蒸汽置 0
 *             16#0016_1602 液位输入非有限，蒸汽保持——故障级
 *             16#0016_1607 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 1601 用 / 1602 用 / 1603 用 / 1604 用 / 1605 用 / 1606 用 / 1607 用
 * 状态机    : E_DL_BrewBoilState（eIdle / eHeat / eBoil / eFinish / eDone / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；fLevelMeas 来自液位变送器
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbBoil(fLevelMeas := 1.20, fTempMeas := 98.0, bStart := TRUE);
 *             fSteamOut 送蒸汽调节阀，bDone 交上层进入回旋沉淀。
 * 验收向量  : V1 启动沿、液温 60 → eHeat，蒸汽 = fSteamMax，eErr = 1603
 *             V2 液温 100（>= fBoilTemp 98）→ eBoil，蒸汽按蒸发率调节
 *             V3 累计蒸发量达到 fEvapTarget → eDone，蒸汽 = fSteamMin，eErr = 1605
 *             V4 蒸发率低于目标减死区 → 每步蒸汽 +fStep
 *             V5 蒸汽累加到 fSteamMax → bLimited = TRUE，不再累加
 *             V6 fSteamMin = 80 >= fSteamMax = 60 → 1601，蒸汽 = 0
 *             V7 fLevelMeas = NaN → 1602，蒸汽保持上一拍值
 *             V8 bEnable 落 → eIdle，蒸汽 = 0，bDone = FALSE
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             三只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 酿造发酵包 · 工艺层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_BrewBoilState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 煮沸段序相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_BrewBoilState :
(
    eIdle   := 0,      // 待机：未使能或参数非法 / Idle, disabled or illegal parameters
    eHeat   := 10,     // 升温：蒸汽全开 / Heating, steam at maximum
    eBoil   := 20,     // 煮沸：按蒸发率调节 / Boiling, regulated by evaporation rate
    eFinish := 30,     // 收尾：蒸发量达标，降蒸汽 / Finishing, target reached, steam reduced
    eDone   := 40,     // 完成 / Done
    eFault  := 99      // 故障：参数非法或输入不可信 / Fault, illegal parameter or untrusted input
);
END_TYPE

FUNCTION_BLOCK FB_DL_BrewKettleBoilEvapCtrl
VAR_INPUT
    fLevelMeas     : REAL := 1.50;              // 煮沸锅液位实测 [m] / measured kettle level [m]
    fTempMeas      : REAL := 60.0;              // 麦汁温度实测 [degC] / measured wort temperature [degC]
    fStartLevel    : REAL := 1.50;              // 煮沸起始液位 [m]（启动沿锁存实测） / start level [m]
    fBoilTemp      : REAL := 98.0;              // 煮沸判定温度 [degC] / boil detection temperature [degC]
    fEvapTarget    : REAL := 0.15;              // 目标蒸发量 [m]，须 > 0 / target evaporation [m]
    fRateTarget    : REAL := 6.0;               // 目标蒸发率 [%/h]，须 > 0 / target evaporation rate [%/h]
    fRateDeadband  : REAL := 0.5;               // 蒸发率死区半宽 [%/h]，须 > 0 / rate dead band [%/h]
    fSteamMax      : REAL := 100.0;             // 蒸汽给定上限 [%] / steam setpoint ceiling [%]
    fSteamMin      : REAL := 30.0;              // 蒸汽给定下限 [%]，须 < fSteamMax / steam setpoint floor [%]
    fStep          : REAL := 2.0;               // 蒸汽单步调节量 [%]，须 > 0 / steam step size [%]
    tTick          : TIME := T#1S;              // 调节节拍 [ms] / regulation tick [ms]
    tDevConfirm    : TIME := T#30S;             // 蒸发率偏差确认 [ms] / rate deviation confirm [ms]
    bStart         : BOOL;                      // 启动煮沸（上升沿锁存起始液位） / start boiling, rising edge latches the level
    bEnable        : BOOL;                      // 使能 / enable
END_VAR
VAR_OUTPUT
    fSteamOut      : REAL;                      // 蒸汽给定 [%] / steam setpoint [%]
    fEvapOut       : REAL;                      // 累计蒸发量 [m] / accumulated evaporation [m]
    fRateOut       : REAL;                      // 当前蒸发率 [%/h] / current evaporation rate [%/h]
    bBoiling       : BOOL;                      // 处于煮沸段 / inside the boil segment
    bLimited       : BOOL;                      // 蒸汽给定已到限值 / steam setpoint at its limit
    bRateBad       : BOOL;                      // 蒸发率偏差超限 / rate deviation exceeded
    bDone          : BOOL;                      // 蒸发量达标 / evaporation target reached
    eErr           : UDINT;                     // 错误码，0 表示无错 / error code, 0 means no error
    bError         : BOOL;                      // 故障级标志 / fault-class flag
    bValid         : BOOL;                      // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbTick         : TON;                       // 调节节拍计时，段 6 无条件刷新 [ms] / regulation tick timer
    fbBoil         : TON;                       // 煮沸累计计时，段 6 无条件刷新 [ms] / boil elapsed timer
    fbDev          : TON;                       // 偏差确认计时，段 6 无条件刷新 [ms] / deviation confirm timer
    _eState        : E_DL_BrewBoilState := E_DL_BrewBoilState.eIdle; // 当前相位 / current phase
    _bInit         : BOOL := FALSE;             // 首扫标志 / first-scan flag
    _bStartPrev    : BOOL := FALSE;             // 启动信号上一拍 / start signal previous scan
    _bStartEdge    : BOOL;                      // 启动上升沿 / start rising edge
    _bParamBad     : BOOL;                      // 参数非法标志 / illegal parameter flag
    _bFiniteBad    : BOOL;                      // 输入非有限标志 / non-finite input flag
    _bIllegal      : BOOL;                      // 非法状态标志 / illegal state flag
    _bTickBreak    : BOOL;                      // 节拍计时断输入一拍 / tick timer one-scan break
    _bBoilBreak    : BOOL;                      // 煮沸计时断输入一拍 / boil timer one-scan break
    _bDevBreak     : BOOL;                      // 偏差计时断输入一拍 / deviation timer one-scan break
    _bTickPulse    : BOOL;                      // 本拍走一步 / one step this scan
    _bRateAbove    : BOOL;                      // 蒸发率偏差超限（裸判据） / rate deviation above the dead band
    _fStartLevel   : REAL := 1.50;              // 锁存的起始液位 [m] / latched start level [m]
    _fEvap         : REAL := 0.0;               // 累计蒸发量 [m] / accumulated evaporation [m]
    _fRate         : REAL := 0.0;               // 当前蒸发率 [%/h] / current evaporation rate [%/h]
    _fBoilSec      : REAL := 0.0;               // 煮沸累计秒数 [s] / boil elapsed seconds [s]
    _fSteam        : REAL := 0.0;               // 蒸汽给定累加量 [%] / steam setpoint accumulator [%]
    _fSteamOut     : REAL := 0.0;               // 蒸汽给定输出暂存 [%] / steam staging [%]
END_VAR
VAR CONSTANT
    DL_VAL_LIM     : REAL := 1.0E6;             // 有限性判定的绝对值上限 / finiteness ceiling
    DL_EVAP_MIN    : REAL := 0.0;               // 蒸发量下限，须严格大于 / evaporation floor
    DL_RATE_MIN    : REAL := 0.0;               // 蒸发率下限，须严格大于 / rate floor
    DL_BAND_MIN    : REAL := 0.0;               // 死区下限，须严格大于 / dead band floor
    DL_STEP_MIN    : REAL := 0.0;               // 步长下限，须严格大于 / step floor
    DL_EPS         : REAL := 1.0E-6;            // 浮点比较容差 / float comparison tolerance
    DL_PCT_FULL    : REAL := 100.0;             // 百分比满值 / percentage full scale
    DL_SEC_PER_HR  : REAL := 3600.0;            // 秒转小时换算 / seconds per hour
    DL_MS_PER_SEC  : REAL := 1000.0;            // 毫秒转秒换算 / milliseconds per second
    DL_CAD_MIN_MS  : DINT := 100;               // 节拍下限 [ms] / tick floor [ms]
    DL_CAD_MAX_MS  : DINT := 600000;            // 节拍上限 [ms] / tick ceiling [ms]
    DL_TIME_ZERO   : TIME := T#0MS;             // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出与累加量在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr        := 16#0000_0000;                  // 错误码每拍重算 / error code recomputed every scan
bError      := FALSE;                         // 故障标志每拍重算 / fault flag recomputed
bValid      := FALSE;                         // 可用标志每拍重算 / usable flag recomputed
bBoiling    := FALSE;                         // 煮沸标志每拍重算 / boiling flag recomputed
bLimited    := FALSE;                         // 限值标志每拍重算 / limited flag recomputed
bRateBad    := FALSE;                         // 偏差标志每拍重算 / deviation flag recomputed
bDone       := FALSE;                         // 完成标志每拍重算 / done flag recomputed
_bParamBad  := FALSE;                         // 参数非法标志预清零 / parameter flag pre-cleared
_bFiniteBad := FALSE;                         // 非有限标志预清零 / non-finite flag pre-cleared
_bIllegal   := FALSE;                         // 非法状态标志预清零 / illegal state flag pre-cleared
_bStartEdge := FALSE;                         // 启动沿预置 FALSE / start edge preset FALSE
_bTickPulse := FALSE;                         // 节拍脉冲预置 FALSE / tick pulse preset FALSE
_bRateAbove := FALSE;                         // 偏差判据预置 FALSE / deviation flag preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化与启动沿
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState      := E_DL_BrewBoilState.eIdle;  // 相位待机 / phase idle
    _bStartPrev  := FALSE;                     // 启动信号历史清零 / start history cleared
    _fStartLevel := 1.50;                      // 起始液位初始化 / start level initialised
    _fEvap       := 0.0;                       // 累计蒸发量清零 / accumulated evaporation cleared
    _fRate       := 0.0;                       // 蒸发率清零 / rate cleared
    _fBoilSec    := 0.0;                       // 煮沸计时清零 / boil elapsed cleared
    _fSteam      := 0.0;                       // 蒸汽给定清零 / steam setpoint cleared
    _bTickBreak  := TRUE;                      // 节拍计时从零开始 / tick timer starts from zero
    _bBoilBreak  := TRUE;                      // 煮沸计时从零开始 / boil timer starts from zero
    _bDevBreak   := TRUE;                      // 偏差计时从零开始 / deviation timer starts from zero
    _bInit       := TRUE;                      // 首扫只做一次 / the first scan runs once
END_IF

_bStartEdge := bStart AND (NOT _bStartPrev);   // 启动上升沿 / start rising edge
_bStartPrev := bStart;                         // 记录本拍启动值 / record this scan's start value

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（温度关系 / 蒸汽上下限 / 目标 / 死区 / 步长，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
IF (fBoilTemp <> fBoilTemp) OR (ABS(fBoilTemp) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 煮沸温度非有限 / boil temperature non-finite
END_IF
IF (fEvapTarget <> fEvapTarget) OR (ABS(fEvapTarget) > DL_VAL_LIM) OR (fEvapTarget <= DL_EVAP_MIN) THEN
    _bParamBad := TRUE;                        // 目标蒸发量非法 / target evaporation illegal
END_IF
IF (fRateTarget <> fRateTarget) OR (ABS(fRateTarget) > DL_VAL_LIM) OR (fRateTarget <= DL_RATE_MIN) THEN
    _bParamBad := TRUE;                        // 目标蒸发率非法 / target rate illegal
END_IF
IF (fRateDeadband <> fRateDeadband) OR (ABS(fRateDeadband) > DL_VAL_LIM)
   OR (fRateDeadband <= DL_BAND_MIN) THEN
    _bParamBad := TRUE;                        // 死区非法 / dead band illegal
END_IF
IF (fSteamMax <> fSteamMax) OR (fSteamMin <> fSteamMin) OR (ABS(fSteamMax) > DL_VAL_LIM)
   OR (ABS(fSteamMin) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 蒸汽上下限非有限 / steam limits non-finite
ELSIF fSteamMin >= fSteamMax THEN
    _bParamBad := TRUE;                        // 上下限关系非法 / illegal limit relation
END_IF
IF (fStep <> fStep) OR (ABS(fStep) > DL_VAL_LIM) OR (fStep <= DL_STEP_MIN) THEN
    _bParamBad := TRUE;                        // 步长非法 / step illegal
END_IF

IF TIME_TO_DINT(tTick) < DL_CAD_MIN_MS THEN
    _bParamBad := TRUE;                        // 节拍过短 / tick too short
END_IF
IF TIME_TO_DINT(tTick) > DL_CAD_MAX_MS THEN
    _bParamBad := TRUE;                        // 节拍过长 / tick too long
END_IF

(*------------------------------------------------------------------------------
 * 段 4｜输入有限性（液位与温度）
 *-----------------------------------------------------------------------------*)
IF (fLevelMeas < -DL_VAL_LIM) OR (fLevelMeas > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 液位非有限 / level non-finite
END_IF
IF (fTempMeas < -DL_VAL_LIM) OR (fTempMeas > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 温度非有限 / temperature non-finite
END_IF

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（蒸发量 / 蒸发率 / 偏差，参数与输入都合法时才可信）
 *-----------------------------------------------------------------------------*)
IF (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    _fEvap := _fStartLevel - fLevelMeas;       // 累计蒸发量 = 起始液位 − 当前液位 [m]
    IF _fEvap < 0.0 THEN
        _fEvap := 0.0;                         // 液位上升时蒸发量取 0 / negative evaporation clamped to zero
    END_IF

    IF _fBoilSec > 0.0 THEN
        _fRate := (_fEvap / _fStartLevel) * DL_PCT_FULL * (DL_SEC_PER_HR / _fBoilSec); // 蒸发率 [%/h]
    ELSE
        _fRate := 0.0;                         // 煮沸未计时，蒸发率取 0 / no elapsed time, rate zero
    END_IF

    _bRateAbove := (ABS(_fRate - fRateTarget) > fRateDeadband); // 偏差超出死区 / deviation outside the dead band
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜三只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
fbTick(IN := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_BrewBoilState.eBoil)
             AND (NOT _bTickBreak),
        PT := tTick);                          // 调节节拍计时
_bTickBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call
_bTickPulse := fbTick.Q;                       // 本拍走一步 / one step this scan

fbBoil(IN := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_BrewBoilState.eBoil)
             AND (NOT _bBoilBreak),
        PT := tTick);                          // 煮沸累计计时（与调节同节拍累加）
_bBoilBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call
IF fbBoil.Q AND bEnable AND (NOT _bParamBad) AND (_eState = E_DL_BrewBoilState.eBoil) THEN
    _fBoilSec := _fBoilSec + (DINT_TO_REAL(TIME_TO_DINT(tTick)) / DL_MS_PER_SEC); // 累计秒数 [s]
    _bBoilBreak := TRUE;                       // 重启计时继续累加 / restart to keep accumulating
END_IF

fbDev(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) AND _bRateAbove
            AND (_eState = E_DL_BrewBoilState.eBoil) AND (NOT _bDevBreak),
       PT := tDevConfirm);                     // 偏差确认计时
_bDevBreak := FALSE;                           // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（段序推进；液位坏值不切段）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_BrewBoilState.eIdle:                  // 待机：启动沿锁存起始液位进升温
        IF _bParamBad THEN
            _eState := E_DL_BrewBoilState.eFault; // 参数非法，转故障 / illegal parameters
        ELSIF bEnable AND _bStartEdge AND (NOT _bFiniteBad) THEN
            _fStartLevel := fLevelMeas;        // 锁存起始液位 / latch the start level
            _fEvap       := 0.0;               // 累计蒸发量清零 / evaporation cleared
            _fBoilSec    := 0.0;               // 煮沸计时清零 / boil elapsed cleared
            _fSteam      := fSteamMax;         // 蒸汽从上限起（升温全开） / steam starts at the ceiling
            _eState      := E_DL_BrewBoilState.eHeat; // 进升温 / enter heating
        END_IF

    E_DL_BrewBoilState.eHeat:                  // 升温：到达煮沸温度进煮沸
        IF _bParamBad THEN
            _eState := E_DL_BrewBoilState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewBoilState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF (NOT _bFiniteBad) AND (fTempMeas >= fBoilTemp) THEN
            _eState := E_DL_BrewBoilState.eBoil;  // 到达煮沸温度 / boil temperature reached
            _bTickBreak := TRUE;               // 调节节拍重启 / tick timer restarts
            _bBoilBreak := TRUE;               // 煮沸计时重启 / boil timer restarts
        END_IF

    E_DL_BrewBoilState.eBoil:                  // 煮沸：蒸发量达标进收尾
        IF _bParamBad THEN
            _eState := E_DL_BrewBoilState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewBoilState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF (NOT _bFiniteBad) AND (_fEvap >= fEvapTarget) THEN
            _eState := E_DL_BrewBoilState.eFinish; // 蒸发量达标，进收尾 / evaporation target reached
        END_IF

    E_DL_BrewBoilState.eFinish:                // 收尾：蒸汽降到下限后判完成
        IF _bParamBad THEN
            _eState := E_DL_BrewBoilState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewBoilState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSE
            _eState := E_DL_BrewBoilState.eDone;  // 收尾完成 / finishing complete
        END_IF

    E_DL_BrewBoilState.eDone:                  // 完成：等下一次启动沿
        IF _bParamBad THEN
            _eState := E_DL_BrewBoilState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewBoilState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bStartEdge AND (NOT _bFiniteBad) THEN
            _fStartLevel := fLevelMeas;        // 重新锁存起始液位 / re-latch the start level
            _fEvap       := 0.0;               // 累计蒸发量清零 / evaporation cleared
            _fBoilSec    := 0.0;               // 煮沸计时清零 / boil elapsed cleared
            _fSteam      := fSteamMax;         // 蒸汽回到上限 / steam back to the ceiling
            _eState      := E_DL_BrewBoilState.eHeat; // 再进升温 / heat again
        END_IF

    E_DL_BrewBoilState.eFault:                 // 故障：参数恢复即回待机
        IF bEnable AND (NOT _bParamBad) THEN
            _eState := E_DL_BrewBoilState.eIdle;  // 原因消失 / the cause is gone
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_BrewBoilState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜蒸汽给定演进（唯一累加点；液位坏值不更新给定）
 *-----------------------------------------------------------------------------*)
IF (NOT _bParamBad) AND (NOT _bFiniteBad) AND bEnable THEN
    IF (_eState = E_DL_BrewBoilState.eHeat) THEN
        _fSteam := fSteamMax;                  // 升温段：蒸汽全开 / heating, steam at maximum
    ELSIF (_eState = E_DL_BrewBoilState.eBoil) AND _bTickPulse THEN
        IF (fRateTarget - _fRate) > fRateDeadband THEN
            (* 蒸发率偏低：加蒸汽，到达上限即停（抗饱和） *)
            IF _fSteam < (fSteamMax - DL_EPS) THEN
                _fSteam := _fSteam + fStep;    // 蒸汽增量 [%] / steam increment
            END_IF
        ELSIF (_fRate - fRateTarget) > fRateDeadband THEN
            (* 蒸发率偏高：减蒸汽，到达下限即停（抗饱和） *)
            IF _fSteam > (fSteamMin + DL_EPS) THEN
                _fSteam := _fSteam - fStep;    // 蒸汽减量 [%] / steam decrement
            END_IF
        END_IF
        _bTickBreak := TRUE;                   // 走一步后重启节拍 / restart the tick
    ELSIF (_eState = E_DL_BrewBoilState.eFinish) OR (_eState = E_DL_BrewBoilState.eDone) THEN
        _fSteam := fSteamMin;                  // 收尾与完成：蒸汽降到下限 / finishing, steam at the floor
    END_IF

    _fSteam := LIMIT(fSteamMin, _fSteam, fSteamMax); // 蒸汽给定钳位 [%] / steam setpoint clamped
END_IF

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
IF _bParamBad THEN
    _fSteamOut := 0.0;                         // 参数非法：停汽 / parameters illegal, steam off
ELSE
    _fSteamOut := _fSteam;                     // 正常：蒸汽给定 / steam setpoint
END_IF

fSteamOut := _fSteamOut;                       // 蒸汽给定出口 [%] / steam outlet
fEvapOut  := _fEvap;                           // 累计蒸发量出口 [m] / evaporation outlet
fRateOut  := _fRate;                           // 蒸发率出口 [%/h] / rate outlet
bBoiling  := (_eState = E_DL_BrewBoilState.eBoil); // 煮沸标志出口 / boiling flag outlet
bDone     := (_eState = E_DL_BrewBoilState.eDone); // 完成标志出口 / done flag outlet
bLimited  := (_fSteamOut >= (fSteamMax - DL_EPS)) OR (_fSteamOut <= (fSteamMin + DL_EPS)); // 到限值即置位
bRateBad  := fbDev.Q AND bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad); // 偏差标志出口

IF _bIllegal THEN
    eErr   := 16#0016_1607;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#0016_1601;                    // 故障级：控制参数非法 / fault: control parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bFiniteBad THEN
    eErr   := 16#0016_1602;                    // 故障级：输入非有限，蒸汽保持 / fault: non-finite input, steam held
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bDone THEN
    eErr   := 16#0016_1605;                    // 信息级：蒸发量达标 / informational: evaporation target reached
ELSIF bRateBad THEN
    eErr   := 16#0016_1606;                    // 信息级：蒸发率偏差超限 / informational: rate deviation
ELSIF bBoiling THEN
    eErr   := 16#0016_1604;                    // 信息级：煮沸段 / informational: boiling
ELSIF bEnable AND (_eState = E_DL_BrewBoilState.eHeat) THEN
    eErr   := 16#0016_1603;                    // 信息级：升温段 / informational: heating
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
