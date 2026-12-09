(*==============================================================================
 * 组件名称 (Component)  : ROL_DWORD
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 自研 · 补 OSCAT 平台层缺口 ｜ License 自有
 *                         依据：archive(807 POU) 与 lib(rel336/net135) 均不提供；
 *                         按 IEC 61131-3 标准语义实现
 * 适配范围 (Scope)      : OSCAT 原名桥接 -> FC_DL_OscRolDword（DWORD 循环左移）
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-PLATFORM
 *============================================================================*)
FUNCTION ROL_DWORD : DWORD

VAR_INPUT
	IN : DWORD;
	N : INT;
END_VAR

ROL_DWORD := FC_DL_OscRolDword(IN := IN, N := N);
END_FUNCTION
