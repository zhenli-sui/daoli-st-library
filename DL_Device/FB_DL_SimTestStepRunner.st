(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimTestStepRunner
 * 类型 (Type)           : FB（有状态，需每周期调用）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真·判定与激励
 * 功能 (Function)       :
 *   按"步骤停留时间表"推进的仿真/测试序列驱动器：每步停留给定毫秒数，走完全部
 *   步骤置完成；可随时中止。用于虚拟产线节拍回放与设备上电自检序列的时序激励。
 *   ① 停留时间用"时标差 + 余量结转"累计，而不是每周期加一个扫描周期：后者在任务
 *      超载、周期抖动时会系统性偏短，回放节拍越跑越对不上；
 *   ② 一次调用允许多次步进：停留时间短于扫描周期的步骤（20 ms 步在 50 ms 任务里）
 *      若每周期只进一步，序列总时长会被拉长成 N 倍；nGuard 兜住"停留时间全 0"；
 *   ③ 完成后 nCurStep 停在 nStepCount 不变、不回到 1，避免上位把"完成"误读成"重跑"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 顺序功能图（SFC）
 *                         步活动时间语义，与 ISA-88 批控制配方阶段（Phase）的
 *                         停留时间参数化做法
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；TIME 运算
 * 接口约定 (Contract)   : 1 ≤ nStepCount ≤ 16；各步停留毫秒 ≥0；tNow 单调递增
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bStart     : BOOL ｜ 上升沿启动（运行中忽略）
// [IN ] bAbort     : BOOL ｜ 中止（保持到 bStart 再次上升）
// [IN ] tNow       : TIME ｜ 当前时标（调用方提供）
// [IN ] nStepCount : INT  ｜ 步骤数 1..16
// [IN ] anDwellMs  : ARRAY[1..16] OF INT ｜ 各步停留毫秒
// [OUT] bRunning   : BOOL ｜ 运行中
// [OUT] bDone      : BOOL ｜ 已走完全部步骤
// [OUT] bAborted   : BOOL ｜ 已中止
// [OUT] nCurStep   : INT  ｜ 当前步号（1 基；完成时 = nStepCount）
// [OUT] rStepMs    : REAL ｜ 当前步已停留毫秒
// 计算口径 / formula: elapsed = (tNow - tMark)*1000 + carry；elapsed ≥ dwell 则步进并结转余量
// 调用示例 / usage:
//   fbRunner(bStart := bRun, bAbort := bStop, tNow := tSimNow,
//            nStepCount := 4, anDwellMs := aDwell);   // aDwell = 500/200/1000/300
//   IF fbRunner.bDone THEN bCycleEnd := TRUE; END_IF;
// 扫描周期 / scan:  每周期调用；停留时间取自时标差，任务周期抖动不影响总时长
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimTestStepRunner
VAR_INPUT
    bStart     : BOOL;
    bAbort     : BOOL;
    tNow       : TIME;
    nStepCount : INT;
    anDwellMs  : ARRAY[1..16] OF INT;
END_VAR
VAR_OUTPUT
    bRunning   : BOOL;
    bDone      : BOOL;
    bAborted   : BOOL;
    nCurStep   : INT;
    rStepMs    : REAL;
END_VAR
VAR
    bStartPrev : BOOL;
    tMark      : TIME;
    tDiff      : TIME;
    rElapsed   : REAL;    // 本步已停留（含结转）/ accumulated ms
    rCarry     : REAL;    // 上周期结转余量 / carry-over
    rDwell     : REAL;    // 当前步停留 / current dwell
    nGuard     : INT;
    bParamOk   : BOOL;
    i          : INT;
END_VAR
VAR CONSTANT
    DL_STEP_MAX : INT := 16;
END_VAR

// 段 1｜参数校验：步骤数与**每一步**的停留时间都要查（只查首步是漏检）
bParamOk := (nStepCount >= 1) AND (nStepCount <= DL_STEP_MAX);
IF bParamOk THEN
    FOR i := 1 TO nStepCount DO
        IF anDwellMs[i] < 0 THEN
            bParamOk := FALSE;
        END_IF;
    END_FOR;
END_IF;

IF NOT bParamOk THEN
    bRunning := FALSE;
    bDone := FALSE;
    nCurStep := 0;
    rStepMs := 0.0;
    bStartPrev := bStart;
    RETURN;
END_IF;

// 段 2｜启动边沿：清全部运行态
IF bStart AND NOT bStartPrev AND NOT bRunning THEN
    bRunning := TRUE;
    bDone := FALSE;
    bAborted := FALSE;
    nCurStep := 1;
    tMark := tNow;
    rCarry := 0.0;
    rStepMs := 0.0;
END_IF;
bStartPrev := bStart;

// 段 3｜中止优先于推进
IF bAbort AND bRunning THEN
    bRunning := FALSE;
    bAborted := TRUE;
END_IF;

// 段 4｜推进：时标差 + 结转，一次调用可跨多步
IF bRunning THEN
    tDiff := tNow - tMark;
    rElapsed := TIME_TO_REAL(tDiff) * 1000.0 + rCarry;
    tMark := tNow;
    rCarry := 0.0;
    nGuard := 0;
    WHILE bRunning AND (nGuard < DL_STEP_MAX) DO
        rDwell := INT_TO_REAL(anDwellMs[nCurStep]);
        IF rElapsed < rDwell THEN
            EXIT;
        END_IF;
        rElapsed := rElapsed - rDwell;
        nGuard := nGuard + 1;
        IF nCurStep >= nStepCount THEN
            bRunning := FALSE;
            bDone := TRUE;
            rStepMs := 0.0;
        ELSE
            nCurStep := nCurStep + 1;
        END_IF;
    END_WHILE;
    IF bRunning THEN
        rStepMs := rElapsed;
        rCarry := rElapsed;    // 未满一步的余量结转到下周期
    END_IF;
END_IF;
END_FUNCTION_BLOCK
