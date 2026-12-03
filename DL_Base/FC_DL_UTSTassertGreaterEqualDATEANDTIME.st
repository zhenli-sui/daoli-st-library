(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UTSTassertGreaterEqualDATEANDTIME
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/UniTest ｜ 原 POU assertGreaterEqual_DATE_AND_TIME ｜ License MIT
 *                         来源文件：UniTest_br/UniTest/assertGreaterEqual_DATE_AND_TIME.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-UTST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION assertGreaterEqual_DATE_AND_TIME
    (*https://github.com/tkucic/UniTest/blob/main/docs/docs/ns/UniTest/fc/assertGreaterEqual_DATE_AND_TIME.md*)
    assertGreaterEqual_DATE_AND_TIME := act >= xp;
    RETURN;

END_FUNCTION
