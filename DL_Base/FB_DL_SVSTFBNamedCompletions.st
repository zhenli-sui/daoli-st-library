(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SVSTFBNamedCompletions
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/SionVerhoef/twincat-st ｜ 原 POU FB_NamedCompletions ｜ License MIT
 *                         来源文件：tests/fixtures/negative/FB_NamedCompletions.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-SVST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// X9 must stay quiet here, and this is why the pin matchers are anchored. Every name
// below contains Enable or Done, but in each one the word is buried in a longer name
// that describes one specific operation rather than a PLCopen command pin. A substring
// match fires on all of them: measured on one real project, loosening the matcher added
// 13 findings, every one of them wrong.
FUNCTION_BLOCK FB_NamedCompletions
VAR_INPUT
    ibDryRunEnabled : BOOL;         // a mode flag, not the PLCopen Enable family
    bEnableOperatorPanel : BOOL;    // Enable in the middle, not the whole name
END_VAR
VAR_OUTPUT
    obPurgeCycleDone : BOOL;        // one operation finished; says nothing about the FB
    obSelfTestDone : BOOL;
END_VAR
obPurgeCycleDone := ibDryRunEnabled;
obSelfTestDone := bEnableOperatorPanel AND obPurgeCycleDone;

END_FUNCTION_BLOCK
