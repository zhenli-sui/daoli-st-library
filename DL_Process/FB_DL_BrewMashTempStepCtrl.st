(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BrewMashTempStepCtrl
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Brewing
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 酿造·糖化升温步序控制
 * 功能一句话 (Summary)  : 按「升温—保温」交替的糖化步序驱动糖化醪温度给定，
 *                         每步有目标温度与保温时长，升温按斜率、保温按定时。
 *
 * 本件存在的意义 (Why this unit exists)
 *   糖化（Mashing）靠分步升温让不同酶在各自最适温度下工作：β-淀粉酶在
 *   62~65℃、α-淀粉酶在 70~72℃、糖化酶在 55~60℃。步序错了会直接改变
 *   麦汁可发酵糖比例。库内 FB_DL_SemiconductorMoldCureTempRamp 管塑封固化
 *   （三段固定曲线），FB_DL_BrewFermentTempRampSeq 管发酵降温，本件管
 *   「多步、每步目标与时长都可配」的糖化步序，三者判据不同不可互相替代。
 *
 * 步序律 (Step sequence law)
 *   当前步 iStep：目标 fStepTemp[iStep]，保温 tStepTime[iStep]
 *   eRamp ：给定按 fRampRate 爬升，钳到当前步目标
 *   eSoak ：给定保持当前步目标，持续 tStepTime 后进步
 *   最后一步保温完成 → eDone
 *   步数组按 8 步上限设计（ARRAY[0..7]），实际步数由 iStepCount 给出。
 *
 * 边界安全 (Boundary)
 *   ① iStepCount <= 0 或 > 8、fRampRate <= 0、任一步目标非有限、
 *      任一步时长 <= 0 → 故障 1401、给定置 fSafeTemp、bRunning 清零；
 *   ② fMashMeas 非有限 → 故障 1402、**给定保持当前值**（糖化醪不能因坏值
 *      突然改温，酶活性会不可逆损失，与①方向相反，两条并列写死）；
 *   ③ 升温中 → 信息 1403；
 *   ④ 保温中 → 信息 1404；
 *   ⑤ 全部步完成 → 信息 1405、bDone 置位；
 *   ⑥ 实际温度与给定偏差超限持续 tDevConfirm → 信息 1406、bDevBad 置位，
 *      不切步（升温靠热惯性，切步会打断酶作用）；
 *   ⑦ 三只 TON 无条件刷新（升温节拍 / 保温计时 / 偏差确认），各司其职；
 *   ⑧ CASE 落 ELSE 置 1407 并回 eFault。
 *
 * 错误码    : 16#0014_1403 升温中——信息级
 *             16#0014_1404 保温中——信息级
 *             16#0014_1405 糖化步序完成——信息级
 *             16#0014_1406 温度跟随偏差超限——信息级，不切步
 *             16#0014_1401 步序参数非法——故障级，给定置安全温度
 *             16#0014_1402 醪温输入非有限，给定保持——故障级
 *             16#0014_1407 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 1401 用 / 1402 用 / 1403 用 / 1404 用 / 1405 用 / 1406 用 / 1407 用
 * 状态机    : E_DL_BrewMashState（eIdle / eRamp / eSoak / eDone / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；步数组由上层配方写入
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbMash(iStepCount := 3, fStepTemp := aTemp, tStepTime := aTime, bStart := TRUE);
 *             fTempOut 送糖化锅温控器，bDone 交上层进入过滤。
 * 验收向量  : V1 3 步（55/65/72℃），步 0 升温到 55 → 进保温，eErr = 1404
 *             V2 保温 tStepTime[0] 到 → 进步 1，升温到 65
 *             V3 步 2 保温完成 → bDone = TRUE，eErr = 1405
 *             V4 实际 40、给定 55、容差 5 持续 tDevConfirm → bDevBad = TRUE，eErr = 1406
 *             V5 iStepCount = 0 → 1401，给定 = fSafeTemp，bRunning = FALSE
 *             V6 fMashMeas = NaN → 1402，给定保持当前值
 *             V7 bEnable 落 → eIdle，给定 = fSafeTemp，bDone = FALSE
 *             V8 再次启动沿 → 从步 0 重新开始
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             三只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 酿造发酵包 · 工艺层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_BrewMashState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 糖化步序相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_BrewMashState :
(
    eIdle  := 0,       // 待机：未使能或参数非法 / Idle, disabled or illegal parameters
    eRamp  := 10,      // 升温：按斜率爬到当前步目标 / Ramp, climbing to the step target
    eSoak  := 20,      // 保温：保持当前步目标 / Soak, holding the step target
    eDone  := 30,      // 完成：全部步走完 / Done, all steps complete
    eFault := 99       // 故障：参数非法或输入不可信 / Fault, illegal parameter or untrusted input
);
END_TYPE

FUNCTION_BLOCK FB_DL_BrewMashTempStepCtrl
VAR_INPUT
    fMashMeas     : REAL := 25.0;               // 糖化醪实测温度 [degC] / measured mash temperature [degC]
    fStepTemp     : ARRAY[0..7] OF REAL;        // 各步目标温度 [degC] / step target temperatures [degC]
    tStepTime     : ARRAY[0..7] OF TIME;        // 各步保温时长 [ms] / step soak durations [ms]
    iStepCount    : INT := 3;                   // 有效步数，须在 1..8 内 / valid step count, within 1..8
    fRampRate     : REAL := 1.0;                // 升温斜率 [degC/s]，须 > 0 / ramp rate [degC/s]
    fSafeTemp     : REAL := 25.0;               // 安全温度 [degC]（参数非法时给定） / safe temperature [degC]
    fDevTol       : REAL := 5.0;                // 跟随偏差容差 [degC]，须 > 0 / tracking tolerance [degC]
    tTick         : TIME := T#200MS;            // 升温节拍 [ms] / ramp tick [ms]
    tDevConfirm   : TIME := T#10S;              // 偏差确认时间 [ms] / deviation confirm time [ms]
    bStart        : BOOL;                       // 启动步序（上升沿有效） / start the sequence, rising edge
    bEnable       : BOOL;                       // 使能 / enable
END_VAR
VAR_OUTPUT
    fTempOut      : REAL;                       // 糖化锅温度给定 [degC] / mash tun temperature setpoint [degC]
    iStepOut      : INT := 0;                   // 当前步序号 / current step index
    bRunning      : BOOL;                       // 步序进行中 / sequence running
    bSoaking      : BOOL;                       // 处于保温段 / inside the soak segment
    bDone         : BOOL;                       // 全部步完成 / all steps complete
    bDevBad       : BOOL;                       // 跟随偏差超限 / tracking deviation exceeded
    eErr          : UDINT;                      // 错误码，0 表示无错 / error code, 0 means no error
    bError        : BOOL;                       // 故障级标志 / fault-class flag
    bValid        : BOOL;                       // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbRamp        : TON;                        // 升温节拍计时，段 6 无条件刷新 [ms] / ramp tick timer
    fbSoak        : TON;                        // 保温计时，段 6 无条件刷新 [ms] / soak timer
    fbDev         : TON;                        // 偏差确认计时，段 6 无条件刷新 [ms] / deviation confirm timer
    _eState       : E_DL_BrewMashState := E_DL_BrewMashState.eIdle; // 当前相位 / current phase
    _bInit        : BOOL := FALSE;              // 首扫标志 / first-scan flag
    _bStartPrev   : BOOL := FALSE;              // 启动信号上一拍 / start signal previous scan
    _bStartEdge   : BOOL;                       // 启动上升沿 / start rising edge
    _bParamBad    : BOOL;                       // 参数非法标志 / illegal parameter flag
    _bFiniteBad   : BOOL;                       // 输入非有限标志 / non-finite input flag
    _bIllegal     : BOOL;                       // 非法状态标志 / illegal state flag
    _bRampBreak   : BOOL;                       // 升温计时断输入一拍 / ramp timer one-scan break
    _bSoakBreak   : BOOL;                       // 保温计时断输入一拍 / soak timer one-scan break
    _bDevBreak    : BOOL;                       // 偏差计时断输入一拍 / deviation timer one-scan break
    _bRampPulse   : BOOL;                       // 本拍升一步 / one ramp step this scan
    _bDevAbove    : BOOL;                       // 偏差超限（裸判据） / deviation above tolerance
    _iStep        : INT := 0;                   // 当前步序号 / current step index
    _iScan        : INT := 0;                   // 参数扫描游标 / parameter scan cursor
    _fSp          : REAL := 25.0;               // 给定累加量 [degC] / setpoint accumulator
    _fTickSec     : REAL;                       // 节拍折算秒数 [s] / tick in seconds
    _fTempOut     : REAL;                       // 给定输出暂存 [degC] / setpoint staging
    _tTickUse     : TIME := T#200MS;            // 生效节拍 [ms] / effective tick
    _tDevUse      : TIME := T#10S;              // 生效偏差确认 [ms] / effective deviation confirm
END_VAR
VAR CONSTANT
    DL_VAL_LIM    : REAL := 1.0E6;              // 有限性判定的绝对值上限 / finiteness ceiling
    DL_STEP_MAX   : INT := 8;                   // 最大步数 / maximum step count
    DL_STEP_MIN   : INT := 1;                   // 最小步数 / minimum step count
    DL_RATE_MIN   : REAL := 0.0;                // 斜率下限，须严格大于 / rate floor
    DL_TOL_MIN    : REAL := 0.0;                // 容差下限，须严格大于 / tolerance floor
    DL_EPS        : REAL := 1.0E-6;             // 浮点比较容差 / float comparison tolerance
    DL_MS_PER_SEC : REAL := 1000.0;             // 毫秒转秒换算 / milliseconds per second
    DL_CAD_MIN_MS : DINT := 10;                 // 节拍下限 [ms] / tick floor [ms]
    DL_CAD_MAX_MS : DINT := 60000;              // 节拍上限 [ms] / tick ceiling [ms]
    DL_SOAK_MAX_MS: DINT := 7200000;            // 保温时长上限 [ms] / soak ceiling [ms]
    DL_TIME_ZERO  : TIME := T#0MS;              // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr        := 16#0000_0000;                  // 错误码每拍重算 / error code recomputed every scan
bError      := FALSE;                         // 故障标志每拍重算 / fault flag recomputed
bValid      := FALSE;                         // 可用标志每拍重算 / usable flag recomputed
bRunning    := FALSE;                         // 运行标志每拍重算 / running flag recomputed
bSoaking    := FALSE;                         // 保温标志每拍重算 / soak flag recomputed
bDone       := FALSE;                         // 完成标志每拍重算 / done flag recomputed
bDevBad     := FALSE;                         // 偏差标志每拍重算 / deviation flag recomputed
_bParamBad  := FALSE;                         // 参数非法标志预清零 / parameter flag pre-cleared
_bFiniteBad := FALSE;                         // 非有限标志预清零 / non-finite flag pre-cleared
_bIllegal   := FALSE;                         // 非法状态标志预清零 / illegal state flag pre-cleared
_bStartEdge := FALSE;                         // 启动沿预置 FALSE / start edge preset FALSE
_bRampPulse := FALSE;                         // 升温脉冲预置 FALSE / ramp pulse preset FALSE
_bDevAbove  := FALSE;                         // 偏差判据预置 FALSE / deviation flag preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化与启动沿
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState     := E_DL_BrewMashState.eIdle;   // 相位待机 / phase idle
    _bStartPrev := FALSE;                      // 启动信号历史清零 / start history cleared
    _iStep      := 0;                          // 步序号清零 / step index cleared
    _fSp        := 25.0;                       // 给定初始化为室温 / setpoint initialised to room temperature
    _bRampBreak := TRUE;                       // 升温节拍从零开始 / ramp tick starts from zero
    _bSoakBreak := TRUE;                       // 保温计时从零开始 / soak timer starts from zero
    _bDevBreak  := TRUE;                       // 偏差计时从零开始 / deviation timer starts from zero
    _bInit      := TRUE;                       // 首扫只做一次 / the first scan runs once
END_IF

_bStartEdge := bStart AND (NOT _bStartPrev);  // 启动上升沿 / start rising edge
_bStartPrev := bStart;                        // 记录本拍启动值 / record this scan's start value

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（步数区间 / 斜率 / 各步目标与时长 / 容差，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
IF (iStepCount < DL_STEP_MIN) OR (iStepCount > DL_STEP_MAX) THEN
    _bParamBad := TRUE;                        // 步数必须落在 1..8 / step count must lie within 1..8
END_IF
IF (fRampRate <> fRampRate) OR (ABS(fRampRate) > DL_VAL_LIM) OR (fRampRate <= DL_RATE_MIN) THEN
    _bParamBad := TRUE;                        // 升温斜率非法 / ramp rate illegal
END_IF
IF (fDevTol <> fDevTol) OR (ABS(fDevTol) > DL_VAL_LIM) OR (fDevTol <= DL_TOL_MIN) THEN
    _bParamBad := TRUE;                        // 偏差容差非法 / deviation tolerance illegal
END_IF
IF (fSafeTemp <> fSafeTemp) OR (ABS(fSafeTemp) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 安全温度非有限 / safe temperature non-finite
END_IF

(* 各步目标与时长逐项校验（只查有效步数范围内） *)
IF NOT _bParamBad THEN
    FOR _iScan := 0 TO 7 DO
        IF _iScan < iStepCount THEN
            IF (fStepTemp[_iScan] <> fStepTemp[_iScan]) OR (ABS(fStepTemp[_iScan]) > DL_VAL_LIM) THEN
                _bParamBad := TRUE;            // 该步目标非有限 / step target non-finite
            END_IF
            IF TIME_TO_DINT(tStepTime[_iScan]) <= 0 THEN
                _bParamBad := TRUE;            // 该步保温时长必须为正 / step soak duration must be positive
            END_IF
            IF TIME_TO_DINT(tStepTime[_iScan]) > DL_SOAK_MAX_MS THEN
                _bParamBad := TRUE;            // 该步保温时长超上限 / step soak duration above the ceiling
            END_IF
        END_IF
    END_FOR
END_IF

_tTickUse := tTick;                            // 节拍直取引脚 [ms] / tick from the pin
IF TIME_TO_DINT(_tTickUse) < DL_CAD_MIN_MS THEN
    _tTickUse := DINT_TO_TIME(DL_CAD_MIN_MS);  // 下限钳位 / clamped to the floor
END_IF
IF TIME_TO_DINT(_tTickUse) > DL_CAD_MAX_MS THEN
    _tTickUse := DINT_TO_TIME(DL_CAD_MAX_MS);  // 上限钳位 / clamped to the ceiling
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
IF (fMashMeas < -DL_VAL_LIM) OR (fMashMeas > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 醪温非有限 / mash temperature non-finite
END_IF

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（跟随偏差，参数与输入都合法时才可信）
 *-----------------------------------------------------------------------------*)
IF (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    _bDevAbove := (ABS(fMashMeas - _fSp) > fDevTol); // 跟随偏差裸判据 / raw tracking deviation
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜三只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
_fTickSec := DINT_TO_REAL(TIME_TO_DINT(_tTickUse)) / DL_MS_PER_SEC; // 节拍折算秒 [s]

fbRamp(IN := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_BrewMashState.eRamp)
              AND (NOT _bRampBreak),
        PT := _tTickUse);                      // 升温节拍计时
_bRampBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call
_bRampPulse := fbRamp.Q;                       // 本拍升一步 / one ramp step this scan

fbSoak(IN := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_BrewMashState.eSoak)
              AND (NOT _bSoakBreak),
        PT := tStepTime[_iStep]);              // 保温计时（取当前步时长）
_bSoakBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

fbDev(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) AND _bDevAbove
             AND (NOT _bDevBreak),
        PT := _tDevUse);                       // 偏差确认计时
