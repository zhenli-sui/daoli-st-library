(*==============================================================================
 * 组件名称 (Component)  : FB_DL_CFSTFBMotorControl
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/ControlForge-Systems/controlforge-structured-text ｜ 原 POU FB_MotorControl ｜ License MIT
 *                         来源文件：manual-tests/navigation/member-access.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-CFST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// Member Access Test File
// This file specifically tests function block member navigation
// Test cases for: instance.member → definition navigation

// Custom Function Block for testing
FUNCTION_BLOCK FB_MotorControl
VAR_INPUT
    start : BOOL;           // Start command
    stop : BOOL;            // Stop command
    speed : REAL;           // Desired speed (0-100%)
END_VAR
VAR_OUTPUT
    running : BOOL;         // Motor running status
    currentSpeed : REAL;    // Current actual speed
    fault : BOOL;           // Fault condition
END_VAR
VAR
    internalState : INT;    // Internal state machine
    rampTimer : TON;        // Speed ramping timer
END_VAR

// Simple motor control logic
IF start AND NOT stop THEN
    running := TRUE;
    currentSpeed := speed;
ELSIF stop THEN
    running := FALSE;
    currentSpeed := 0.0;
END_IF

// Ramp timer for smooth speed changes
rampTimer(IN := running, PT := T#2s);

END_FUNCTION_BLOCK
