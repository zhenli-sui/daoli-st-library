(*==============================================================================
 * 组件名称 (Component)  : FC_DL_QuayCraneLandingWindow
 * 类型 (Type)           : FC（港口：岸桥落箱窗口判定，摆角/角速度/对位三条件）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头
 * 功能 (Function)       : 岸桥落箱不是"到位就落"，要等吊重摆幅收敛到可接受范围，
 *                         否则箱角撞舱口围板或砸到已装箱，一次事故停机半天。
 *                         现场判据不能只看摆角：摆角小时角速度可能仍很大（正在过零
 *                         点），此时落箱同样会摆。本件同时看三项——摆角、角速度、
 *                         小车与箱位对位偏差，三者全部进入各自的限值才开窗，并输出
 *                         余量百分比与"卡在哪一项"的位图，供司机屏提示"再等 1 秒"。
 *                         与既有防摇控制件的差异点：本件不做控制，只做**可落箱判据**，
 *                         属安全联锁的输入侧，不参与速度给定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据岸边集装箱起重机安全规程中
 *                         吊重摆动限值与落箱对位要求、单摆过零判据独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 三项限值必须为正；任一项超限即关窗。bWindowOpen 只表示
 *                         "几何条件满足"，实际落箱许可还须串入舱内有人、旋锁状态等
 *                         其他联锁，本件不替代安全回路（不得用于替代硬联锁）。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSwayDeg      : REAL ｜ 吊重摆角（度，绝对值）
// [IN   ] rSwayRateDegS : REAL ｜ 摆角角速度（度/秒，绝对值）
// [IN   ] rMisalignMm  : REAL ｜ 小车/吊具与目标箱位偏差（mm，绝对值）
// [IN   ] rSwayMaxDeg  : REAL ｜ 允许摆角（度），建议 1.5
// [IN   ] rRateMaxDegS : REAL ｜ 允许角速度（度/秒），建议 2.0
// [IN   ] rMisalignMaxMm : REAL ｜ 允许对位偏差（mm），建议 50.0
// [OUT  ] bWindowOpen  : BOOL ｜ 落箱窗口打开（几何条件满足）
// [OUT  ] nBlockMask   : INT   ｜ 阻塞项位图：bit0 摆角 bit1 角速度 bit2 对位
// [OUT  ] rMarginPct   : REAL ｜ 最小余量（%，0 表示贴限，负值即超限）
// [OUT  ] bValid       : BOOL ｜ 参数合法
// 调用示例 / usage: nRc := FC_DL_QuayCraneLandingWindow(rSwayDeg := rSway,
//     rSwayRateDegS := rRate, rMisalignMm := rMis, rSwayMaxDeg := 1.5,
//     rRateMaxDegS := 2.0, rMisalignMaxMm := 50.0, bWindowOpen => bWin,
//     nBlockMask => nMask, rMarginPct => rMar, bValid => bOk);
//   IF bOk AND bWin THEN 允许落箱指示灯亮 ELSE 显示"等待稳定" END_IF
//   IF (nMask AND 2) <> 0 THEN 提示"正在摆动，等过零点" END_IF
// 扫描周期 / scan:   纯函数；随控制周期调用（20~100ms），无循环
// 运行环境 / env:   IEC 61131-3 标准 ST；实数比较与除法，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_QuayCraneLandingWindow : INT
VAR_INPUT
    rSwayDeg        : REAL;
    rSwayRateDegS   : REAL;
    rMisalignMm     : REAL;
    rSwayMaxDeg     : REAL;
    rRateMaxDegS    : REAL;
    rMisalignMaxMm  : REAL;
END_VAR
VAR_OUTPUT
    bWindowOpen : BOOL;
    nBlockMask  : INT;
    rMarginPct  : REAL;
    bValid      : BOOL;
END_VAR
VAR
    rMSway : REAL;
    rMRate : REAL;
    rMPos  : REAL;
END_VAR

FC_DL_QuayCraneLandingWindow := 0;
bWindowOpen := FALSE;
nBlockMask := 0;
rMarginPct := -100.0;
bValid := FALSE;

IF (rSwayMaxDeg <= 0.0) OR (rRateMaxDegS <= 0.0) OR (rMisalignMaxMm <= 0.0) THEN
    FC_DL_QuayCraneLandingWindow := 1;
    RETURN;
END_IF
bValid := TRUE;

(* 1) 三项余量（%）：1 表示贴限，0 表示远离限值 *)
rMSway := 1.0 - ABS(rSwayDeg) / rSwayMaxDeg;
rMRate := 1.0 - ABS(rSwayRateDegS) / rRateMaxDegS;
rMPos := 1.0 - ABS(rMisalignMm) / rMisalignMaxMm;

(* 2) 阻塞位图 *)
IF rMSway <= 0.0 THEN
    nBlockMask := nBlockMask OR 1;
END_IF
IF rMRate <= 0.0 THEN
    nBlockMask := nBlockMask OR 2;
END_IF
IF rMPos <= 0.0 THEN
    nBlockMask := nBlockMask OR 4;
END_IF

(* 3) 最小余量：取三者最小，便于司机屏显示"还差多少" *)
rMarginPct := rMSway * 100.0;
IF rMRate < rMSway THEN
    rMarginPct := rMRate * 100.0;
END_IF
IF (rMPos < rMSway) AND (rMPos < rMRate) THEN
    rMarginPct := rMPos * 100.0;
END_IF

bWindowOpen := (nBlockMask = 0);

END_FUNCTION