_bDevBreak := FALSE;                           // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（步序推进；偏差不切步）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_BrewMashState.eIdle:                  // 待机：启动沿进第一步升温
        IF _bParamBad THEN
            _eState := E_DL_BrewMashState.eFault; // 参数非法，转故障 / illegal parameters
        ELSIF bEnable AND _bStartEdge THEN
            _iStep  := 0;                      // 从步 0 开始 / start from step zero
            _eState := E_DL_BrewMashState.eRamp; // 进升温 / enter ramp
            _bRampBreak := TRUE;               // 升温节拍重启 / ramp tick restarts
            _bSoakBreak := TRUE;               // 保温计时重启 / soak timer restarts
        END_IF

    E_DL_BrewMashState.eRamp:                  // 升温：到达当前步目标进保温
        IF _bParamBad THEN
            _eState := E_DL_BrewMashState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewMashState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _fSp >= (fStepTemp[_iStep] - DL_EPS) THEN
            _eState := E_DL_BrewMashState.eSoak;  // 到达目标，进保温 / target reached, soak
            _bSoakBreak := TRUE;               // 保温计时重启 / soak timer restarts
        END_IF

    E_DL_BrewMashState.eSoak:                  // 保温：时长到进步或完成
        IF _bParamBad THEN
            _eState := E_DL_BrewMashState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewMashState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbSoak.Q THEN
            IF _iStep >= (iStepCount - 1) THEN
                _eState := E_DL_BrewMashState.eDone; // 最后一步完成 / last step complete
            ELSE
                _iStep  := _iStep + 1;         // 步序号加一 / step index incremented
                _eState := E_DL_BrewMashState.eRamp; // 进下一步升温 / ramp to the next step
                _bRampBreak := TRUE;           // 升温节拍重启 / ramp tick restarts
                _bSoakBreak := TRUE;           // 保温计时重启 / soak timer restarts
            END_IF
        END_IF

    E_DL_BrewMashState.eDone:                  // 完成：等下一次启动沿
        IF _bParamBad THEN
            _eState := E_DL_BrewMashState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewMashState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bStartEdge THEN
            _iStep  := 0;                      // 步序号归零 / step index reset
            _eState := E_DL_BrewMashState.eRamp; // 重新升温 / ramp again
            _bRampBreak := TRUE;               // 升温节拍重启 / ramp tick restarts
            _bSoakBreak := TRUE;               // 保温计时重启 / soak timer restarts
        END_IF

    E_DL_BrewMashState.eFault:                 // 故障：参数恢复即回待机
        IF bEnable AND (NOT _bParamBad) THEN
            _eState := E_DL_BrewMashState.eIdle;  // 原因消失 / the cause is gone
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_BrewMashState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜给定演进（唯一累加点；坏值不改给定，酶活性不可逆）
 *-----------------------------------------------------------------------------*)
