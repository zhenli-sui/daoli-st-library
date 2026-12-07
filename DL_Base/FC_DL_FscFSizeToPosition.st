(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FscFSizeToPosition
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/fisothemes/FisoThemes-Common-Library-for-TwinCAT ｜ 原 POU F_SizeToPosition ｜ License MIT
 *                         来源文件：src/FsCommon/POUs/Conversions/F_SizeToPosition.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(2) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Fsc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// Type alias for represeting position.
TYPE T_Position : LINT; END_TYPE

// Type alias for represeting size or capacity.
TYPE T_Size : UDINT; END_TYPE

// Converts a size value to a position value.
FUNCTION F_SizeToPosition : T_Position // The position value corresponding to the given size.
VAR_INPUT
	Size : T_Size; // The size value to be converted to a position value.
END_VAR
F_SizeToPosition := Size;
END_FUNCTION
