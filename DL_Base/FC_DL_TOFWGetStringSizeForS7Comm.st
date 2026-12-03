(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TOFWGetStringSizeForS7Comm
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/trofimich/TwinCAT.OpenFramework ｜ 原 POU GetStringSizeForS7Comm ｜ License MIT
 *                         来源文件：Sources/TwinCAT.OpenFramework.Temporary/Communication/S7/GetStringSizeForS7Comm.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-TOFW
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION GetStringSizeForS7Comm : WORD
VAR_INPUT
	stringVariable : ANY_STRING;
END_VAR
IF stringVariable.diSize < 255 THEN
	GetStringSizeForS7Comm := TO_WORD(stringVariable.diSize);
ELSE
	GetStringSizeForS7Comm := TO_WORD(stringVariable.diSize - 1);
END_IF
END_FUNCTION
