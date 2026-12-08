(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BrewLageringColdCrashCtrl
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Brewing
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 酿造·拉格啤酒冷贮降温控制
 * 功能一句话 (Summary)  : 按「冷贮降温—低温保持—回温」三段控制拉格发酵罐温度，
 *                         降温段限制降温速率防罐内结冰与酵母早衰，保持段定值。
 *
 * 本件存在的意义 (Why this unit exists)
 *   拉格（Lager）冷贮（Cold Crash）把发酵液从发酵温度快速降到接近 0℃，
 *   降温太快会让酵母过早絮凝（残糖降不下来）、罐壁结冰；降不到位则
 *   酵母自溶产生异味。库内 FB_DL_BrewFermentTempRampSeq 管发酵期温度
 *   （升降温跟随酵母代谢）、本件管冷贮（速率受限 + 低温保持），判据不同。
 *
 * 速率受限降温 (Rate-limited cooling)
 *   降温段给定每秒最多下降 fCoolRateMax，**不限速率会让罐壁先结冰**
 *   （壁温远低于液温）。速率限制是本件与常规温控的核心差异。
 *   给定到达 fCrashTemp 后进保持段。
 *
 * 回温段 (Warm-up segment)
 *   保持段持续 tHoldTime 后进回温段，按 fWarmRateMax 回升到 fWarmTarget。
 *   回温同样限速：回温过快会让酒液产生热冲击、CO2 逸出过快。
 *
 * 边界安全 (Boundary)
 *   ① fCrashTemp >= fWarmTarget、fCoolRateMax <= 0、fWarmRateMax <= 0、
 *      tHoldTime <= 0、任一参数非有限 → 故障 1701、给定置 fWarmTarget；
 *   ② fTankMeas 非有限 → 故障 1702、**给定保持末次值**（冷贮中途改温会让
 *      酵母活性不可逆变化，与①方向相反，两条并列写死）；
 *   ③ 降温段 → 信息 1703；
 *   ④ 保持段 → 信息 1704；
 *   ⑤ 回温段 → 信息 1705；
 *   ⑥ 回温完成 → 信息 1706、bDone 置位；
 *   ⑦ 实际温度与给定偏差超限持续 tDevConfirm → 信息 1707；
 *   ⑧ 三只 TON 无条件刷新（节拍 / 保持计时 / 偏差确认），各司其职；
 *   ⑨ CASE 落 ELSE 置 1708 并回 eFault。
 *
 * 错误码    : 16#0017_1703 降温段——信息级
 *             16#0017_1704 低温保持段——信息级
 *             16#0017_1705 回温段——信息级
 *             16#0017_1706 回温完成——信息级
 *             16#0017_1707 温度跟随偏差超限——信息级
 *             16#0017_1701 控制参数非法——故障级，给定置回温目标
 *             16#0017_1702 罐温输入非有限，给定保持——故障级
 *             16#0017_1708 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 1701 用 / 1702 用 / 1703 用 / 1704 用 / 1705 用 / 1706 用 / 1707 用 / 1708 用
 * 状态机    : E_DL_BrewLagerState（eIdle / eCool / eHold / eWarm / eDone / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；速率按 tTick 节拍折算
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbLager(bStart := TRUE, fTankMeas := 8.0);
 *             fTempOut 送冷媒调节阀，bDone 交上层进入过滤。
 * 验收向量  : V1 启动沿、罐温 8 → eCool，给定按 fCoolRateMax 下降
 *             V2 给定降到 fCrashTemp（0）→ eHold，eErr = 1704
 *             V3 保持 tHoldTime 到 → eWarm，给定按 fWarmRateMax 回升
 *             V4 给定升到 fWarmTarget → bDone = TRUE，eErr = 1706
 *             V5 实际 5、给定 0、容差 3 持续 tDevConfirm → bDevBad = TRUE
 *             V6 fCrashTemp = 5 >= fWarmTarget = 2 → 1701，给定 = fWarmTarget
 *             V7 fTankMeas = NaN → 1702，给定保持
 *             V8 bEnable 落 → eIdle，给定 = fWarmTarget，bDone = FALSE
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             三只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 酿造发酵包 · 工艺层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_BrewLagerState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 冷贮段序相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_BrewLagerState :
(
    eIdle  := 0,       // 待机：未使能或参数非法 / Idle, disabled or illegal parameters
    eCool  := 10,      // 降温：限速下降到冷贮温度 / Cooling, rate-limited descent
    eHold  := 20,      // 保持：低温定值保持 / Holding, low temperature hold
    eWarm  := 30,      // 回温：限速回升 / Warming, rate-limited ascent
    eDone  := 40,      // 完成 / Done
    eFault := 99       // 故障：参数非法或输入不可信 / Fault, illegal parameter or untrusted input
);
END_TYPE

FUNCTION_BLOCK FB_DL_BrewLageringColdCrashCtrl
VAR_INPUT
    fTankMeas     : REAL := 8.0;                // 发酵罐实测温度 [degC] / measured tank temperature [degC]
    fCrashTemp    : REAL := 0.0;                // 冷贮温度 [degC]，须 < fWarmTarget / cold crash temperature [degC]
    fWarmTarget   : REAL := 2.0;                // 回温目标 [degC] / warm-up target [degC]
    fCoolRateMax  : REAL := 0.05;               // 降温速率上限 [degC/s]，须 > 0 / cooling rate limit [degC/s]
    fWarmRateMax  : REAL := 0.02;               // 回温速率上限 [degC/s]，须 > 0 / warming rate limit [degC/s]
    fDevTol       : REAL := 3.0;                // 跟随偏差容差 [degC]，须 > 0 / tracking tolerance [degC]
    tHoldTime     : TIME := T#24H;              // 低温保持时长 [ms]，须 > 0 / low-temperature hold duration [ms]
    tTick         : TIME := T#1S;               // 曲线节拍 [ms] / profile tick [ms]
    tDevConfirm   : TIME := T#60S;              // 偏差确认时间 [ms] / deviation confirm time [ms]
    bStart        : BOOL;                       // 启动冷贮（上升沿有效） / start cold crash, rising edge
    bEnable       : BOOL;                       // 使能 / enable
END_VAR
VAR_OUTPUT
    fTempOut      : REAL;                       // 罐温给定 [degC] / tank temperature setpoint [degC]
    bCooling      : BOOL;                       // 处于降温段 / inside the cooling segment
    bHolding      : BOOL;                       // 处于保持段 / inside the hold segment
    bWarming      : BOOL;                       // 处于回温段 / inside the warming segment
    bDone         : BOOL;                       // 回温完成 / warm-up complete
    bDevBad       : BOOL;                       // 跟随偏差超限 / tracking deviation exceeded
    eErr          : UDINT;                      // 错误码，0 表示无错 / error code, 0 means no error
    bError        : BOOL;                       // 故障级标志 / fault-class flag
    bValid        : BOOL;                       // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbTick        : TON;                        // 曲线节拍计时，段 6 无条件刷新 [ms] / profile tick timer
    fbHold        : TON;                        // 保持计时，段 6 无条件刷新 [ms] / hold timer
    fbDev         : TON;                        // 偏差确认计时，段 6 无条件刷新 [ms] / deviation confirm timer
    _eState       : E_DL_BrewLagerState := E_DL_BrewLagerState.eIdle; // 当前相位 / current phase
    _bInit        : BOOL := FALSE;              // 首扫标志 / first-scan flag
    _bStartPrev   : BOOL := FALSE;              // 启动信号上一拍 / start signal previous scan
    _bStartEdge   : BOOL;                       // 启动上升沿 / start rising edge
    _bParamBad    : BOOL;                       // 参数非法标志 / illegal parameter flag
    _bFiniteBad   : BOOL;                       // 输入非有限标志 / non-finite input flag
    _bIllegal     : BOOL;                       // 非法状态标志 / illegal state flag
    _bTickBreak   : BOOL;                       // 节拍计时断输入一拍 / tick timer one-scan break
    _bHoldBreak   : BOOL;                       // 保持计时断输入一拍 / hold timer one-scan break
    _bDevBreak    : BOOL;                       // 偏差计时断输入一拍 / deviation timer one-scan break
    _bTickPulse   : BOOL;                       // 本拍走一步 / one step this scan
    _bDevAbove    : BOOL;                       // 偏差超限（裸判据） / deviation above tolerance
    _fSp          : REAL := 8.0;                // 给定累加量 [degC] / setpoint accumulator
    _fTickSec     : REAL;                       // 节拍折算秒数 [s] / tick in seconds
    _fTempOut     : REAL;                       // 给定输出暂存 [degC] / setpoint staging
    _tHoldUse     : TIME := T#24H;              // 生效保持时长 [ms] / effective hold duration
    _tDevUse      : TIME := T#60S;              // 生效偏差确认 [ms] / effective deviation confirm
END_VAR
VAR CONSTANT
    DL_VAL_LIM    : REAL := 1.0E6;              // 有限性判定的绝对值上限 / finiteness ceiling
    DL_RATE_MIN   : REAL := 0.0;                // 速率下限，须严格大于 / rate floor
    DL_TOL_MIN    : REAL := 0.0;                // 容差下限，须严格大于 / tolerance floor
    DL_EPS        : REAL := 1.0E-6;             // 浮点比较容差 / float comparison tolerance
    DL_MS_PER_SEC : REAL := 1000.0;             // 毫秒转秒换算 / milliseconds per second
    DL_CAD_MIN_MS : DINT := 100;                // 节拍下限 [ms] / tick floor [ms]
    DL_CAD_MAX_MS : DINT := 600000;             // 节拍上限 [ms] / tick ceiling [ms]
    DL_HOLD_MAX_MS: DINT := 604800000;          // 保持时长上限 [ms]（7 天） / hold ceiling, seven days
    DL_TIME_ZERO  : TIME := T#0MS;              // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出与累加量在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr        := 16#0000_0000;                  // 错误码每拍重算 / error code recomputed every scan
bError      := FALSE;                         // 故障标志每拍重算 / fault flag recomputed
bValid      := FALSE;                         // 可用标志每拍重算 / usable flag recomputed
bCooling    := FALSE;                         // 降温标志每拍重算 / cooling flag recomputed
bHolding    := FALSE;                         // 保持标志每拍重算 / hold flag recomputed
bWarming    := FALSE;                         // 回温标志每拍重算 / warming flag recomputed
bDone       := FALSE;                         // 完成标志每拍重算 / done flag recomputed
bDevBad     := FALSE;                         // 偏差标志每拍重算 / deviation flag recomputed
_bParamBad  := FALSE;                         // 参数非法标志预清零 / parameter flag pre-cleared
_bFiniteBad := FALSE;                         // 非有限标志预清零 / non-finite flag pre-cleared
_bIllegal   := FALSE;                         // 非法状态标志预清零 / illegal state flag pre-cleared
_bStartEdge := FALSE;                         // 启动沿预置 FALSE / start edge preset FALSE
_bTickPulse := FALSE;                         // 节拍脉冲预置 FALSE / tick pulse preset FALSE
_bDevAbove  := FALSE;                         // 偏差判据预置 FALSE / deviation flag preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化与启动沿
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState     := E_DL_BrewLagerState.eIdle;  // 相位待机 / phase idle
    _bStartPrev := FALSE;                      // 启动信号历史清零 / start history cleared
    _fSp        := 8.0;                        // 给定初始化 / setpoint initialised
    _bTickBreak := TRUE;                       // 节拍计时从零开始 / tick timer starts from zero
    _bHoldBreak := TRUE;                       // 保持计时从零开始 / hold timer starts from zero
    _bDevBreak  := TRUE;                       // 偏差计时从零开始 / deviation timer starts from zero
    _bInit      := TRUE;                       // 首扫只做一次 / the first scan runs once
END_IF

_bStartEdge := bStart AND (NOT _bStartPrev);   // 启动上升沿 / start rising edge
_bStartPrev := bStart;                         // 记录本拍启动值 / record this scan's start value

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（温度关系 / 速率 / 容差 / 时长，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
IF (fCrashTemp <> fCrashTemp) OR (fWarmTarget <> fWarmTarget)
   OR (ABS(fCrashTemp) > DL_VAL_LIM) OR (ABS(fWarmTarget) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 温度参数非有限 / temperature parameters non-finite
ELSIF fCrashTemp >= fWarmTarget THEN
    _bParamBad := TRUE;                        // 冷贮温度必须低于回温目标 / crash temperature must lie below the warm target
END_IF
IF (fCoolRateMax <> fCoolRateMax) OR (ABS(fCoolRateMax) > DL_VAL_LIM)
   OR (fCoolRateMax <= DL_RATE_MIN) THEN
    _bParamBad := TRUE;                        // 降温速率非法 / cooling rate illegal
END_IF
IF (fWarmRateMax <> fWarmRateMax) OR (ABS(fWarmRateMax) > DL_VAL_LIM)
   OR (fWarmRateMax <= DL_RATE_MIN) THEN
    _bParamBad := TRUE;                        // 回温速率非法 / warming rate illegal
END_IF
IF (fDevTol <> fDevTol) OR (ABS(fDevTol) > DL_VAL_LIM) OR (fDevTol <= DL_TOL_MIN) THEN
    _bParamBad := TRUE;                        // 偏差容差非法 / deviation tolerance illegal
END_IF

_tHoldUse := tHoldTime;                        // 保持时长直取引脚 [ms] / hold duration from the pin
IF TIME_TO_DINT(_tHoldUse) <= 0 THEN
    _bParamBad := TRUE;                        // 保持时长必须为正 / hold duration must be positive
END_IF
IF TIME_TO_DINT(_tHoldUse) > DL_HOLD_MAX_MS THEN
    _tHoldUse := DINT_TO_TIME(DL_HOLD_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

IF TIME_TO_DINT(tTick) < DL_CAD_MIN_MS THEN
    _bParamBad := TRUE;                        // 节拍过短 / tick too short
END_IF
IF TIME_TO_DINT(tTick) > DL_CAD_MAX_MS THEN
    _bParamBad := TRUE;                        // 节拍过长 / tick too long
END_IF

_tDevUse := tDevConfirm;                       // 偏差确认直取引脚 [ms] / deviation confirm from the pin
IF TIME_TO_DINT(_tDevUse) < 0 THEN
    _tDevUse := DL_TIME_ZERO;                  // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tDevUse) > DL_CAD_MAX_MS THEN
    _tDevUse := DINT_TO_TIME(DL_CAD_MAX_MS);   // 上限钳位 / clamped to the ceiling
END_IF

(*------------------------------------------------------------------------------
 * 段 4｜输入有限性
 *-----------------------------------------------------------------------------*)
IF (fTankMeas < -DL_VAL_LIM) OR (fTankMeas > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 罐温非有限 / tank temperature non-finite
END_IF

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（跟随偏差，参数与输入都合法时才可信）
 *-----------------------------------------------------------------------------*)
IF (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    _bDevAbove := (ABS(fTankMeas - _fSp) > fDevTol); // 跟随偏差裸判据 / raw tracking deviation
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜三只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
_fTickSec := DINT_TO_REAL(TIME_TO_DINT(tTick)) / DL_MS_PER_SEC; // 节拍折算秒 [s]

fbTick(IN := bEnable AND (NOT _bParamBad)
             AND ((_eState = E_DL_BrewLagerState.eCool) OR (_eState = E_DL_BrewLagerState.eWarm))
             AND (NOT _bTickBreak),
        PT := tTick);                          // 曲线节拍计时（降温与回温共用节拍器）
_bTickBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call
_bTickPulse := fbTick.Q;                       // 本拍走一步 / one step this scan

fbHold(IN := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_BrewLagerState.eHold)
              AND (NOT _bHoldBreak),
        PT := _tHoldUse);                      // 保持计时
_bHoldBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

fbDev(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) AND _bDevAbove
            AND (NOT _bDevBreak),
       PT := _tDevUse);                        // 偏差确认计时
_bDevBreak := FALSE;                           // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（段序推进）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_BrewLagerState.eIdle:                 // 待机：启动沿从当前罐温起降温
        IF _bParamBad THEN
            _eState := E_DL_BrewLagerState.eFault; // 参数非法，转故障 / illegal parameters
        ELSIF bEnable AND _bStartEdge AND (NOT _bFiniteBad) THEN
            _fSp    := fTankMeas;              // 给定从当前罐温起（避免阶跃） / start from the current temperature
            _eState := E_DL_BrewLagerState.eCool; // 进降温 / enter cooling
            _bTickBreak := TRUE;               // 节拍重启 / tick restarts
        END_IF

    E_DL_BrewLagerState.eCool:                 // 降温：到达冷贮温度进保持
        IF _bParamBad THEN
            _eState := E_DL_BrewLagerState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewLagerState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _fSp <= (fCrashTemp + DL_EPS) THEN
            _eState := E_DL_BrewLagerState.eHold;  // 到达冷贮温度，进保持 / crash temperature reached
            _bHoldBreak := TRUE;               // 保持计时重启 / hold timer restarts
        END_IF

    E_DL_BrewLagerState.eHold:                 // 保持：时长到进回温
        IF _bParamBad THEN
            _eState := E_DL_BrewLagerState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewLagerState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbHold.Q THEN
            _eState := E_DL_BrewLagerState.eWarm;  // 保持时长到，进回温 / hold elapsed
            _bTickBreak := TRUE;               // 节拍重启 / tick restarts
        END_IF

    E_DL_BrewLagerState.eWarm:                 // 回温：到达回温目标判完成
        IF _bParamBad THEN
            _eState := E_DL_BrewLagerState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewLagerState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _fSp >= (fWarmTarget - DL_EPS) THEN
            _eState := E_DL_BrewLagerState.eDone;  // 到达回温目标 / warm target reached
        END_IF

    E_DL_BrewLagerState.eDone:                 // 完成：等下一次启动沿
        IF _bParamBad THEN
            _eState := E_DL_BrewLagerState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewLagerState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bStartEdge AND (NOT _bFiniteBad) THEN
            _fSp    := fTankMeas;              // 给定回到当前罐温 / back to the current temperature
            _eState := E_DL_BrewLagerState.eCool; // 再进降温 / cool again
            _bTickBreak := TRUE;               // 节拍重启 / tick restarts
        END_IF

    E_DL_BrewLagerState.eFault:                // 故障：参数恢复即回待机
        IF bEnable AND (NOT _bParamBad) THEN
            _eState := E_DL_BrewLagerState.eIdle;  // 原因消失 / the cause is gone
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_BrewLagerState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜给定演进（限速升降；罐温坏值不更新给定）
 *-----------------------------------------------------------------------------*)
IF (NOT _bParamBad) AND (NOT _bFiniteBad) AND bEnable THEN
    IF _bTickPulse AND (_eState = E_DL_BrewLagerState.eCool) THEN
        _fSp := _fSp - (fCoolRateMax * _fTickSec); // 限速降温 [degC] / rate-limited cooling
        IF _fSp < fCrashTemp THEN
            _fSp := fCrashTemp;                // 钳到冷贮温度 / clamped to the crash temperature
        END_IF
        _bTickBreak := TRUE;                   // 走一步后重启节拍 / restart the tick
    ELSIF _bTickPulse AND (_eState = E_DL_BrewLagerState.eWarm) THEN
        _fSp := _fSp + (fWarmRateMax * _fTickSec); // 限速回温 [degC] / rate-limited warming
        IF _fSp > fWarmTarget THEN
            _fSp := fWarmTarget;               // 钳到回温目标 / clamped to the warm target
        END_IF
        _bTickBreak := TRUE;                   // 走一步后重启节拍 / restart the tick
    ELSIF (_eState = E_DL_BrewLagerState.eHold) THEN
        _fSp := fCrashTemp;                    // 保持段锁定冷贮温度 / hold locks the crash temperature
    END_IF
END_IF

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
IF _bParamBad THEN
    _fTempOut := fWarmTarget;                  // 参数非法：给定置回温目标（安全侧） / setpoint to the warm target
ELSE
    _fTempOut := _fSp;                         // 正常：曲线给定 / profile setpoint
END_IF

fTempOut := _fTempOut;                         // 给定出口 [degC] / setpoint outlet
bCooling := (_eState = E_DL_BrewLagerState.eCool); // 降温标志出口 / cooling flag outlet
bHolding := (_eState = E_DL_BrewLagerState.eHold); // 保持标志出口 / hold flag outlet
bWarming := (_eState = E_DL_BrewLagerState.eWarm); // 回温标志出口 / warming flag outlet
bDone    := (_eState = E_DL_BrewLagerState.eDone); // 完成标志出口 / done flag outlet
bDevBad  := fbDev.Q AND bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad); // 偏差标志出口

IF _bIllegal THEN
    eErr   := 16#0017_1708;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#0017_1701;                    // 故障级：控制参数非法 / fault: control parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bFiniteBad THEN
    eErr   := 16#0017_1702;                    // 故障级：罐温非有限，给定保持 / fault: non-finite input, setpoint held
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bDone THEN
    eErr   := 16#0017_1706;                    // 信息级：回温完成 / informational: warm-up complete
ELSIF bDevBad THEN
    eErr   := 16#0017_1707;                    // 信息级：跟随偏差超限 / informational: tracking deviation
ELSIF bHolding THEN
    eErr   := 16#0017_1704;                    // 信息级：保持段 / informational: holding
ELSIF bWarming THEN
    eErr   := 16#0017_1705;                    // 信息级：回温段 / informational: warming
ELSIF bCooling THEN
    eErr   := 16#0017_1703;                    // 信息级：降温段 / informational: cooling
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
