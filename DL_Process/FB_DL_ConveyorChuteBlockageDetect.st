(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ConveyorChuteBlockageDetect
 * 类型 (Type)           : FB（矿山：溜槽堵塞检出，电流与料流联合判据）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山选矿输送
 * 功能 (Function)       : 溜槽堵了而皮带还在转，是最典型的"越堵越送"事故：上游
 *                         一直供料，溜槽溢料堆到皮带、堆到通行平台。判据不能只看
 *                         "下游没料"（下游设备停机也会没料），也不能只看电流
 *                         （堵料初期电流反而下降）。本件用三条件联合：皮带在转、
 *                         电机电流处于正常或偏高区间（排除停机与空载）、下游料流
 *                         持续为零；三者同时成立并超过确认时间才判堵。堵料确认后
 *                         锁存，要求人工清料复位——自动复位会在料还堆着时重新启动。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据溜槽堵塞（chute blockage）
 *                         的电流—料流联合判别特征与"堵料须人工复位"的安全要求
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : rCurrentPct 为相对额定电流的百分比；rDownstreamFlow
 *                         单位任意，>rFlowEps 视为有料。bBlocked 锁存需 bReset。
 *                         bHighCurrent 单独输出，表示已进入"电机堵转/过载"阶段。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable        : BOOL ｜ 使能
// [IN   ] bBeltRunning   : BOOL ｜ 皮带运行反馈
// [IN   ] rCurrentPct    : REAL ｜ 电机电流占额定（%）
// [IN   ] rCurrentMinPct : REAL ｜ 有载下限（%，低于此视为空载）
// [IN   ] rCurrentHighPct : REAL｜ 过载告警（%，如 105）
// [IN   ] rDownstreamFlow : REAL｜ 下游料流（任意单位）
// [IN   ] rFlowEps       : REAL ｜ 有料门槛
// [IN   ] nConfirmMs     : INT  ｜ 堵塞确认时间（ms）
// [IN   ] nCycleMs       : INT  ｜ 任务周期（ms）
// [IN   ] bReset         : BOOL ｜ 人工复位
// [OUT  ] bBlocked       : BOOL ｜ 溜槽堵塞（锁存）
// [OUT  ] bBlockedRaw    : BOOL ｜ 即时判据
// [OUT  ] nBlockMs       : DINT ｜ 已持续堵塞毫秒
// [OUT  ] nBlockCount    : DINT ｜ 累计堵塞次数
// [OUT  ] bHighCurrent   : BOOL ｜ 电流过载
// [OUT  ] nConditionMask : INT  ｜ 条件位：1 运行 2 有载 4 无料流
// 调用示例 / usage:
//   fbCh(bEnable := TRUE, bBeltRunning := bRun, rCurrentPct := rCur,
//        rCurrentMinPct := 25.0, rCurrentHighPct := 105.0,
//        rDownstreamFlow := rFlow, rFlowEps := 0.5, nConfirmMs := 8000,
//        nCycleMs := 200, bReset := bClearAck);
//   IF fbCh.bBlocked THEN bStopUpstream := TRUE; END_IF
// 扫描周期 / scan:   200 ms 调用；确认时间按周期累加
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 比较，跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_ConveyorChuteBlockageDetect
VAR_INPUT
    bEnable         : BOOL;
    bBeltRunning    : BOOL;
    rCurrentPct     : REAL;
    rCurrentMinPct  : REAL := 25.0;
    rCurrentHighPct : REAL := 105.0;
    rDownstreamFlow : REAL;
    rFlowEps        : REAL := 0.5;
    nConfirmMs      : INT := 8000;
    nCycleMs        : INT := 200;
    bReset          : BOOL;
END_VAR
VAR_OUTPUT
    bBlocked       : BOOL;
    bBlockedRaw    : BOOL;
    nBlockMs       : DINT;
    nBlockCount    : DINT;
    bHighCurrent   : BOOL;
    nConditionMask : INT;
END_VAR
VAR
    bPrevBlocked : BOOL;
    nMask        : INT;
END_VAR

bBlockedRaw := FALSE;
nConditionMask := 0;

IF bReset THEN
    bBlocked := FALSE;
    nBlockMs := 0;
END_IF
IF (NOT bEnable) OR (nCycleMs < 1) THEN
    RETURN;
END_IF

nMask := 0;
IF bBeltRunning THEN
    nMask := nMask OR 1;
END_IF
// 有载：电流高于空载下限，说明皮带上有料在走（不是空转）
IF rCurrentPct >= rCurrentMinPct THEN
    nMask := nMask OR 2;
END_IF
// 下游无料：料没过去
IF rDownstreamFlow <= rFlowEps THEN
    nMask := nMask OR 4;
END_IF
nConditionMask := nMask;

bHighCurrent := rCurrentPct >= rCurrentHighPct;

// 三条件齐备才是堵塞；缺一条都不判（下游停机、空载、正常输送都会被排除）
IF nMask = 7 THEN
    bBlockedRaw := TRUE;
    nBlockMs := nBlockMs + nCycleMs;
    IF nBlockMs >= nConfirmMs THEN
        bBlocked := TRUE;
        IF NOT bPrevBlocked THEN
            nBlockCount := nBlockCount + 1;
        END_IF
    END_IF
ELSE
    nBlockMs := 0;
    // 已锁存的堵塞不因条件消失而自动解除
END_IF

bPrevBlocked := bBlocked;

END_FUNCTION_BLOCK
