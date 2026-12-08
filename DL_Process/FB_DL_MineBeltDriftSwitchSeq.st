(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MineBeltDriftSwitchSeq
 * 类型 (Type)           : FB（矿山：井下带式输送机跑偏分级停机）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山运输
 * 功能 (Function)       : 井下带式输送机跑偏若不及时纠偏，胶带边缘会磨断钢丝绳芯，
 *                         后果是断带与着火。跑偏开关通常成对装（轻偏/重偏）。本件
 *                         做三级响应：轻偏报警并请求纠偏托辊动作、轻偏持续超时升为重偏、
 *                         重偏立即停机并锁存。停机是锁存的，必须现场确认后才允许再启。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据带式输送机跑偏保护两级开关与
 *                         延时升级惯例独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 重偏锁存后 bRunCmd 输出强制 FALSE，须 bReset 清除。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bLightSw    : BOOL ｜ 轻偏开关（任一侧）
// [IN ] bHeavySw    : BOOL ｜ 重偏开关（任一侧）
// [IN ] rEscalateS  : REAL ｜ 轻偏升级为停机的延时（s，默认 20.0）
// [IN ] bRunCmdIn   : BOOL ｜ 原运行指令
// [IN ] bReset      : BOOL ｜ 现场确认复位
// [OUT] bRunCmd     : BOOL ｜ 最终运行指令
// [OUT] bAlignCmd   : BOOL ｜ 纠偏托辊动作指令
// [OUT] nState      : INT  ｜ 0 正常 / 1 轻偏 / 2 停机锁存
// [OUT] rDriftSec   : REAL ｜ 轻偏持续时长（s）
// 调用示例 / usage: fbBelt(bLightSw := bL, bHeavySw := bH, bRunCmdIn := bRun, rDtS := 0.5);
// 扫描周期 / scan:   每 500 ms 调用
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MineBeltDriftSwitchSeq
VAR_INPUT
    bEnable    : BOOL := TRUE;
    bLightSw   : BOOL;
    bHeavySw   : BOOL;
    rEscalateS : REAL := 20.0;
    rDtS       : REAL := 0.5;
    bRunCmdIn  : BOOL;
    bReset     : BOOL;
END_VAR
VAR_OUTPUT
    bRunCmd   : BOOL;
    bAlignCmd : BOOL;
    nState    : INT;
    rDriftSec : REAL;
END_VAR
VAR
    bLock : BOOL;
END_VAR

IF bReset THEN
    bLock := FALSE;
    rDriftSec := 0.0;
END_IF

IF NOT bEnable THEN
    bRunCmd := bRunCmdIn;
    nState := 0;
    RETURN;
END_IF

IF bLock THEN
    nState := 2;
    bRunCmd := FALSE;
    bAlignCmd := FALSE;
    RETURN;
END_IF

// 重偏直接锁停
IF bHeavySw THEN
    bLock := TRUE;
    nState := 2;
    bRunCmd := FALSE;
    bAlignCmd := FALSE;
    RETURN;
END_IF

IF bLightSw THEN
    rDriftSec := rDriftSec + rDtS;
    nState := 1;
    bAlignCmd := TRUE;
    IF rDriftSec > rEscalateS THEN
        bLock := TRUE;                       // 纠偏无效，升级为停机
        nState := 2;
        bRunCmd := FALSE;
        bAlignCmd := FALSE;
        RETURN;
    END_IF
ELSE
    rDriftSec := 0.0;
    nState := 0;
    bAlignCmd := FALSE;
END_IF

bRunCmd := bRunCmdIn;

END_FUNCTION_BLOCK
