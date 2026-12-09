(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscRorDword
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 自研 · 补 OSCAT 平台层缺口 ｜ License 自有
 *                         依据：OSCAT archive(807 POU) 与 lib(rel336/net135) 均不提供本函数，
 *                         它属平台适配层（随 PLC 运行时库提供）；本件按 IEC 61131-3 标准语义实现
 * 适配范围 (Scope)      : DWORD 循环右移 N 位（移出的低位回填到高位）
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-PLATFORM
 *============================================================================*)
FUNCTION FC_DL_OscRorDword : DWORD

VAR_INPUT
	IN : DWORD;
	N : INT;
END_VAR
VAR
	_n : INT;
	_lo : DWORD;
	_hi : DWORD;
END_VAR

(* 循环移位 = 右移 N 位的部分 + 左移 (32-N) 位的部分 *)
_n := N MOD 32;
IF _n < 0 THEN
	_n := _n + 32;
END_IF;
IF _n = 0 THEN
	FC_DL_OscRorDword := IN;
	RETURN;
END_IF;

_lo := SHR(IN, _n);
_hi := SHL(IN, 32 - _n);
FC_DL_OscRorDword := _lo OR _hi;

END_FUNCTION
