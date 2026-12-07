(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FscFGetMaxWStringArrayLowerBound
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/fisothemes/FisoThemes-Common-Library-for-TwinCAT ｜ 原 POU F_GetMaxWStringArrayLowerBound ｜ License MIT
 *                         来源文件：src/FsCommon/POUs/Bounds/F_GetMaxWStringArrayLowerBound.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(2) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Fsc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// Type alias for a wide string with a maximum length of 255 characters.
TYPE T_MaxWString : WSTRING(255); END_TYPE

// Type alias for represeting position.
TYPE T_Position : LINT; END_TYPE

// Gets the lower bound index of the array of specified type.
FUNCTION F_GetMaxWStringArrayLowerBound : T_Position // The lower bound index of the specified array.
VAR_IN_OUT
	arArray : ARRAY[*] OF T_MaxWString; // The array to query.
END_VAR
F_GetMaxWStringArrayLowerBound := LOWER_BOUND(arArray, 1);
END_FUNCTION
