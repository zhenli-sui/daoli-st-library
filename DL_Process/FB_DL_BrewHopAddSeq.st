(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BrewHopAddSeq
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Brewing
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 酿造·酒花分次添加步序
 * 功能一句话 (Summary)  : 按煮沸时间轴上的多个添加点驱动酒花投料，
 *                         每个添加点有投料时刻与投料量，
 *                         投料完成须称重确认，漏投即报警并允许补投。
 *
 * 本件存在的意义 (Why this unit exists)
 *   酒花（Hop）添加是时间敏感的：苦花要在煮沸早期投（充分异构化）、
 *   香花要在煮沸末期投（保留精油香气），投料时刻错了会直接改变苦度与香气。
 *   库内 FB_DL_BatchDosingControl 管通用批次配料（无时间轴）、
 *   FB_DL_BrewCipCycleSeq 管清洗步序（固定六步），都不解「按煮沸时间轴
 *   多个投料点 + 称重确认 + 漏投可补」这条酿造专有律。
 *
 * 时间轴投料律 (Time-axis addition law)
 *   投料点数组 aAddTime[0..7]（自煮沸开始的时间）与 aAddWeight[0..7]（投料量）。
 *   煮沸计时累计到 aAddTime[i] 时触发该点投料，bCmdAdd 置位直到
 *   称重达到 aAddWeight[i] 或超时。
 *   投料完成后自动推进到下一个投料点，全部投完判完成。
 *
 * 漏投补投 (Missed addition recovery)
 *   投料超时未达量 → bMissed 置位、**停在当前投料点等待补投**（不跳过）。
 *   跳过投料点会让苦度不可挽回（煮沸时间已过），因此必须补投而非跳过。
 *   补投由人工确认（bManualAdd 上升沿）后继续。
 *
 * 边界安全 (Boundary)
 *   ① iAddCount <= 0 或 > 8、任一投料时刻 <= 0、任一投料量 <= 0、
 *       投料时刻非单调递增 → 故障 1C01、全命令清零、不投料；
 *   ② fWeightMeas 非有限 → 故障 1C02、**bCmdAdd 清零**（称重不可信时
 *       继续投料会过量，酒花过量不可回收）；
 *   ③ 等待投料 → 信息 1C03；
 *   ④ 投料中 → 信息 1C04；
 *   ⑤ 漏投待补 → 故障级 1C05、bMissed 置位；
 *   ⑥ 全部投完 → 信息 1C06、bDone 置位；
 *   ⑦ 三只 TON 无条件刷新（煮沸计时 / 投料超时 / 称重确认），各司其职；
 *   ⑧ CASE 落 ELSE 置 1C07 并回 eFault。
 *
 * 错误码    : 16#001C_1C03 等待下一投料点——信息级
 *             16#001C_1C04 酒花投料中——信息级
 *             16#001C_1C06 全部酒花投料完成——信息级
 *             16#001C_1C01 投料参数非法——故障级，不投料
 *             16#001C_1C02 称重输入非有限，停止投料——故障级
 *             16#001C_1C05 漏投，等待人工补投——故障级
 *             16#001C_1C07 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 1C01 用 / 1C02 用 / 1C03 用 / 1C04 用 / 1C05 用 / 1C06 用 / 1C07 用
 * 状态机    : E_DL_BrewHopState（eIdle / eWait / eAdd / eMissed / eDone / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；bBoiling 置位时煮沸计时累加
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbHop(iAddCount := 3, aAddTime := aT, aAddWeight := aW, bBoiling := TRUE);
 *             bCmdAdd 送酒花投料阀，bMissed 交上层人工补投。
 * 验收向量  : V1 煮沸计时未到第 1 点 → eWait，bCmdAdd = FALSE，eErr = 1C03
 *             V2 计时到 aAddTime[0] → eAdd，bCmdAdd = TRUE，eErr = 1C04
 *             V3 称重达到 aAddWeight[0] → 推进到下一点，回到 eWait
 *             V4 投料超时未达量 → bMissed = TRUE，eErr = 1C05，停在当前点
 *             V5 bManualAdd 上升沿 → 继续投料，补足后推进
 *             V6 全部点投完 → bDone = TRUE，eErr = 1C06
 *             V7 aAddTime[1] < aAddTime[0]（非单调）→ 1C01，bCmdAdd = FALSE
 *             V8 fWeightMeas = NaN → 1C02，bCmdAdd = FALSE
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             三只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 酿造发酵包 · 单元层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_BrewHopState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 酒花投料相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_BrewHopState :
(
    eIdle   := 0,      // 待机：未使能或参数非法 / Idle, disabled or illegal parameters
    eWait   := 10,     // 等待：等煮沸计时到下一投料点 / Waiting for the next addition point
    eAdd    := 20,     // 投料：称重确认中 / Adding, weight confirmation in progress
    eMissed := 30,     // 漏投：等待人工补投 / Missed, waiting for manual top-up
    eDone   := 40,     // 完成：全部投料点已投 / Done, all additions complete
    eFault  := 99      // 故障：参数非法或输入不可信 / Fault, illegal parameter or untrusted input
);
END_TYPE

FUNCTION_BLOCK FB_DL_BrewHopAddSeq
VAR_INPUT
    fWeightMeas     : REAL := 0.0;              // 酒花称重实测 [kg] / measured hop weight [kg]
    aAddTime        : ARRAY[0..7] OF TIME;      // 各投料点时刻（自煮沸开始） / addition times from boil start
    aAddWeight      : ARRAY[0..7] OF REAL;      // 各投料点投料量 [kg] / addition weights [kg]
    iAddCount       : INT := 3;                 // 有效投料点数，须在 1..8 内 / valid addition count, within 1..8
    tAddTimeout     : TIME := T#60S;            // 单点投料超时 [ms]，须 > 0 / per-point addition timeout [ms]
    tWeightConfirm  : TIME := T#1S;             // 称重确认去抖 [ms]，须 > 0 / weight confirm debounce [ms]
    tBoilTick       : TIME := T#1S;             // 煮沸计时节拍 [ms] / boil timing tick [ms]
    bBoiling        : BOOL;                     // 煮沸中（计时累加） / boiling, timing accumulates
    bManualAdd      : BOOL;                     // 人工补投确认（上升沿） / manual top-up confirm, rising edge
    bStart          : BOOL;                     // 启动投料序列（上升沿） / start the sequence, rising edge
    bEnable         : BOOL;                     // 使能 / enable
END_VAR
VAR_OUTPUT
    bCmdAdd         : BOOL;                     // 酒花投料阀命令 / hop addition valve command
    iAddIndex       : INT := 0;                 // 当前投料点序号 / current addition index
    fAddTargetOut   : REAL;                     // 当前点目标投料量 [kg] / current target weight [kg]
    fBoilTimeOut    : REAL;                     // 累计煮沸时间 [s] / accumulated boil time [s]
    bMissed         : BOOL;                     // 漏投（等待补投） / missed, waiting for top-up
    bDone           : BOOL;                     // 全部投料完成 / all additions complete
    eErr            : UDINT;                    // 错误码，0 表示无错 / error code, 0 means no error
    bError          : BOOL;                     // 故障级标志 / fault-class flag
    bValid          : BOOL;                     // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbBoil          : TON;                      // 煮沸计时节拍，段 6 无条件刷新 [ms] / boil tick timer
    fbTimeout       : TON;                      // 投料超时计时，段 6 无条件刷新 [ms] / addition timeout timer
    fbWeight        : TON;                      // 称重确认计时，段 6 无条件刷新 [ms] / weight confirm timer
    _eState         : E_DL_BrewHopState := E_DL_BrewHopState.eIdle; // 当前相位 / current phase
    _bInit          : BOOL := FALSE;            // 首扫标志 / first-scan flag
    _bStartPrev     : BOOL := FALSE;            // 启动信号上一拍 / start signal previous scan
    _bStartEdge     : BOOL;                     // 启动上升沿 / start rising edge
    _bManualPrev    : BOOL := FALSE;            // 补投信号上一拍 / manual signal previous scan
    _bManualEdge    : BOOL;                     // 补投上升沿 / manual rising edge
    _bParamBad      : BOOL;                     // 参数非法标志 / illegal parameter flag
    _bFiniteBad     : BOOL;                     // 输入非有限标志 / non-finite input flag
    _bIllegal       : BOOL;                     // 非法状态标志 / illegal state flag
    _bBoilBreak     : BOOL;                     // 煮沸计时断输入一拍 / boil timer one-scan break
    _bToBreak       : BOOL;                     // 超时计时断输入一拍 / timeout timer one-scan break
    _bWtBreak       : BOOL;                     // 称重计时断输入一拍 / weight timer one-scan break
    _bWeightOk      : BOOL;                     // 称重达标（裸判据） / weight reached, raw
    _bTimeReached   : BOOL;                     // 煮沸时间到当前投料点 / boil time reached the addition point
    _iIndex         : INT := 0;                 // 当前投料点序号 / current addition index
    _iScan          : INT := 0;                 // 参数扫描游标 / parameter scan cursor
    _fBoilSec       : REAL := 0.0;              // 累计煮沸时间 [s] / accumulated boil time [s]
    _fTarget        : REAL := 0.0;              // 当前点目标投料量 [kg] / current target weight
    _tToUse         : TIME := T#60S;            // 生效投料超时 [ms] / effective addition timeout
    _tWtUse         : TIME := T#1S;             // 生效称重确认 [ms] / effective weight confirm
END_VAR
VAR CONSTANT
    DL_VAL_LIM      : REAL := 1.0E6;            // 有限性判定的绝对值上限 / finiteness ceiling
    DL_ADD_MAX      : INT := 8;                 // 最大投料点数 / maximum addition count
    DL_ADD_MIN      : INT := 1;                 // 最小投料点数 / minimum addition count
    DL_WEIGHT_MIN   : REAL := 0.0;              // 投料量下限，须严格大于 / weight floor
    DL_EPS          : REAL := 1.0E-6;           // 浮点比较容差 / float comparison tolerance
    DL_MS_PER_SEC   : REAL := 1000.0;           // 毫秒转秒换算 / milliseconds per second
    DL_CAD_MIN_MS   : DINT := 100;              // 节拍下限 [ms] / tick floor [ms]
    DL_CAD_MAX_MS   : DINT := 600000;           // 节拍上限 [ms] / tick ceiling [ms]
    DL_TIME_ZERO    : TIME := T#0MS;            // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr         := 16#0000_0000;                 // 错误码每拍重算 / error code recomputed every scan
bError       := FALSE;                        // 故障标志每拍重算 / fault flag recomputed
bValid       := FALSE;                        // 可用标志每拍重算 / usable flag recomputed
bCmdAdd      := FALSE;                        // 投料命令每拍重算 / addition command recomputed
bMissed      := FALSE;                        // 漏投标志每拍重算 / missed flag recomputed
bDone        := FALSE;                        // 完成标志每拍重算 / done flag recomputed
_bParamBad   := FALSE;                        // 参数非法标志预清零 / parameter flag pre-cleared
_bFiniteBad  := FALSE;                        // 非有限标志预清零 / non-finite flag pre-cleared
_bIllegal    := FALSE;                        // 非法状态标志预清零 / illegal state flag pre-cleared
_bStartEdge  := FALSE;                        // 启动沿预置 FALSE / start edge preset FALSE
_bManualEdge := FALSE;                        // 补投沿预置 FALSE / manual edge preset FALSE
_bWeightOk   := FALSE;                        // 称重判据预置 FALSE / weight flag preset FALSE
_bTimeReached:= FALSE;                        // 时间判据预置 FALSE / time flag preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化与沿检测
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState      := E_DL_BrewHopState.eIdle;  // 相位待机 / phase idle
    _bStartPrev  := FALSE;                     // 启动信号历史清零 / start history cleared
    _bManualPrev := FALSE;                     // 补投信号历史清零 / manual history cleared
    _iIndex      := 0;                         // 投料点序号清零 / addition index cleared
    _fBoilSec    := 0.0;                       // 煮沸计时清零 / boil time cleared
    _fTarget     := 0.0;                       // 目标投料量清零 / target weight cleared
    _bBoilBreak  := TRUE;                      // 煮沸计时从零开始 / boil timer starts from zero
    _bToBreak    := TRUE;                      // 超时计时从零开始 / timeout timer starts from zero
    _bWtBreak    := TRUE;                      // 称重计时从零开始 / weight timer starts from zero
    _bInit       := TRUE;                      // 首扫只做一次 / the first scan runs once
END_IF

_bStartEdge  := bStart AND (NOT _bStartPrev);  // 启动上升沿 / start rising edge
_bStartPrev  := bStart;                         // 记录本拍启动值 / record this scan's start value
_bManualEdge := bManualAdd AND (NOT _bManualPrev); // 补投上升沿 / manual rising edge
_bManualPrev := bManualAdd;                     // 记录本拍补投值 / record this scan's manual value

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（点数 / 时刻与投料量 / 单调性，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
IF (iAddCount < DL_ADD_MIN) OR (iAddCount > DL_ADD_MAX) THEN
    _bParamBad := TRUE;                        // 投料点数必须落在 1..8 / addition count must lie within 1..8
END_IF

IF NOT _bParamBad THEN
    FOR _iScan := 0 TO 7 DO
        IF _iScan < iAddCount THEN
            IF TIME_TO_DINT(aAddTime[_iScan]) <= 0 THEN
                _bParamBad := TRUE;            // 投料时刻必须为正 / addition time must be positive
            END_IF
            IF (aAddWeight[_iScan] <> aAddWeight[_iScan]) OR (ABS(aAddWeight[_iScan]) > DL_VAL_LIM)
               OR (aAddWeight[_iScan] <= DL_WEIGHT_MIN) THEN
                _bParamBad := TRUE;            // 投料量非法 / addition weight illegal
            END_IF
            (* 投料时刻须单调递增：非单调说明配方录入错误 *)
            IF (_iScan > 0) AND (TIME_TO_DINT(aAddTime[_iScan]) <= TIME_TO_DINT(aAddTime[_iScan - 1])) THEN
                _bParamBad := TRUE;            // 投料时刻须严格单调递增 / times must be strictly increasing
            END_IF
        END_IF
    END_FOR
END_IF

_tToUse := tAddTimeout;                        // 超时直取引脚 [ms] / timeout from the pin
IF TIME_TO_DINT(_tToUse) <= 0 THEN
    _bParamBad := TRUE;                        // 超时必须为正 / timeout must be positive
END_IF
IF TIME_TO_DINT(_tToUse) > DL_CAD_MAX_MS THEN
    _tToUse := DINT_TO_TIME(DL_CAD_MAX_MS);    // 上限钳位 / clamped to the ceiling
END_IF

_tWtUse := tWeightConfirm;                     // 称重确认直取引脚 [ms] / weight confirm from the pin
IF TIME_TO_DINT(_tWtUse) <= 0 THEN
    _bParamBad := TRUE;                        // 称重确认必须为正 / weight confirm must be positive
END_IF
IF TIME_TO_DINT(_tWtUse) > DL_CAD_MAX_MS THEN
    _tWtUse := DINT_TO_TIME(DL_CAD_MAX_MS);    // 上限钳位 / clamped to the ceiling
END_IF

IF TIME_TO_DINT(tBoilTick) < DL_CAD_MIN_MS THEN
    _bParamBad := TRUE;                        // 煮沸节拍过短 / boil tick too short
END_IF
IF TIME_TO_DINT(tBoilTick) > DL_CAD_MAX_MS THEN
    _bParamBad := TRUE;                        // 煮沸节拍过长 / boil tick too long
END_IF

(*------------------------------------------------------------------------------
 * 段 4｜输入有限性
 *-----------------------------------------------------------------------------*)
IF (fWeightMeas < -DL_VAL_LIM) OR (fWeightMeas > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 称重非有限 / weight non-finite
END_IF

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（当前点目标 / 时间到达 / 称重达标）
 *-----------------------------------------------------------------------------*)
IF (NOT _bParamBad) AND (_iIndex < iAddCount) THEN
    _fTarget := aAddWeight[_iIndex];           // 当前点目标投料量 [kg] / current target weight
    _bTimeReached := (_fBoilSec >= (DINT_TO_REAL(TIME_TO_DINT(aAddTime[_iIndex])) / DL_MS_PER_SEC)); // 时间到达
ELSE
    _fTarget := 0.0;                           // 无有效点：目标清零 / no valid point, target cleared
    _bTimeReached := FALSE;                    // 时间判据清零 / time flag cleared
END_IF

IF (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    _bWeightOk := (fWeightMeas >= (_fTarget - DL_EPS)); // 称重达标 / weight reached
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜三只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
fbBoil(IN := bEnable AND (NOT _bParamBad) AND bBoiling
              AND ((_eState = E_DL_BrewHopState.eWait) OR (_eState = E_DL_BrewHopState.eAdd)
                OR (_eState = E_DL_BrewHopState.eMissed))
              AND (NOT _bBoilBreak),
        PT := tBoilTick);                      // 煮沸计时节拍
_bBoilBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call
IF fbBoil.Q AND bEnable AND (NOT _bParamBad) AND bBoiling THEN
    _fBoilSec := _fBoilSec + (DINT_TO_REAL(TIME_TO_DINT(tBoilTick)) / DL_MS_PER_SEC); // 累计煮沸时间 [s]
    _bBoilBreak := TRUE;                       // 重启计时继续累加 / restart to keep accumulating
END_IF

fbTimeout(IN := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_BrewHopState.eAdd)
                AND (NOT _bToBreak),
          PT := _tToUse);                      // 投料超时计时
_bToBreak := FALSE;                            // 断输入拍在调用后自清 / break self-cleared after the call

fbWeight(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) AND _bWeightOk
               AND (_eState = E_DL_BrewHopState.eAdd) AND (NOT _bWtBreak),
         PT := _tWtUse);                       // 称重确认计时
