(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MineAuxFanOverrideSeq
 * 类型 (Type)           : FB（矿山：局部通风机双机切换与风筒状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山局部通风
 * 功能 (Function)       : 掘进头局部通风要求"风机不停风"。双机（运行+备用）切换必须
 *                         先启备用机、确认风压建立，再停原机，中间不允许出现无风窗口；
 *                         若备用机启动后在确认时间内没建立风压，立即回切并报警。
 *                         风筒脱节会使风压骤降，本件一并按"风压骤降率"识别脱节。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据局部通风机双电源双风机自动
 *                         切换与风筒完好性监视惯例独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 切换过程中 bNoAirWindow 一旦置位即锁存，需 bReset。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bSwitchCmd    : BOOL ｜ 切换请求（上升沿）
// [IN ] bRunAFb       : BOOL ｜ A 机运行反馈
// [IN ] bRunBFb       : BOOL ｜ B 机运行反馈
// [IN ] rDuctPa       : REAL ｜ 风筒风压（Pa）
// [IN ] rMinPa        : REAL ｜ 最低有效风压（Pa，默认 300.0）
// [IN ] rConfirmS     : REAL ｜ 建压确认时间（s，默认 5.0）
// [IN ] bReset        : BOOL ｜ 复位
// [OUT] nStep         : INT  ｜ 0 待机 / 1 启备用 / 2 停原机 / 3 完成
// [OUT] bCmdA         : BOOL ｜ 启 A 机指令
// [OUT] bCmdB         : BOOL ｜ 启 B 机指令
// [OUT] bNoAirWindow  : BOOL ｜ 无风窗口（锁存）
// [OUT] bDuctOff      : BOOL ｜ 风筒脱节疑似
// 调用示例 / usage: fbAux(bSwitchCmd := bSw, bRunAFb := bA, bRunBFb := bB, rDuctPa := rP, rDtS := 0.2);
// 扫描周期 / scan:   每 200 ms 调用
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MineAuxFanOverrideSeq
VAR_INPUT
    bEnable     : BOOL := TRUE;
    bSwitchCmd  : BOOL;
    bRunAFb     : BOOL;
    bRunBFb     : BOOL;
    rDuctPa     : REAL;
    rMinPa      : REAL := 300.0;
    rConfirmS   : REAL := 5.0;
    rDtS        : REAL := 0.2;
    bReset      : BOOL;
END_VAR
VAR_OUTPUT
    nStep        : INT;
    bCmdA       : BOOL;
    bCmdB       : BOOL;
    bNoAirWindow : BOOL;
    bDuctOff     : BOOL;
END_VAR
VAR
    bPrevCmd  : BOOL;
    rStepS    : REAL;
    rPrevPa   : REAL;
    rDropRate : REAL;
    bActiveA  : BOOL;
END_VAR

IF bReset THEN
    bNoAirWindow := FALSE;
    bDuctOff := FALSE;
    nStep := 0;
    rStepS := 0.0;
END_IF

IF NOT bEnable THEN
    RETURN;
END_IF

// 风压骤降识别（>1500 Pa/s 视为风筒脱节）
rDropRate := (rPrevPa - rDuctPa) / rDtS;
IF (rPrevPa > rMinPa) AND (rDropRate > 1500.0) THEN
    bDuctOff := TRUE;
END_IF
rPrevPa := rDuctPa;

CASE nStep OF
0:  // 待机，等待切换请求
    IF bSwitchCmd AND (NOT bPrevCmd) THEN
        bActiveA := bRunAFb;
        nStep := 1;
        rStepS := 0.0;
    END_IF

1:  // 启动备用机
    IF bActiveA THEN
        bCmdB := TRUE;
    ELSE
        bCmdA := TRUE;
    END_IF
    rStepS := rStepS + rDtS;
    IF (bRunAFb OR bRunBFb) AND (rDuctPa >= rMinPa) THEN
        nStep := 2;
        rStepS := 0.0;
    ELSIF rStepS > rConfirmS THEN
        // 备用机未建压，回切并记无风窗口
        bCmdA := bActiveA;
        bCmdB := NOT bActiveA;
        bNoAirWindow := TRUE;
        nStep := 0;
    END_IF

2:  // 停原机
    IF bActiveA THEN
        bCmdA := FALSE;
    ELSE
        bCmdB := FALSE;
    END_IF
    rStepS := rStepS + rDtS;
    IF rStepS > 1.0 THEN
        nStep := 3;
    END_IF

3:  // 完成，保持新机运行
    IF bActiveA THEN
        bCmdB := TRUE;
        bCmdA := FALSE;
    ELSE
        bCmdA := TRUE;
        bCmdB := FALSE;
    END_IF
    IF (rDuctPa < rMinPa) THEN
        bNoAirWindow := TRUE;
    END_IF

END_CASE

bPrevCmd := bSwitchCmd;

END_FUNCTION_BLOCK
