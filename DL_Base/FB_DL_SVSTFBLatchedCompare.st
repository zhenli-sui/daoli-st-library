(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SVSTFBLatchedCompare
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/SionVerhoef/twincat-st ｜ 原 POU FB_LatchedCompare ｜ License MIT
 *                         来源文件：tests/fixtures/positive/FB_LatchedCompare.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-SVST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// CP8 skips change detection against a latched copy (fTarget <> fSetpoint), but
// a measured position compared exactly with that same target was never copied
// from it and must still fire. A field test found both shapes side by side.
FUNCTION_BLOCK FB_LatchedCompare
VAR_INPUT
  fSetpoint  : LREAL;  // [mm]
  fActPos    : LREAL;  // [mm] from the axis
  bStart     : BOOL;
END_VAR
VAR_OUTPUT
  bSetpointChanged : BOOL;
  bInPosition      : BOOL;
END_VAR
VAR
  fTarget    : LREAL;  // [mm] setpoint latched at start
END_VAR
IF bStart THEN
  fTarget := fSetpoint;
END_IF
bSetpointChanged := (fTarget <> fSetpoint);
bInPosition := (fActPos = fTarget);

END_FUNCTION_BLOCK