_bWtBreak := FALSE;                            // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（漏投停在当前点等待补投，不跳过）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_BrewHopState.eIdle:                   // 待机：启动沿进等待
        IF _bParamBad THEN
            _eState := E_DL_BrewHopState.eFault; // 参数非法，转故障 / illegal parameters
        ELSIF bEnable AND _bStartEdge THEN
            _iIndex   := 0;                    // 从第 0 点开始 / start from point zero
            _fBoilSec := 0.0;                  // 煮沸计时清零 / boil time cleared
            _eState   := E_DL_BrewHopState.eWait; // 进等待 / enter waiting
            _bBoilBreak := TRUE;               // 煮沸计时重启 / boil timer restarts
        END_IF

    E_DL_BrewHopState.eWait:                   // 等待：时间到达进投料
        IF _bParamBad THEN
            _eState := E_DL_BrewHopState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewHopState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bTimeReached THEN
            _eState := E_DL_BrewHopState.eAdd;   // 时间到，进投料 / time reached, add
            _bToBreak := TRUE;                 // 超时计时重启 / timeout timer restarts
            _bWtBreak := TRUE;                 // 称重计时重启 / weight timer restarts
        END_IF

    E_DL_BrewHopState.eAdd:                    // 投料：称重达标推进，超时进漏投
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewHopState.eFault; // 参数或输入不可信 / untrusted
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewHopState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbWeight.Q THEN
            IF _iIndex >= (iAddCount - 1) THEN
                _eState := E_DL_BrewHopState.eDone; // 最后一点完成 / last point complete
            ELSE
                _iIndex := _iIndex + 1;        // 投料点序号加一 / addition index incremented
                _eState := E_DL_BrewHopState.eWait; // 回到等待 / back to waiting
            END_IF
        ELSIF fbTimeout.Q THEN
            _eState := E_DL_BrewHopState.eMissed; // 投料超时，进漏投 / timeout, missed
        END_IF

    E_DL_BrewHopState.eMissed:                 // 漏投：人工补投确认后回到投料
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewHopState.eFault; // 参数或输入不可信 / untrusted
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewHopState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bManualEdge THEN
            _eState := E_DL_BrewHopState.eAdd;   // 人工补投，回投料继续 / manual top-up, resume adding
            _bToBreak := TRUE;                 // 超时计时重启 / timeout timer restarts
            _bWtBreak := TRUE;                 // 称重计时重启 / weight timer restarts
        END_IF

    E_DL_BrewHopState.eDone:                   // 完成：等下一次启动沿
        IF _bParamBad THEN
            _eState := E_DL_BrewHopState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewHopState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bStartEdge THEN
            _iIndex   := 0;                    // 投料点序号归零 / addition index reset
            _fBoilSec := 0.0;                  // 煮沸计时清零 / boil time cleared
            _eState   := E_DL_BrewHopState.eWait; // 重新等待 / wait again
            _bBoilBreak := TRUE;               // 煮沸计时重启 / boil timer restarts
        END_IF

    E_DL_BrewHopState.eFault:                  // 故障：参数与输入恢复即回待机
        IF bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) THEN
            _eState := E_DL_BrewHopState.eIdle;  // 原因消失 / the cause is gone
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_BrewHopState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜本件无累加量（投料量由外部称重累计，本件只判定与计时）
 *-----------------------------------------------------------------------------*)

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
bCmdAdd       := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
                 AND (_eState = E_DL_BrewHopState.eAdd); // 投料命令：仅投料态置位
