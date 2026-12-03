(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SVSTFBGatedCommand
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/SionVerhoef/twincat-st ｜ 原 POU FB_GatedCommand ｜ License MIT
 *                         来源文件：tests/fixtures/negative/FB_GatedCommand.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-SVST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// X9 must stay quiet here. bEnable sits beside bExecute rather than replacing it:
// this is a command block behind an enable gate, Execute still pairs with Done, and
// nothing in the text can prove otherwise. Firing here would be the rule arguing
// with a real design, which is how a linter earns the right to be ignored.
FUNCTION_BLOCK FB_GatedCommand
VAR_INPUT
    bEnable : BOOL;                 // gates the block; not the PLCopen Enable family
    bExecute : BOOL;                // rising edge starts the operation
END_VAR
VAR_OUTPUT
    bDone : BOOL;
END_VAR
VAR
    fbTrig : R_TRIG;
END_VAR
fbTrig(CLK := bExecute);
IF bEnable AND fbTrig.Q THEN
    bDone := TRUE;
END_IF

END_FUNCTION_BLOCK
