(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscRolDword
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 自研 · 补 OSCAT 平台层缺口 ｜ License 自有
 *                         依据：archive(807 POU) 与 lib(rel336/net135) 均不提供；
 *                         按 IEC 61131-3 标准语义实现
 * 适配范围 (Scope)      : DWORD 循环左移 N 位（移出的高位回填到低位）
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-PLATFORM
 *============================================================================*)
FUNCTION FC_DL_OscRolDword : DWORD

VAR_INPUT
	IN : DWORD;
	N : INT;
END_VAR
VAR
	_n : INT;
	_lo : DWORD;
	_hi : DWORD;
END_VAR

(* 循环左移 = 左移 N 位的部分 OR 右移 (32-N) 位的部分 *)
_n := N MOD 32;
IF _n < 0 THEN
	_n := _n + 32;
END_IF;
IF _n = 0 THEN
	FC_DL_OscRolDword := IN;
	RETURN;
END_IF;

_hi := SHL(IN, _n);
_lo := SHR(IN, 32 - _n);
FC_DL_OscRolDword := _hi OR _lo;
END_FUNCTION
