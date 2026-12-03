(*==============================================================================
 * 组件名称 (Component)  : FB_DL_HeartbeatOutageSim
 * 类型 (Type)           : FB（仿真：应用层心跳中断，链路仍在）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·通信对端
 * 功能 (Function)       : 模拟"线还通、对端不吭声"的场景：心跳报文停止，但链路
 *                         本身可收发。这类故障最容易被漏判——通信计数一直在涨
 *                         （因为本地还在发），只有"对端心跳超时"能暴露它。
 *                         本件按周期窗口制造心跳空白，并在恢复后给出"数据陈旧"
 *                         余量时间，让上层有机会先标脏再清脏，而不是瞬间从故障
 *                         跳回正常（真实对端重启后需要几个周期才发出有效数据）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 EtherNet/IP / Modbus TCP
 *                         连接保活（keep-alive）与心跳失联判定惯例独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : bHeartbeatOut 由调用方在"本周期应发心跳"时置 TRUE；
 *                         bStale=TRUE 表示对端数据不可信（恢复后仍保持
 *                         nRecoverMs 毫秒），bStale 期间禁止用于联锁判断。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable       : BOOL ｜ 使能注入
// [IN   ] nCycleMs      : INT  ｜ 任务周期（ms）
// [IN   ] nGapStartMs   : INT  ｜ 首次心跳中断起点（ms）
// [IN   ] nGapMs        : INT  ｜ 每次心跳中断时长（ms）
// [IN   ] nGapPeriodMs  : INT  ｜ 中断重复周期（ms，0 表示只断一次）
// [IN   ] nRecoverMs    : INT  ｜ 恢复后数据仍标脏的余量（ms）
// [OUT  ] bHeartbeatOut : BOOL ｜ 心跳可发出（FALSE 表示对端沉默）
// [OUT  ] bStale        : BOOL ｜ 对端数据陈旧，不可用于联锁
// [OUT  ] bGapActive    : BOOL ｜ 心跳中断中
// [OUT  ] nGapCount     : DINT ｜ 已注入中断次数
// [OUT  ] nSilentMs     : DINT ｜ 本次已静默毫秒
// [OUT  ] bConfigOk     : BOOL ｜ 参数自洽
// 调用示例 / usage:
//   fbHb(bEnable := TRUE, nCycleMs := 10, nGapStartMs := 5000,
//        nGapMs := 2000, nGapPeriodMs := 60000, nRecoverMs := 500);
//   bSendHb := fbHb.bHeartbeatOut;
//   bDataTrusted := NOT fbHb.bStale;
// 扫描周期 / scan:   每周期调用；毫秒由 nCycleMs 累加得到
// 运行环境 / env:   IEC 61131-3 标准 ST，CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_HeartbeatOutageSim
VAR_INPUT
    bEnable      : BOOL;
    nCycleMs     : INT := 10;
    nGapStartMs  : INT := 5000;
    nGapMs       : INT := 2000;
    nGapPeriodMs : INT := 60000;
    nRecoverMs   : INT := 500;
END_VAR
VAR_OUTPUT
    bHeartbeatOut : BOOL;
    bStale        : BOOL;
    bGapActive    : BOOL;
    nGapCount     : DINT;
    nSilentMs     : DINT;
    bConfigOk     : BOOL;
END_VAR
VAR
    nPhase     : INT;     // 0 在线 1 静默 2 恢复余量
    nTimerMs   : DINT;
    nGapCycle  : DINT;
    bOnceDone  : BOOL;
END_VAR

bConfigOk := (nCycleMs > 0) AND (nGapMs > 0) AND (nRecoverMs >= 0);
IF nCycleMs < 1 THEN
    bHeartbeatOut := FALSE;
    bStale := TRUE;
    RETURN;
END_IF

IF NOT bEnable THEN
    bHeartbeatOut := TRUE;
    bStale := FALSE;
    bGapActive := FALSE;
    nTimerMs := 0;
    RETURN;
END_IF

nTimerMs := nTimerMs + nCycleMs;

CASE nPhase OF
0:  // 在线：心跳正常发出
    bHeartbeatOut := TRUE;
    bStale := FALSE;
    bGapActive := FALSE;
    nSilentMs := 0;
    IF NOT bOnceDone THEN
        IF nTimerMs >= nGapStartMs THEN
            nPhase := 1;
            nTimerMs := 0;
            nGapCount := nGapCount + 1;
        END_IF
    ELSIF nGapPeriodMs > 0 THEN
        nGapCycle := nGapCycle + nCycleMs;
        IF nGapCycle >= nGapPeriodMs THEN
            nGapCycle := 0;
            nPhase := 1;
            nTimerMs := 0;
            nGapCount := nGapCount + 1;
        END_IF
    END_IF

1:  // 静默：不发心跳，数据标脏
    bHeartbeatOut := FALSE;
    bStale := TRUE;
    bGapActive := TRUE;
    nSilentMs := nTimerMs;
    IF nTimerMs >= nGapMs THEN
        nPhase := 2;
        nTimerMs := 0;
        bOnceDone := TRUE;
    END_IF

2:  // 恢复余量：心跳已恢复，但数据仍不可信
    bHeartbeatOut := TRUE;
    bGapActive := FALSE;
    IF nTimerMs >= nRecoverMs THEN
        bStale := FALSE;
        nPhase := 0;
        nTimerMs := 0;
    ELSE
        bStale := TRUE;
    END_IF

ELSE
    nPhase := 0;
END_CASE

END_FUNCTION_BLOCK
