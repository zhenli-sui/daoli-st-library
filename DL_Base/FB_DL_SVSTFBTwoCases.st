(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SVSTFBTwoCases
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/SionVerhoef/twincat-st ｜ 原 POU FB_TwoCases ｜ License MIT
 *                         来源文件：tests/fixtures/negative/x7_secondary_case.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-SVST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
TYPE E_Step :
(
  Idle    := 0,
  MoveA    := 10,
  MoveB    := 20,
  DeviceError  := 900
);
END_TYPE
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] bGo                : BOOL ｜ 原文无注
// [IN   ] bFault             : BOOL ｜ 原文无注
// [IN   ] bReset             : BOOL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/SionVerhoef/twincat-st（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_TwoCases(bGo := TRUE, bFault := TRUE, bReset := TRUE);
//   输出 bGo、bFault、bReset 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION_BLOCK FB_TwoCases
VAR_INPUT
  bGo      : BOOL;
  bFault    : BOOL;
  bReset    : BOOL;
END_VAR
VAR
  eStep    : E_Step;
  fTarget    : LREAL;  // [mm]
END_VAR
IF bFault THEN
  eStep := E_Step.DeviceError;
END_IF
CASE eStep OF
  E_Step.Idle:    IF bGo THEN eStep := E_Step.MoveA; END_IF
  E_Step.MoveA:    eStep := E_Step.MoveB;
  E_Step.MoveB:    eStep := E_Step.Idle;
  E_Step.DeviceError:  IF bReset THEN eStep := E_Step.Idle; END_IF
ELSE
  eStep := E_Step.DeviceError;
END_CASE
// Pick a target per step; other steps keep the last one
CASE eStep OF
  E_Step.MoveA:  fTarget := 100.0;
  E_Step.MoveB:  fTarget := 0.0;
END_CASE

END_FUNCTION_BLOCK
