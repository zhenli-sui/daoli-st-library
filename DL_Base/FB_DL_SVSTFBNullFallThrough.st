(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SVSTFBNullFallThrough
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/SionVerhoef/twincat-st ｜ 原 POU FB_NullFallThrough ｜ License MIT
 *                         来源文件：tests/fixtures/positive/FB_NullFallThrough.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-SVST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// X5 accepted any comparison against 0 as proof the pointer was checked, so a
// null test that does not actually stop the null case scanned clean. Both
// directions fall through, which is the point: the fix for '= 0' was first
// written as a window search for '<> 0' and left the mirror image open.
// The shapes that really guard live in the negative fixture.
FUNCTION_BLOCK FB_NullFallThrough
VAR
    pBuf  : POINTER TO DINT;
    pAlso : POINTER TO DINT;
    pElse : POINTER TO DINT;
    nSeen : DINT;
END_VAR
// The null case is noticed and then not stopped. Control leaves the IF and
// reaches the dereference on exactly the path the test was looking for.
IF pBuf = 0 THEN
    nSeen := nSeen + 1;
END_IF

pBuf^ := nSeen;

// The mirror: the pointer is tested for non-null, but the dereference sits
// after END_IF rather than inside the branch, so the null path reaches it too.
IF pAlso <> 0 THEN
    nSeen := nSeen + 1;
END_IF

pAlso^ := nSeen;

// And the ELSE branch of a correct test is the null path by definition.
IF pElse <> 0 THEN
    nSeen := nSeen + 1;
ELSE
    pElse^ := nSeen;
END_IF

END_FUNCTION_BLOCK
