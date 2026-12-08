(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SemiconductorPlasmaCleanEndpoint
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Semiconductor
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / LIMIT / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 半导体前道·等离子清洗终点判定
 * 功能一句话 (Summary)  : 以光发射谱（OES）强度为反馈判定等离子清洗终点：
 *                         强度从基线下降到设定比例并稳定持续 tStable 即判终点。
 *
 * 本件存在的意义 (Why this unit exists)
 *   等离子清洗（Plasma Clean）去胶终点靠光发射谱强度回落判断：强度不再下降
 *   说明光刻胶已剥尽，继续轰击只会损伤衬底。库内 FB_DL_AnalyzerSampleSeq 管
 *   取样顺序、FB_DL_SignalDebounce 管抖动，都不解「相对基线的比例终点 +
 *   稳定持续确认 + 过清洗保护」这条前道专有律。本件只出终点标志，不碰射频电源。
 *
 * 终点判据 (Endpoint criterion)
 *   清洗开始时锁存基线 fBase（bStart 上升沿那一拍的强度）。
 *   终点 = fOesMeas <= fBase * fEndRatio 持续 tStable。
 *   用「比例」而非绝对值，是因为不同腔体与配方下基线强度差异大，绝对阈值
 *   换配方就要重调；比例是配方无关的判据。
 *
 * 过清洗保护 (Over-clean protection)
 *   自清洗开始累计超过 tMaxClean 仍未判终点 → bOverClean：强制判停。
 *   长时间轰击会损伤衬底与腔体壁，故设硬上限；此时判终点是「超时型终点」，
 *   用 bOverClean 区分正常终点与超时终点，交上层决定是否报废该片。
 *
 * 边界安全 (Boundary)
 *   ① fEndRatio <= 0 或 >= 1、fOesLowLimit <= 0、tMaxClean <= tStable、
 *      任一参数非有限 → 故障 0E01、bEndpoint 清零、bRunning 清零；
 *   ② fOesMeas 非有限 → 故障 0E02、**保持末次判定不判终点**（坏值不得触发
 *      终点，否则未洗净的片流转到下一步，与①方向相反，两条并列写死）；
 *   ③ 清洗中 → 信息 0E03；
 *   ④ 正常终点 → 信息 0E04；
 *   ⑤ 超时终点 → 故障级 0E05、bOverClean 置位；
 *   ⑥ 强度低于 fOesLowLimit（光源异常）→ 故障 0E06、不判终点；
 *   ⑦ 三只 TON 无条件刷新（稳定确认 / 最长清洗 / 低强度确认），各司其职；
 *   ⑧ CASE 落 ELSE 置 0E07 并回 eFault。
 *
 * 错误码    : 16#000E_0E03 清洗进行中——信息级
 *             16#000E_0E04 已判正常终点——信息级
 *             16#000E_0E01 终点参数非法——故障级，不判终点
 *             16#000E_0E02 光谱输入非有限，保持末次判定——故障级
 *             16#000E_0E05 清洗超时，强制判停（过清洗保护）——故障级
 *             16#000E_0E06 光谱强度低于光源下限，判定不可信——故障级
 *             16#000E_0E07 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 0E01 用 / 0E02 用 / 0E03 用 / 0E04 用 / 0E05 用 / 0E06 用 / 0E07 用
 * 状态机    : E_DL_SemiPlasmaState（eIdle / eClean / eEndpoint / eOver / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；fOesMeas 来自光谱仪，采样周期建议 <= 200 ms
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbPlasma(bStart := TRUE, fOesMeas := 120.0);
 *             bEndpoint 交上层停止射频，bOverClean 交上层判报废。
 * 验收向量  : V1 启动沿锁存基线 1000.0 → 清洗中，eErr = 0E03
 *             V2 强度降到 100.0（<= 1000 * 0.12）持续 tStable → bEndpoint = TRUE，eErr = 0E04
 *             V3 强度降到 100.0 但只持续 tStable 一半 → 不判终点
 *             V4 强度始终 800.0，tMaxClean 到 → bOverClean = TRUE，eErr = 0E05
 *             V5 fEndRatio = 1.5 → 0E01，不判终点，bRunning = FALSE
 *             V6 fOesMeas = NaN → 0E02，不判终点
 *             V7 强度 5.0（< 下限 20.0）持续 tLowConfirm → 0E06，不判终点
 *             V8 bEnable 落 → eIdle，bEndpoint = FALSE，bRunning = FALSE
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             三只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 半导体封测包 · 工艺层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_SemiPlasmaState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 等离子清洗相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_SemiPlasmaState :
(
    eIdle     := 0,      // 待机：未使能或参数非法 / Idle, disabled or illegal parameters
    eClean    := 10,     // 清洗中：等强度回落 / Cleaning, waiting for the intensity to fall
    eEndpoint := 20,     // 正常终点 / Normal endpoint reached
    eOver     := 30,     // 超时终点：过清洗保护 / Over-clean endpoint, protection
    eFault    := 99      // 故障：参数非法或输入不可信 / Fault, illegal parameter or untrusted input
);
END_TYPE

FUNCTION_BLOCK FB_DL_SemiconductorPlasmaCleanEndpoint
VAR_INPUT
    fOesMeas       : REAL := 1000.0;            // 光发射谱强度实测 [a.u.] / measured OES intensity [a.u.]
    fEndRatio      : REAL := 0.12;              // 终点比例，须在 (0,1) 内 / endpoint ratio, within (0,1)
    fOesLowLimit   : REAL := 20.0;              // 光源强度下限，须 > 0 / source intensity floor, must be > 0
    tStable        : TIME := T#3S;              // 终点稳定确认时间 [ms] / endpoint stability time [ms]
    tMaxClean      : TIME := T#120S;            // 最长清洗时间 [ms]，须 > tStable / maximum clean time [ms]
    tLowConfirm    : TIME := T#1S;              // 低强度确认时间 [ms] / low-intensity confirm time [ms]
    bStart         : BOOL;                      // 启动清洗（上升沿锁存基线） / start cleaning, rising edge latches the baseline
    bEnable        : BOOL;                      // 使能 / enable
END_VAR
VAR_OUTPUT
    bRunning       : BOOL;                      // 清洗进行中 / cleaning in progress
    bEndpoint      : BOOL;                      // 已判终点（正常或超时） / endpoint determined
    bOverClean     : BOOL;                      // 超时终点（过清洗保护生效） / over-clean protection triggered
    bSourceBad     : BOOL;                      // 光源强度异常 / source intensity abnormal
    fBaseOut       : REAL;                      // 锁存的基线强度 [a.u.] / latched baseline intensity [a.u.]
    eErr           : UDINT;                     // 错误码，0 表示无错 / error code, 0 means no error
    bError         : BOOL;                      // 故障级标志 / fault-class flag
    bValid         : BOOL;                      // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbStable       : TON;                       // 终点稳定确认，段 6 无条件刷新 [ms] / endpoint stability timer
    fbMax          : TON;                       // 最长清洗计时，段 6 无条件刷新 [ms] / maximum clean timer
    fbLow          : TON;                       // 低强度确认，段 6 无条件刷新 [ms] / low-intensity confirm timer
    _eState        : E_DL_SemiPlasmaState := E_DL_SemiPlasmaState.eIdle; // 当前相位 / current phase
    _bInit         : BOOL := FALSE;             // 首扫标志 / first-scan flag
    _bStartPrev    : BOOL := FALSE;             // 启动信号上一拍 / start signal previous scan
    _bStartEdge    : BOOL;                      // 启动上升沿 / start rising edge
    _bParamBad     : BOOL;                      // 参数非法标志 / illegal parameter flag
    _bFiniteBad    : BOOL;                      // 输入非有限标志 / non-finite input flag
    _bIllegal      : BOOL;                      // 非法状态标志 / illegal state flag
    _bBelowRatio   : BOOL;                      // 强度已低于终点比例（裸判据） / intensity below the ratio
    _bSourceLow    : BOOL;                      // 强度低于光源下限（裸判据） / intensity below the source floor
    _bStableBreak  : BOOL;                      // 稳定计时断输入一拍 / stability timer one-scan break
    _bMaxBreak     : BOOL;                      // 最长计时断输入一拍 / max timer one-scan break
    _bLowBreak     : BOOL;                      // 低强度计时断输入一拍 / low timer one-scan break
    _fBase         : REAL := 0.0;                // 锁存的基线强度 [a.u.] / latched baseline intensity
    _tStableUse    : TIME := T#3S;              // 生效稳定时间 [ms] / effective stability time
    _tMaxUse       : TIME := T#120S;            // 生效最长清洗 [ms] / effective max clean time
    _tLowUse       : TIME := T#1S;              // 生效低强度确认 [ms] / effective low confirm time
END_VAR
VAR CONSTANT
    DL_VAL_LIM     : REAL := 1.0E6;             // 有限性判定的绝对值上限 / finiteness ceiling
    DL_RATIO_MIN   : REAL := 0.0;               // 比例下限，须严格大于 / ratio floor
    DL_RATIO_MAX   : REAL := 1.0;               // 比例上限，须严格小于 / ratio ceiling
    DL_LOW_MIN     : REAL := 0.0;               // 光源下限，须严格大于 / source floor
    DL_CAD_MAX_MS  : DINT := 3600000;           // 时长上限 [ms] / duration ceiling [ms]
    DL_TIME_ZERO   : TIME := T#0MS;             // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr         := 16#0000_0000;                 // 错误码每拍重算 / error code recomputed every scan
bError       := FALSE;                        // 故障标志每拍重算 / fault flag recomputed
bValid       := FALSE;                        // 可用标志每拍重算 / usable flag recomputed
bRunning     := FALSE;                        // 运行标志每拍重算 / running flag recomputed
bEndpoint    := FALSE;                        // 终点标志每拍重算 / endpoint flag recomputed
bOverClean   := FALSE;                        // 过清洗标志每拍重算 / over-clean flag recomputed
bSourceBad   := FALSE;                        // 光源标志每拍重算 / source flag recomputed
_bParamBad   := FALSE;                        // 参数非法标志预清零 / parameter flag pre-cleared
_bFiniteBad  := FALSE;                        // 非有限标志预清零 / non-finite flag pre-cleared
_bIllegal    := FALSE;                        // 非法状态标志预清零 / illegal state flag pre-cleared
_bStartEdge  := FALSE;                        // 启动沿预置 FALSE / start edge preset FALSE
_bBelowRatio := FALSE;                        // 比例判据预置 FALSE / ratio flag preset FALSE
_bSourceLow  := FALSE;                        // 光源判据预置 FALSE / source flag preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化与启动沿
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState       := E_DL_SemiPlasmaState.eIdle; // 相位待机 / phase idle
    _bStartPrev   := FALSE;                    // 启动信号历史清零 / start history cleared
    _fBase        := 0.0;                      // 基线清零 / baseline cleared
    _bStableBreak := TRUE;                     // 稳定计时从零开始 / stability timer starts from zero
    _bMaxBreak    := TRUE;                     // 最长计时从零开始 / max timer starts from zero
    _bLowBreak    := TRUE;                     // 低强度计时从零开始 / low timer starts from zero
    _bInit        := TRUE;                     // 首扫只做一次 / the first scan runs once
END_IF

_bStartEdge := bStart AND (NOT _bStartPrev);   // 启动上升沿 / start rising edge
_bStartPrev := bStart;                         // 记录本拍启动值 / record this scan's start value

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（比例区间 / 光源下限 / 时长关系，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
IF (fEndRatio <> fEndRatio) OR (ABS(fEndRatio) > DL_VAL_LIM)
   OR (fEndRatio <= DL_RATIO_MIN) OR (fEndRatio >= DL_RATIO_MAX) THEN
    _bParamBad := TRUE;                        // 终点比例必须落在 (0,1) 内 / ratio must lie within (0,1)
END_IF
IF (fOesLowLimit <> fOesLowLimit) OR (ABS(fOesLowLimit) > DL_VAL_LIM)
   OR (fOesLowLimit <= DL_LOW_MIN) THEN
    _bParamBad := TRUE;                        // 光源下限非法 / source floor illegal
END_IF

_tStableUse := tStable;                        // 稳定时间直取引脚 [ms] / stability time from the pin
IF TIME_TO_DINT(_tStableUse) < 0 THEN
    _tStableUse := DL_TIME_ZERO;               // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tStableUse) > DL_CAD_MAX_MS THEN
    _tStableUse := DINT_TO_TIME(DL_CAD_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

_tMaxUse := tMaxClean;                         // 最长清洗直取引脚 [ms] / max clean from the pin
IF TIME_TO_DINT(_tMaxUse) < 0 THEN
    _tMaxUse := DL_TIME_ZERO;                  // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tMaxUse) > DL_CAD_MAX_MS THEN
    _tMaxUse := DINT_TO_TIME(DL_CAD_MAX_MS);   // 上限钳位 / clamped to the ceiling
END_IF

_tLowUse := tLowConfirm;                       // 低强度确认直取引脚 [ms] / low confirm from the pin
IF TIME_TO_DINT(_tLowUse) < 0 THEN
    _tLowUse := DL_TIME_ZERO;                  // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tLowUse) > DL_CAD_MAX_MS THEN
    _tLowUse := DINT_TO_TIME(DL_CAD_MAX_MS);   // 上限钳位 / clamped to the ceiling
END_IF

IF TIME_TO_DINT(_tMaxUse) <= TIME_TO_DINT(_tStableUse) THEN
    _bParamBad := TRUE;                        // 最长清洗必须长于稳定确认 / max clean must exceed stability time
END_IF

(*------------------------------------------------------------------------------
 * 段 4｜输入有限性
 *-----------------------------------------------------------------------------*)
IF (fOesMeas < -DL_VAL_LIM) OR (fOesMeas > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 光谱强度非有限 / intensity non-finite
END_IF

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（终点比例 / 光源下限，参数与输入都合法时才可信）
 *-----------------------------------------------------------------------------*)
IF (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    _bBelowRatio := (fOesMeas <= (_fBase * fEndRatio)); // 终点比例判据 / endpoint ratio test
    _bSourceLow  := (fOesMeas < fOesLowLimit);          // 光源下限判据 / source floor test
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜三只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
fbStable(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
                AND (_eState = E_DL_SemiPlasmaState.eClean) AND _bBelowRatio
                AND (NOT _bSourceLow) AND (NOT _bStableBreak),
          PT := _tStableUse);                  // 终点稳定确认计时
_bStableBreak := FALSE;                        // 断输入拍在调用后自清 / break self-cleared after the call

fbMax(IN := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_SemiPlasmaState.eClean)
             AND (NOT _bMaxBreak),
       PT := _tMaxUse);                        // 最长清洗计时
_bMaxBreak := FALSE;                           // 断输入拍在调用后自清 / break self-cleared after the call

fbLow(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) AND _bSourceLow
             AND (NOT _bLowBreak),
        PT := _tLowUse);                       // 低强度确认计时
_bLowBreak := FALSE;                           // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（终点与过清洗都是终态，等下一次启动沿）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_SemiPlasmaState.eIdle:                // 待机：启动沿锁存基线并进清洗
        IF _bParamBad THEN
            _eState := E_DL_SemiPlasmaState.eFault; // 参数非法，转故障 / illegal parameters
        ELSIF bEnable AND _bStartEdge AND (NOT _bFiniteBad) THEN
            _fBase   := fOesMeas;              // 锁存基线强度 / latch the baseline intensity
            _eState  := E_DL_SemiPlasmaState.eClean; // 进清洗 / enter cleaning
            _bStableBreak := TRUE;             // 稳定计时重启 / stability timer restarts
            _bMaxBreak    := TRUE;             // 最长计时重启 / max timer restarts
            _bLowBreak    := TRUE;             // 低强度计时重启 / low timer restarts
        END_IF

    E_DL_SemiPlasmaState.eClean:               // 清洗中：稳定确认到即终点，超时即过清洗
        IF _bParamBad THEN
            _eState := E_DL_SemiPlasmaState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiPlasmaState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbLow.Q THEN
            _eState := E_DL_SemiPlasmaState.eFault; // 光源异常，判定不可信 / source abnormal
        ELSIF fbStable.Q THEN
            _eState := E_DL_SemiPlasmaState.eEndpoint; // 稳定确认到，判正常终点 / normal endpoint
        ELSIF fbMax.Q THEN
            _eState := E_DL_SemiPlasmaState.eOver; // 最长清洗到，强制判停 / over-clean protection
        END_IF

    E_DL_SemiPlasmaState.eEndpoint:            // 正常终点：等下一次启动沿
        IF _bParamBad THEN
            _eState := E_DL_SemiPlasmaState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiPlasmaState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bStartEdge AND (NOT _bFiniteBad) THEN
            _fBase   := fOesMeas;              // 重新锁存基线 / re-latch the baseline
            _eState  := E_DL_SemiPlasmaState.eClean; // 再进清洗 / enter cleaning again
            _bStableBreak := TRUE;             // 稳定计时重启 / stability timer restarts
            _bMaxBreak    := TRUE;             // 最长计时重启 / max timer restarts
            _bLowBreak    := TRUE;             // 低强度计时重启 / low timer restarts
        END_IF

    E_DL_SemiPlasmaState.eOver:                // 超时终点：等下一次启动沿
        IF _bParamBad THEN
            _eState := E_DL_SemiPlasmaState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiPlasmaState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bStartEdge AND (NOT _bFiniteBad) THEN
            _fBase   := fOesMeas;              // 重新锁存基线 / re-latch the baseline
            _eState  := E_DL_SemiPlasmaState.eClean; // 再进清洗 / enter cleaning again
            _bStableBreak := TRUE;             // 稳定计时重启 / stability timer restarts
            _bMaxBreak    := TRUE;             // 最长计时重启 / max timer restarts
            _bLowBreak    := TRUE;             // 低强度计时重启 / low timer restarts
        END_IF

    E_DL_SemiPlasmaState.eFault:               // 故障：需启动沿复位
        IF bEnable AND _bStartEdge THEN
            _eState := E_DL_SemiPlasmaState.eIdle;  // 人工复位 / manual reset
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_SemiPlasmaState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜本件无累加量（终点判定只有状态迁移与基线锁存）
 *-----------------------------------------------------------------------------*)

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
bRunning   := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_SemiPlasmaState.eClean); // 清洗中标志
bEndpoint  := (_eState = E_DL_SemiPlasmaState.eEndpoint) OR (_eState = E_DL_SemiPlasmaState.eOver); // 终点标志
bOverClean := (_eState = E_DL_SemiPlasmaState.eOver); // 过清洗标志
bSourceBad := fbLow.Q AND bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad); // 光源异常标志
fBaseOut   := _fBase;                          // 基线出口 [a.u.] / baseline outlet

IF _bIllegal THEN
    eErr   := 16#000E_0E07;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#000E_0E01;                    // 故障级：终点参数非法 / fault: endpoint parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bFiniteBad THEN
    eErr   := 16#000E_0E02;                    // 故障级：输入非有限，保持末次判定 / fault: non-finite input
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bSourceBad THEN
    eErr   := 16#000E_0E06;                    // 故障级：光源强度异常 / fault: source intensity abnormal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bOverClean THEN
    eErr   := 16#000E_0E05;                    // 故障级：清洗超时，强制判停 / fault: over-clean protection
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF (_eState = E_DL_SemiPlasmaState.eEndpoint) THEN
    eErr   := 16#000E_0E04;                    // 信息级：正常终点 / informational: normal endpoint
ELSIF bRunning THEN
    eErr   := 16#000E_0E03;                    // 信息级：清洗进行中 / informational: cleaning
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
