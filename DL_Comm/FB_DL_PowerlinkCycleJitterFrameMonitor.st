(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PowerlinkCycleJitterFrameMonitor
 * 类型 (Type)           : FB（通信：POWERLINK 周期抖动监视）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信协议·实时以太网
 * 功能 (Function)       : 等时实时通信的质量直接体现为 SoC 帧到达间隔的抖动。
 *                         本件以配置周期为基准，对每帧到达时刻算偏差，维护
 *                         最大正向/负向偏差与越限帧计数，并按"连续越限"判定
 *                         链路劣化——偶发单帧抖动多为电磁干扰，连续越限才是
 *                         网络或时钟问题。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据等时周期通信到达抖动
 *                         统计方法独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 首帧只建立基准不判抖动；bDegraded 锁存至 bReset。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bFrameArrived : BOOL ｜ SoC 帧到达（上升沿）
// [IN ] rCycleMs      : REAL ｜ 配置周期（ms，默认 1.0）
// [IN ] rTolUs        : REAL ｜ 允许抖动（us，默认 100.0）
// [IN ] nRunLimit     : INT  ｜ 连续越限帧数阈值（默认 5）
// [IN ] rDtMs         : REAL ｜ 调用间隔（ms，默认 0.5）
// [IN ] bReset        : BOOL ｜ 复位
// [OUT] rLastDevUs    : REAL ｜ 本帧偏差（us）
// [OUT] rMaxDevUs     : REAL ｜ 最大绝对偏差（us）
// [OUT] nOverCount    : DINT ｜ 越限帧累计
// [OUT] bDegraded     : BOOL ｜ 链路劣化（锁存）
// 调用示例 / usage: fbJit(bFrameArrived := bSoc, rCycleMs := 1.0, rTolUs := 100.0, rDtMs := 0.5);
// 扫描周期 / scan:   每 0.5 ms 调用（高优先级任务）
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PowerlinkCycleJitterFrameMonitor
VAR_INPUT
    bEnable       : BOOL := TRUE;
    bFrameArrived : BOOL;
    rCycleMs      : REAL := 1.0;
    rTolUs        : REAL := 100.0;
    nRunLimit     : INT := 5;
    rDtMs         : REAL := 0.5;
    bReset        : BOOL;
END_VAR
VAR_OUTPUT
    rLastDevUs : REAL;
    rMaxDevUs  : REAL;
    nOverCount : DINT;
    bDegraded  : BOOL;
END_VAR
VAR
    bPrevArr : BOOL;
    rAccMs   : REAL;
    rDevUs   : REAL;
    nRun     : INT;
    bFirst   : BOOL := TRUE;
END_VAR

rLastDevUs := 0.0;

IF bReset THEN
    bDegraded := FALSE;
    nOverCount := 0;
    rMaxDevUs := 0.0;
    nRun := 0;
    bFirst := TRUE;
END_IF

IF NOT bEnable THEN
    RETURN;
END_IF

rAccMs := rAccMs + rDtMs;

IF bFrameArrived AND (NOT bPrevArr) THEN
    IF bFirst THEN
        bFirst := FALSE;
    ELSE
        rDevUs := (rAccMs - rCycleMs) * 1000.0;
        rLastDevUs := rDevUs;
        IF ABS(rDevUs) > rMaxDevUs THEN
            rMaxDevUs := ABS(rDevUs);
        END_IF
        IF ABS(rDevUs) > rTolUs THEN
            nOverCount := nOverCount + 1;
            nRun := nRun + 1;
            IF nRun >= nRunLimit THEN
                bDegraded := TRUE;
            END_IF
        ELSE
            nRun := 0;
        END_IF
    END_IF
    rAccMs := 0.0;
END_IF
bPrevArr := bFrameArrived;

END_FUNCTION_BLOCK
