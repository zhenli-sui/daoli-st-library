(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BusTimeoutInjectSim
 * 类型 (Type)           : FB（仿真：现场总线整段静默注入）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·通信对端
 * 功能 (Function)       : 制造"总线上一个字节都没有"的整段静默，用于验证上层
 *                         的通信看门狗、数据陈旧判定与故障安全动作。与心跳中断
 *                         的区别：本件是物理层全静默（链路断、终端电阻掉、电源丢），
 *                         对端连"我还活着"都发不出来；周期性与一次性两种模式可配。
 *                         起始延迟 nStartDelayMs 用于让被测逻辑先进入稳态，避免
 *                         一上电就断导致所有用例都在初始化分支里打转。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Profibus/Modbus RTU 现场
 *                         断线失效模式与通信看门狗整定经验独立实现；未复制源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : bBusDown=TRUE 期间调用方必须停止发送并标记数据无效；
 *                         bEdgeDown 在进入静默的那一个周期置位，用于触发一次性动作
 *                         （如锁存首出故障），不要用 bBusDown 电平反复触发。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable       : BOOL ｜ 使能注入
// [IN   ] bOneShot      : BOOL ｜ TRUE=只断一次；FALSE=按周期反复断
// [IN   ] nCycleMs      : INT  ｜ 任务周期（ms）
// [IN   ] nStartDelayMs : INT  ｜ 首次静默前的正常时长（ms）
// [IN   ] nPeriodMs     : INT  ｜ 反复模式的周期（ms，须大于 nOutageMs）
// [IN   ] nOutageMs     : INT  ｜ 单次静默时长（ms）
// [OUT  ] bBusDown      : BOOL ｜ 总线静默中
// [OUT  ] bEdgeDown     : BOOL ｜ 进入静默的边沿（单周期）
// [OUT  ] bEdgeUp       : BOOL ｜ 恢复的边沿（单周期）
// [OUT  ] nOutageCount  : DINT ｜ 已注入静默次数
// [OUT  ] nDownMs       : DINT ｜ 本次静默已持续毫秒
// [OUT  ] nUpMs         : DINT ｜ 距上次静默结束的正常毫秒
// [OUT  ] bConfigOk     : BOOL ｜ 参数自洽（周期 > 静默时长）
// 调用示例 / usage:
//   fbBus(bEnable := TRUE, bOneShot := FALSE, nCycleMs := 20,
//         nStartDelayMs := 2000, nPeriodMs := 30000, nOutageMs := 3000);
//   IF fbBus.bEdgeDown THEN fbWatchdog(bComOk := FALSE); END_IF
// 扫描周期 / scan:   每周期调用；计时按 nCycleMs 累加，不读系统时钟
// 运行环境 / env:   IEC 61131-3 标准 ST，CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_BusTimeoutInjectSim
VAR_INPUT
    bEnable       : BOOL;
    bOneShot      : BOOL := FALSE;
    nCycleMs      : INT := 20;
    nStartDelayMs : INT := 2000;
    nPeriodMs     : INT := 30000;
    nOutageMs     : INT := 3000;
END_VAR
VAR_OUTPUT
    bBusDown     : BOOL;
    bEdgeDown    : BOOL;
    bEdgeUp      : BOOL;
    nOutageCount : DINT;
    nDownMs      : DINT;
    nUpMs        : DINT;
    bConfigOk    : BOOL;
END_VAR
VAR
    nPhase   : INT;      // 0 正常 1 静默
    nTimerMs : DINT;
    bPrevDown : BOOL;
    bDone    : BOOL;
END_VAR

bEdgeDown := FALSE;
bEdgeUp := FALSE;
bConfigOk := (nCycleMs > 0) AND (nOutageMs > 0) AND (nOutageMs < nPeriodMs);
IF (nCycleMs < 1) OR (nOutageMs < 1) THEN
    bBusDown := FALSE;
    RETURN;
END_IF

IF NOT bEnable THEN
    bBusDown := FALSE;
    bPrevDown := FALSE;
    nTimerMs := 0;
    RETURN;
END_IF

nTimerMs := nTimerMs + nCycleMs;

CASE nPhase OF
0:  // 正常段
    bBusDown := FALSE;
    IF bOneShot AND bDone THEN
        bBusDown := FALSE;
    ELSIF NOT bOneShot THEN
        IF nTimerMs >= nPeriodMs THEN
            nPhase := 1;
            nTimerMs := 0;
            nOutageCount := nOutageCount + 1;
        END_IF
    ELSE
        // 一次性模式：只在启动延迟后断一次
        IF nTimerMs >= nStartDelayMs THEN
            nPhase := 1;
            nTimerMs := 0;
            nOutageCount := nOutageCount + 1;
        END_IF
    END_IF

1:  // 静默段
    bBusDown := TRUE;
    nDownMs := nTimerMs;
    IF nTimerMs >= nOutageMs THEN
        nPhase := 0;
        nTimerMs := 0;
        nDownMs := 0;
        bDone := TRUE;
        IF bOneShot THEN
            // 一次性模式断完即永久恢复
            bDone := TRUE;
        END_IF
    END_IF

ELSE
    nPhase := 0;
END_CASE

// 边沿生成：只在上/下跳的那个周期置位
IF bBusDown AND NOT bPrevDown THEN
    bEdgeDown := TRUE;
ELSIF (NOT bBusDown) AND bPrevDown THEN
    bEdgeUp := TRUE;
    nUpMs := 0;
END_IF
IF NOT bBusDown THEN
    nUpMs := nUpMs + nCycleMs;
END_IF
bPrevDown := bBusDown;

END_FUNCTION_BLOCK
