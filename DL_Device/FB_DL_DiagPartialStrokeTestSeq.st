(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DiagPartialStrokeTestSeq
 * 类型 (Type)           : FB（状态机 + 定时器，跨周期保持）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（安全阀部分行程测试 PST）
 * 功能 (Function)       :
 *   紧急切断阀部分行程测试（PST）时序：给一个小行程指令（如 10%）→ 等阀动 → 读行程
 *   → 保持 → 回位 → 判定「阀真的动了、动得够、回得来」。
 *   PST 的意义是在不停车的前提下证明切断阀没卡死；判据必须三段都过，
 *   只判「行程变了」是不够的——卡涩的阀会动一点点就停，回位也可能不到位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-2 表 A.14（部分行程测试
 *                         对 PFD 的贡献与诊断覆盖率）、IEC 61511-1 第 16 章（SIS 阀门
 *                         定期测试）、API 598 / ANSI/ISA-75.05.01（阀门行程与泄漏等级）；
 *                         时序与判据自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用 TON
 * 接口约定 (Contract)   : 行程与阀位均按 0~100 的百分数给（同一口径）；
 *                         bTripOnFail = TRUE 时测试失败要交出去闭锁（由外部决定是否联锁）；
 *                         测试期间 bInTest=TRUE，上位机应屏蔽该阀的常规偏差报警
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 状态码 / states:
//   0 空闲 ｜ 10 下发 PST 指令 ｜ 20 等阀到位 ｜ 30 保持观察 ｜ 40 回位等待 ｜ 50 通过 ｜ 90 失败
// 判据（三段全过才算 PASS）:
//   ① 到位：|rPosFb - rCmdTarget| <= rPosTol 且 到位时间 <= tTravel
//   ② 有效：实际行程 >= rMinTravel（卡涩阀往往动 1~2% 就停）
//   ③ 回位：回位后 |rPosFb - rPosClosed| <= rPosTol 且 时间 <= tReturn
// 调用示例 / usage:
//   fbPst(bStart := bMonthlyPst, rPosFb := rValvePos, rPosClosed := 0.0,
//         rCmdTarget := 10.0, rPosTol := 1.5, rMinTravel := 6.0,
//         tTravel := T#20s, tHold := T#5s, tReturn := T#20s);
//   IF fbPst.bPass THEN 记录PST通过; END_IF;
// 扫描周期 / 100 ms（阀门动作秒级；100 ms 足够判到位，且不会把抖动当到位）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST + TON
// 测试状态 / test: 待执行（仅过静态编译闸；时序须在真实执行机构上核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DiagPartialStrokeTestSeq
VAR_INPUT
    bStart      : BOOL;    // 上升沿启动一次 PST
    bAbort      : BOOL;    // 中止（联锁或人工）
    rPosFb      : REAL;    // 阀位反馈 [%]
    rPosClosed  : REAL;    // 全关位对应读数 [%]（阀门可能不是 0）
    rCmdTarget  : REAL;    // PST 目标行程 [%]，相对全关位
    rPosTol     : REAL;    // 到位容差 [%]
    rMinTravel  : REAL;    // 最小有效行程 [%]
    tTravel     : TIME;    // 到位允许时间
    tHold       : TIME;    // 保持观察时间
    tReturn     : TIME;    // 回位允许时间
END_VAR
VAR_OUTPUT
    bCmdActive  : BOOL;    // TRUE = 正在下发 PST 指令（驱动阀到目标位）
    rCmdPct     : REAL;    // 当前指令阀位 [%]（未测试时等于 rPosClosed）
    nState      : INT;
    bInTest     : BOOL;    // TRUE = 测试进行中
    bPass       : BOOL;    // TRUE = 本次测试通过（保持到下次启动）
    bFail       : BOOL;    // TRUE = 本次测试失败（保持到下次启动）
    nFailCode   : INT;     // 0 无 ｜ 1 未到位 ｜ 2 行程不足 ｜ 3 未回位 ｜ 4 中止
    rTravelPct  : REAL;    // 实测行程 [%]
END_VAR
VAR
    tonStep   : TON;
    bPrevStart: BOOL;
    rCmdAbs   : REAL;      // 目标绝对阀位 = 全关位 + 行程
    bTripOnFail : BOOL;
END_VAR

// 段 1｜启动（上升沿）与中止
IF bAbort AND (nState <> 0) THEN
    bCmdActive := FALSE;
    bInTest := FALSE;
    bFail := TRUE;
    nFailCode := 4;
    nState := 90;
    rCmdPct := rPosClosed;
    tonStep(IN := FALSE, PT := tTravel);
END_IF;

IF bStart AND (NOT bPrevStart) AND (nState = 0) THEN
    bPass := FALSE;
    bFail := FALSE;
    nFailCode := 0;
    rTravelPct := 0.0;
    bInTest := TRUE;
    nState := 10;
    tonStep(IN := TRUE, PT := tTravel);
END_IF;
bPrevStart := bStart;

rCmdAbs := rPosClosed + rCmdTarget;

CASE nState OF
0:  // 空闲
    bCmdActive := FALSE;
    bInTest := FALSE;
    rCmdPct := rPosClosed;
    tonStep(IN := FALSE, PT := tTravel);

10: // 下发指令
    bCmdActive := TRUE;
    rCmdPct := rCmdAbs;
    tonStep(IN := TRUE, PT := tTravel);
    nState := 20;

20: // 等到位
    bCmdActive := TRUE;
    rCmdPct := rCmdAbs;
    tonStep(IN := TRUE, PT := tTravel);
    IF ABS(rPosFb - rCmdAbs) <= rPosTol THEN
        rTravelPct := ABS(rPosFb - rPosClosed);
        tonStep(IN := FALSE, PT := tTravel);
        nState := 30;
        tonStep(IN := TRUE, PT := tHold);
    ELSIF tonStep.Q THEN
        rTravelPct := ABS(rPosFb - rPosClosed);
        bCmdActive := FALSE;
        bFail := TRUE;
        nFailCode := 1;
        bInTest := FALSE;
        rCmdPct := rPosClosed;
        nState := 90;
    END_IF;

30: // 保持观察（此时补判行程有效性）
    bCmdActive := TRUE;
    rCmdPct := rCmdAbs;
    tonStep(IN := TRUE, PT := tHold);
    IF rTravelPct < rMinTravel THEN
        bCmdActive := FALSE;
        bFail := TRUE;
        nFailCode := 2;
        bInTest := FALSE;
        rCmdPct := rPosClosed;
        nState := 90;
    ELSIF tonStep.Q THEN
        bCmdActive := FALSE;
        rCmdPct := rPosClosed;
        tonStep(IN := FALSE, PT := tHold);
        nState := 40;
        tonStep(IN := TRUE, PT := tReturn);
    END_IF;

40: // 回位等待
    bCmdActive := FALSE;
    rCmdPct := rPosClosed;
    tonStep(IN := TRUE, PT := tReturn);
    IF ABS(rPosFb - rPosClosed) <= rPosTol THEN
        bPass := TRUE;
        bInTest := FALSE;
        nFailCode := 0;
        nState := 50;
        tonStep(IN := FALSE, PT := tReturn);
    ELSIF tonStep.Q THEN
        bFail := TRUE;
        bInTest := FALSE;
        nFailCode := 3;
        nState := 90;
    END_IF;

50: // 通过保持
    bCmdActive := FALSE;
    rCmdPct := rPosClosed;

90: // 失败保持
    bCmdActive := FALSE;
    rCmdPct := rPosClosed;

ELSE
    nState := 0;
END_CASE;

bTripOnFail := bFail;
END_FUNCTION_BLOCK
