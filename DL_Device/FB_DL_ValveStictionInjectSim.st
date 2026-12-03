(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ValveStictionInjectSim
 * 类型 (Type)           : FB（仿真：调节阀粘滑（stiction）注入）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·执行器故障注入
 * 功能 (Function)       : 粘滑不是"卡死"，而是"不动则已、一动过头"：指令小幅变化
 *                         时阀杆被静摩擦咬住不动，一旦指令与位置的差超过挣脱阈值，
 *                         阀杆突然跳到新位置，随后又在新的咬合点停住。结果是持续
 *                         的小幅振荡（极限环），控制器越想精细调节越振得厉害。
 *                         本件用"死区 + 突跳 + 速率上限"三参数复现该行为，输出
 *                         粘住标志与粘住周期数，便于验证粘滑补偿算法（如
 *                         Kano 模型或简单的脉动叠加）是否真的降低了振荡幅度。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据调节阀静摩擦—动摩擦转换
 *                         （stiction 现象）与阀门诊断（valve signature）通行描述
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : rPos 为阀位（%），rCmd 为指令（%）。rDeadband 为挣脱
 *                         死区（%），rJump 为挣脱瞬间的跳变量（%）。rPos 始终
 *                         限制在 rMin..rMax。bStuck 表示本周期阀位未动。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable    : BOOL ｜ 使能仿真
// [IN   ] rCmd       : REAL ｜ 阀位指令（%）
// [IN   ] rDeadband  : REAL ｜ 挣脱死区（%，0 表示无粘滑，纯速率限制）
// [IN   ] rJump      : REAL ｜ 挣脱跳变量（%）
// [IN   ] rRatePerS  : REAL ｜ 运动段最大速率（%/s）
// [IN   ] nCycleMs   : INT  ｜ 任务周期（ms）
// [IN   ] rMin       : REAL ｜ 阀位下限
// [IN   ] rMax       : REAL ｜ 阀位上限
// [OUT  ] rPos       : REAL ｜ 阀位实际值
// [OUT  ] rErr       : REAL ｜ 指令 - 阀位
// [OUT  ] bStuck     : BOOL ｜ 本周期粘住未动
// [OUT  ] nStuckCyc  : DINT ｜ 连续粘住周期数
// [OUT  ] nBreakCnt  : DINT ｜ 挣脱次数（振荡次数的直接度量）
// [OUT  ] rTravel    : REAL ｜ 累计行程（磨损评估用）
// 调用示例 / usage:
//   fbStic(bEnable := TRUE, rCmd := rOut, rDeadband := 0.8, rJump := 1.2,
//          rRatePerS := 50.0, nCycleMs := 100, rMin := 0.0, rMax := 100.0);
//   IF fbStic.nBreakCnt > 12 THEN bOscillating := TRUE; END_IF
// 扫描周期 / scan:   每周期调用；粘住周期数按调用次数计，与周期长短相关
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 四则，跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_ValveStictionInjectSim
VAR_INPUT
    bEnable   : BOOL;
    rCmd      : REAL;
    rDeadband : REAL := 0.8;
    rJump     : REAL := 1.0;
    rRatePerS : REAL := 50.0;
    nCycleMs  : INT := 100;
    rMin      : REAL := 0.0;
    rMax      : REAL := 100.0;
END_VAR
VAR_OUTPUT
    rPos      : REAL;
    rErr      : REAL;
    bStuck    : BOOL;
    nStuckCyc : DINT;
    nBreakCnt : DINT;
    rTravel   : REAL;
END_VAR
VAR
    rCmdLim  : REAL;
    rStep    : REAL;
    rMove    : REAL;
    rErrAbs  : REAL;
    rOld     : REAL;
END_VAR

IF (nCycleMs < 1) OR (rMax <= rMin) THEN
    rPos := rMin;
    rErr := 0.0;
    bStuck := FALSE;
    RETURN;
END_IF

rCmdLim := rCmd;
IF rCmdLim > rMax THEN
    rCmdLim := rMax;
ELSIF rCmdLim < rMin THEN
    rCmdLim := rMin;
END_IF

rStep := rRatePerS * INT_TO_REAL(nCycleMs) / 1000.0;
IF rStep < 0.0 THEN
    rStep := 0.0;
END_IF

rErrAbs := ABS(rCmdLim - rPos);
bStuck := TRUE;
rOld := rPos;

IF rDeadband <= 0.0 THEN
    // 无粘滑：纯速率限幅
    IF rErrAbs <= rStep THEN
        rPos := rCmdLim;
    ELSIF rCmdLim > rPos THEN
        rPos := rPos + rStep;
    ELSE
        rPos := rPos - rStep;
    END_IF
    bStuck := FALSE;
    nStuckCyc := 0;
ELSE
    IF rErrAbs <= rDeadband THEN
        // 死区内：静摩擦咬住，阀位不动
        bStuck := TRUE;
        nStuckCyc := nStuckCyc + 1;
    ELSE
        // 挣脱：先按跳变量突跳，再受速率上限约束，方向朝指令
        nBreakCnt := nBreakCnt + 1;
        nStuckCyc := 0;
        bStuck := FALSE;
        rMove := rJump;
        IF rMove > rErrAbs THEN
            rMove := rErrAbs;
        END_IF
        IF rMove > rStep THEN
            rMove := rStep;
        END_IF
        IF rCmdLim > rPos THEN
            rPos := rPos + rMove;
        ELSE
            rPos := rPos - rMove;
        END_IF
    END_IF
END_IF

IF rPos > rMax THEN
    rPos := rMax;
ELSIF rPos < rMin THEN
    rPos := rMin;
END_IF

rTravel := rTravel + ABS(rPos - rOld);
rErr := rCmdLim - rPos;

END_FUNCTION_BLOCK
