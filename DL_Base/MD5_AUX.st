(*==============================================================================
 * 组件名称 (Component)  : MD5_AUX
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 自研 · OSCAT 原名桥接 ｜ License 自有
 *                         依据：隔离件按 OSCAT 原名调用，库内规范件为 FB_DL_Osc2MD5AUX；
 *                         本件只做名字桥接，语义零改动
 * 适配范围 (Scope)      : 原名 -> FB_DL_Osc2MD5AUX 转发
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-BRIDGE
 *============================================================================*)
FUNCTION MD5_AUX : DWORD

VAR_INPUT
	N : INT;
	A : DWORD;
	B : DWORD;
	C : DWORD;
	D : DWORD;
	X : DWORD;
	U : INT;
	T : DWORD;
END_VAR

MD5_AUX := FB_DL_Osc2MD5AUX(N := N, A := A, B := B, C := C, D := D, X := X, U := U, T := T);
END_FUNCTION
