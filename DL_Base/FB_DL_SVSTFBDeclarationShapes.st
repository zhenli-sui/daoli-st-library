(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SVSTFBDeclarationShapes
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/SionVerhoef/twincat-st ｜ 原 POU FB_DeclarationShapes ｜ License MIT
 *                         来源文件：tests/fixtures/negative/FB_DeclarationShapes.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-SVST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// Valid declarations X10 must not mistake for stray text: a pragma in front of a
// declaration, an I/O-mapped variable, a REF= initialiser, and a comment spread
// over several lines the proper way.
//
// And X9 must stay quiet: iEnable is an INT in a house that spells INTs with 'i',
// not a PLCopen Enable pin, so it does not pair with bDone.
FUNCTION_BLOCK FB_DeclarationShapes
VAR_INPUT
    iEnable : INT;                  // a count, not a trigger
END_VAR
VAR_OUTPUT
    bDone : BOOL;
END_VAR
VAR

    nHidden : INT;
    bSensor AT %I* : BOOL;
    nTarget : INT;
    refTarget : REFERENCE TO INT REF= nTarget;
    (* A block comment
       over two lines. *)
    nCount : INT;
END_VAR
nHidden := iEnable;
nCount := nHidden + nTarget;
bDone := bSensor AND nCount > 0;

END_FUNCTION_BLOCK
