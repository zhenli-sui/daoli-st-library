(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FscFAllAreFalse
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/fisothemes/FisoThemes-Common-Library-for-TwinCAT ｜ 原 POU F_AllAreFalse ｜ License MIT
 *                         来源文件：src/FsCommon/POUs/F_AllAreFalse.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(1) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Fsc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// Type alias for represeting position.
TYPE T_Position : LINT; END_TYPE

// Checks if all elements in a boolean array are false.
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [INOUT] arValues           : ARRAY[*] OF BOOL ｜ An array of boolean values to check.
// [RET  ] <return>           : BOOL
// 依据 / source: 上游文档 https://github.com/fisothemes/FisoThemes-Common-Library-for-TwinCAT（参数语义以该文档为准）
// 调用示例 / usage:  r := F_AllAreFalse(arValues := aRef);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION F_AllAreFalse : BOOL // True if all elements in the array are false.
VAR_IN_OUT
	arValues : ARRAY[*] OF BOOL; // An array of boolean values to check.
END_VAR
VAR
	i : T_Position;
END_VAR
FOR i := LOWER_BOUND(arValues, 1) TO UPPER_BOUND(arValues, 1) DO
	IF arValues[i] THEN RETURN; END_IF 
	END_FOR
	
F_AllAreFalse := TRUE;
END_FUNCTION