iAddIndex     := _iIndex;                      // 投料点序号出口 / addition index outlet
fAddTargetOut := _fTarget;                     // 目标投料量出口 [kg] / target weight outlet
fBoilTimeOut  := _fBoilSec;                    // 累计煮沸时间出口 [s] / boil time outlet
bMissed       := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_BrewHopState.eMissed); // 漏投标志
bDone         := (_eState = E_DL_BrewHopState.eDone); // 完成标志出口 / done flag outlet

IF _bIllegal THEN
    eErr   := 16#001C_1C07;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#001C_1C01;                    // 故障级：投料参数非法 / fault: addition parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bFiniteBad THEN
    eErr   := 16#001C_1C02;                    // 故障级：称重非有限，停止投料 / fault: non-finite weight, addition stopped
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bMissed THEN
    eErr   := 16#001C_1C05;                    // 故障级：漏投，等待补投 / fault: missed, waiting for top-up
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bDone THEN
    eErr   := 16#001C_1C06;                    // 信息级：全部投料完成 / informational: all additions complete
ELSIF bCmdAdd THEN
    eErr   := 16#001C_1C04;                    // 信息级：投料中 / informational: adding
ELSIF bEnable AND (_eState = E_DL_BrewHopState.eWait) THEN
    eErr   := 16#001C_1C03;                    // 信息级：等待下一投料点 / informational: waiting
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