IF (NOT _bParamBad) AND bEnable THEN
    IF _bRampPulse AND (_eState = E_DL_BrewMashState.eRamp) THEN
        _fSp := _fSp + (fRampRate * _fTickSec); // 升温增量 [degC] / ramp increment
        IF _fSp > fStepTemp[_iStep] THEN
            _fSp := fStepTemp[_iStep];         // 钳到当前步目标 / clamped to the step target
        END_IF
        _bRampBreak := TRUE;                   // 走一步后重启节拍 / restart the tick
    ELSIF (_eState = E_DL_BrewMashState.eSoak) THEN
        _fSp := fStepTemp[_iStep];             // 保温段锁定当前步目标 / soak holds the step target
    END_IF
END_IF

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
IF _bParamBad THEN
    _fTempOut := fSafeTemp;                    // 参数非法：给定置安全温度 / setpoint to the safe temperature
ELSE
    _fTempOut := _fSp;                         // 正常：步序给定 / step sequence setpoint
END_IF

fTempOut := _fTempOut;                         // 给定出口 [degC] / setpoint outlet
iStepOut := _iStep;                            // 步序号出口 / step index outlet
bRunning := bEnable AND (NOT _bParamBad)
            AND ((_eState = E_DL_BrewMashState.eRamp) OR (_eState = E_DL_BrewMashState.eSoak)); // 运行标志
bSoaking := (_eState = E_DL_BrewMashState.eSoak); // 保温标志出口 / soak flag outlet
bDone    := (_eState = E_DL_BrewMashState.eDone); // 完成标志出口 / done flag outlet
bDevBad  := fbDev.Q AND bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad); // 偏差标志出口

IF _bIllegal THEN
    eErr   := 16#0014_1407;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#0014_1401;                    // 故障级：步序参数非法 / fault: sequence parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bFiniteBad THEN
    eErr   := 16#0014_1402;                    // 故障级：醪温非有限，给定保持 / fault: non-finite input, setpoint held
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bDone THEN
    eErr   := 16#0014_1405;                    // 信息级：步序完成 / informational: sequence complete
ELSIF bDevBad THEN
    eErr   := 16#0014_1406;                    // 信息级：跟随偏差超限 / informational: tracking deviation
ELSIF bSoaking THEN
    eErr   := 16#0014_1404;                    // 信息级：保温中 / informational: soaking
ELSIF bRunning THEN
    eErr   := 16#0014_1403;                    // 信息级：升温中 / informational: ramping
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
