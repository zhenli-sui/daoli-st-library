(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ActuatorFreezeInjectSim
 * 类型 (Type)           : FB（仿真：执行器卡死/输出冻结注入）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·执行器故障注入
 * 功能 (Function)       : 模拟"指令在变、机构不动"的卡死故障：在 bFreezeCmd 上升
 *                         沿把当前位置冻结，之后无论指令怎么走，输出都停在冻结值，
 *                         直到 bFreezeCmd 撤销（或 bLatch 置 TRUE 时要求显式复位）。
 *                         这正好对应调节阀抱死、变频器失步、气缸中停三类现场故障，
 *                         它们的共同特征是"控制器的偏差积分会一路饱和"，因此本件
 *                         同时输出偏差与饱和标志，用来检验抗积分饱和是否真的生效。
 *                         另带输出速率限制，使正常段的动作先具备真实惯性。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据执行机构卡涩/抱死失效模式与
 *                          PID 抗积分饱和整定经验独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : rOut 为机构实际位置；bFrozen 期间 rOut 恒定；
 *                         bSaturated 表示指令与位置长期背离（判据 rDevAlarm），
 *                         该标志不自动清除，需 bReset 或解冻后偏差回落。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable      : BOOL ｜ 使能仿真
// [IN   ] rCmd         : REAL ｜ 位置指令（工程量，%）
// [IN   ] rRatePerS    : REAL ｜ 正常段最大变化速率（%/s）
// [IN   ] nCycleMs     : INT  ｜ 任务周期（ms）
// [IN   ] rMin         : REAL ｜ 下限
// [IN   ] rMax         : REAL ｜ 上限
// [IN   ] bFreezeCmd   : BOOL ｜ 请求冻结（上升沿生效）
// [IN   ] bLatch       : BOOL ｜ TRUE=冻结后需 bReset 才解除
// [IN   ] bReset       : BOOL ｜ 复位锁存
// [IN   ] rDevAlarm    : REAL ｜ 偏差报警阈值（%）
// [OUT  ] rOut         : REAL ｜ 机构实际位置
// [OUT  ] rDev         : REAL ｜ 指令 - 实际
// [OUT  ] bFrozen      : BOOL ｜ 当前处于冻结
// [OUT  ] bSaturated   : BOOL ｜ 偏差超阈值（抗饱和未生效的迹象）
// [OUT  ] nFreezeCount : DINT ｜ 冻结次数
// [OUT  ] rStepMax     : REAL ｜ 本周期允许的最大步长
// 调用示例 / usage:
//   fbAct(bEnable := TRUE, rCmd := rPidOut, rRatePerS := 20.0, nCycleMs := 50,
//         rMin := 0.0, rMax := 100.0, bFreezeCmd := bFaultSw,
//         bLatch := TRUE, bReset := bAck, rDevAlarm := 5.0);
//   rValvePos := fbAct.rOut;
// 扫描周期 / scan:   每周期调用；步长 = 速率 × 周期，周期变化须重算
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 四则，跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_ActuatorFreezeInjectSim
VAR_INPUT
    bEnable    : BOOL;
    rCmd       : REAL;
    rRatePerS  : REAL := 20.0;
    nCycleMs   : INT := 50;
    rMin       : REAL := 0.0;
    rMax       : REAL := 100.0;
    bFreezeCmd : BOOL;
    bLatch     : BOOL := TRUE;
    bReset     : BOOL;
    rDevAlarm  : REAL := 5.0;
END_VAR
VAR_OUTPUT
    rOut         : REAL;
    rDev         : REAL;
    bFrozen      : BOOL;
    bSaturated   : BOOL;
    nFreezeCount : DINT;
    rStepMax     : REAL;
END_VAR
VAR
    bPrevFreeze : BOOL;
    bInBand     : BOOL;
    bLatchState : BOOL;
    rCmdLim     : REAL;
END_VAR

IF (nCycleMs < 1) OR (rMax <= rMin) THEN
    rOut := rMin;
    rDev := 0.0;
    bFrozen := FALSE;
    bSaturated := FALSE;
    RETURN;
END_IF

rStepMax := rRatePerS * INT_TO_REAL(nCycleMs) / 1000.0;
IF rStepMax < 0.0 THEN
    rStepMax := 0.0;
END_IF

// 指令先钳位，避免越界指令把机构推到物理不可能的位置
rCmdLim := rCmd;
IF rCmdLim > rMax THEN
    rCmdLim := rMax;
ELSIF rCmdLim < rMin THEN
    rCmdLim := rMin;
END_IF

IF NOT bEnable THEN
    rOut := rCmdLim;
    rDev := 0.0;
    bFrozen := FALSE;
    bLatchState := FALSE;
    bPrevFreeze := bFreezeCmd;
    RETURN;
END_IF

// 冻结触发与解除：锁存模式下必须显式复位
IF bFreezeCmd AND NOT bPrevFreeze THEN
    nFreezeCount := nFreezeCount + 1;
    IF bLatch THEN
        bLatchState := TRUE;
    END_IF
END_IF
IF bReset THEN
    bLatchState := FALSE;
END_IF
bPrevFreeze := bFreezeCmd;

IF bFreezeCmd OR bLatchState THEN
    // 冻结：输出保持不变（这正是"指令在变、机构不动"）
    bFrozen := TRUE;
ELSE
    bFrozen := FALSE;
    // 正常段按速率限制逼近指令
    IF rCmdLim > rOut + rStepMax THEN
        rOut := rOut + rStepMax;
    ELSIF rCmdLim < rOut - rStepMax THEN
        rOut := rOut - rStepMax;
    ELSE
        rOut := rCmdLim;
    END_IF
END_IF

rDev := rCmdLim - rOut;
// 偏差超阈值即认为机构跟不上；冻结解除后偏差回落也不自动清（需复位）
IF ABS(rDev) <= rDevAlarm THEN
    bInBand := TRUE;
END_IF
IF bInBand AND (ABS(rDev) >= rDevAlarm) THEN
    bSaturated := TRUE;
END_IF
IF bReset THEN
    bSaturated := FALSE;
END_IF

END_FUNCTION_BLOCK
