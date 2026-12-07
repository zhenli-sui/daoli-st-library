(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DskFIsDigit
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/fisothemes/TwinCAT-Dynamic-String-Kit ｜ 原 POU F_IsDigit ｜ License MIT
 *                         来源文件：src/TwinCAT Dynamic String Kit/TcDynStringKit/POUs/Functions/F_ISDIGIT.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(1) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Dsk
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
TYPE T_Char : STRING(1); END_TYPE

// Checks if a character is a digit
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] t_Char             : T_Char ｜ 原文无注
// [RET  ] <return>           : BOOL
// 依据 / source: 上游文档 https://github.com/fisothemes/TwinCAT-Dynamic-String-Kit（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := F_IsDigit(t_Char := stTmp);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION F_IsDigit : BOOL
VAR_INPUT
	t_Char : T_Char;
END_VAR
F_IsDigit := t_Char >= '0' AND t_Char <= '9';
END_FUNCTION
