(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SVSTFBCaseFoldedClean
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/SionVerhoef/twincat-st ｜ 原 POU FB_CaseFoldedClean ｜ License MIT
 *                         来源文件：tests/fixtures/negative/FB_CaseFoldedClean.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-SVST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ST identifiers are case-insensitive. Each variable here is used only under
// another spelling of its own name, which is the same variable to the compiler and
// must be to the reviewer: none of them is unused, and the divisor is a constant.
FUNCTION_BLOCK FB_CaseFoldedClean
VAR
    nCount    : DINT;
    nResult   : DINT;
END_VAR
VAR CONSTANT
    cnDivisor : DINT := 4;
END_VAR
ncount := ncount + 1;
nresult := ncount / cndivisor;

END_FUNCTION_BLOCK
