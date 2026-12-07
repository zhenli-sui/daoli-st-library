(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ModbusMasterPollSim
 * 类型 (Type)           : FB（仿真：主站轮询时序与应答超时判定）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·通信对端
 * 功能 (Function)       : 模拟主站按固定节拍轮询若干从站，并把"发出去—等回来"
 *                         的超时、重试、连续失败离线三种状态显式做出来。
 *                         现场大量通信故障其实是主站侧参数问题（超时太短、
 *                         重试过多、离线判定太敏感），用本件可在不带设备的情况下
 *                         把这些边界跑出来：nRespDelayMs 大于 nTimeoutMs 即超时，
 *                         连续 nOfflineAfter 次超时判从站离线，一次成功即复位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Serial Line 实现
 *                         指南（超时/重试/离线判定惯例）与现场主站参数整定经验
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 主站每 nPollMs 发起一次请求（bReqPulse 单周期）；
 *                         应答由被调从站模型在 bRespValid 内给出，延迟以周期计。
 *                         nCycleMs 必须与实际任务周期一致，否则超时判定失真。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable        : BOOL ｜ 使能轮询
// [IN   ] nCycleMs       : INT  ｜ 任务周期（ms），用于时间折算
// [IN   ] nPollMs        : INT  ｜ 轮询间隔（ms）
// [IN   ] nTimeoutMs     : INT  ｜ 单次应答超时（ms）
// [IN   ] nRetryMax      : INT  ｜ 单次请求最大重试次数（0 表示不重试）
// [IN   ] nOfflineAfter  : INT  ｜ 连续超时多少次判离线
// [IN   ] bRespValid     : BOOL ｜ 从站应答到达脉冲
// [IN   ] bRespException : BOOL ｜ 应答为异常帧（异常帧不算通断失败）
// [OUT  ] bReqPulse      : BOOL ｜ 发出请求（单周期）
// [OUT  ] nStage         : INT  ｜ 0空闲 1等待应答 2超时重试 3成功
// [OUT  ] bTimeout       : BOOL ｜ 本次请求已超时（单周期）
// [OUT  ] bOnline        : BOOL ｜ 从站在线判定
// [OUT  ] nRetryCount    : INT  ｜ 本次请求已重试次数
// [OUT  ] nTimeoutTotal  : DINT ｜ 超时累计
// [OUT  ] nOkTotal       : DINT ｜ 成功累计
// [OUT  ] rSuccessRate   : REAL ｜ 成功率（%），样本为 0 时为 0
// [OUT  ] nLastOkMs      : DINT ｜ 距上次成功的毫秒数
// 调用示例 / usage:
//   fbM(fbEnable := TRUE, nCycleMs := 20, nPollMs := 200, nTimeoutMs := 100,
//       nRetryMax := 2, nOfflineAfter := 3, bRespValid := fbSlave.bRespValid,
//       bRespException := fbSlave.bException);
//   IF fbM.bReqPulse THEN fbSlave(bReqValid := TRUE, ...); END_IF
// 扫描周期 / scan:   每周期调用；内部计时以 nCycleMs 累加，不依赖系统时钟
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_ModbusMasterPollSim
VAR_INPUT
    bEnable        : BOOL;
    nCycleMs       : INT := 20;
    nPollMs        : INT := 200;
    nTimeoutMs     : INT := 100;
    nRetryMax      : INT := 2;
    nOfflineAfter  : INT := 3;
    bRespValid     : BOOL;
    bRespException : BOOL;
END_VAR
VAR_OUTPUT
    bReqPulse     : BOOL;
    nStage        : INT;
    bTimeout      : BOOL;
    bOnline       : BOOL;
    nRetryCount   : INT;
    nTimeoutTotal : DINT;
    nOkTotal      : DINT;
    rSuccessRate  : REAL;
    nLastOkMs     : DINT;
END_VAR
VAR
    nSincePoll  : INT;
    nWaitMs     : INT;
    nStreak     : INT;
    nRetry      : INT;
    bOfflineLatch : BOOL;
    nSamples    : DINT;
END_VAR

bReqPulse := FALSE;
bTimeout := FALSE;
// 配置自保：周期与超时必须为正，否则退化为"每周期都超时"
IF (nCycleMs < 1) OR (nTimeoutMs < 1) OR (nPollMs < 1) THEN
    nStage := 0;
    rSuccessRate := 0.0;
    RETURN;
END_IF
IF nOfflineAfter < 1 THEN
    nOfflineAfter := 1;
END_IF

IF NOT bEnable THEN
    nStage := 0;
    nSincePoll := 0;
    nWaitMs := 0;
    bOnline := NOT bOfflineLatch;
    rSuccessRate := 0.0;
    RETURN;
END_IF

// 成功率与静默时长在任何状态下都要维护
nLastOkMs := nLastOkMs + nCycleMs;
IF nSamples > 0 THEN
    rSuccessRate := INT_TO_REAL(DINT_TO_INT(nOkTotal)) /
                    INT_TO_REAL(DINT_TO_INT(nSamples)) * 100.0;
END_IF

CASE nStage OF
0:  // 空闲：等轮询节拍
    nSincePoll := nSincePoll + nCycleMs;
    IF nSincePoll >= nPollMs THEN
        nSincePoll := 0;
        nWaitMs := 0;
        nRetry := 0;
        nRetryCount := 0;
        bReqPulse := TRUE;
        nStage := 1;
    END_IF

1:  // 等应答
    nWaitMs := nWaitMs + nCycleMs;
    IF bRespValid THEN
        nOkTotal := nOkTotal + 1;
        nSamples := nSamples + 1;
        nStreak := 0;
        nLastOkMs := 0;
        // 异常帧说明链路是通的（从站明确拒绝），不能当通信失败处理
        bOnline := TRUE;
        nStage := 3;
    ELSIF nWaitMs >= nTimeoutMs THEN
        bTimeout := TRUE;
        nTimeoutTotal := nTimeoutTotal + 1;
        nSamples := nSamples + 1;
        nStreak := nStreak + 1;
        IF nStreak >= nOfflineAfter THEN
            bOnline := FALSE;
        END_IF
        IF nRetry < nRetryMax THEN
            nRetry := nRetry + 1;
            nStage := 2;                       // 立即重试，不等下一个节拍
        ELSE
            nStage := 0;
        END_IF
    END_IF

2:  // 重试：发请求
    nWaitMs := 0;
    nRetryCount := nRetry;
    bReqPulse := TRUE;
    nStage := 1;

3:  // 成功后的单周期收尾
    nRetryCount := 0;
    nStage := 0;

ELSE
    nStage := 0;
END_CASE

// 在线判定以连续超时次数为准：未超限即视为在线（上电不应默认离线）
bOnline := nStreak < nOfflineAfter;

END_FUNCTION_BLOCK
