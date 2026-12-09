(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscShrDword
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 自研 · 补 OSCAT 平台层缺口 ｜ License 自有
 *                         依据：OSCAT archive(807 POU) 与 lib(rel336/net135) 均不提供本函数，
 *                         它属平台适配层（随 PLC 运行时库提供）；本件按 IEC 61131-3 标准语义实现
 * 适配范围 (Scope)      : DWORD 逻辑右移 N 位（低位丢弃，高位补 0）
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-PLATFORM
 *============================================================================*)
FUNCTION FC_DL_OscShrDword : DWORD

VAR_INPUT
	IN : DWORD;
	N : INT;
END_VAR

IF N <= 0 THEN
	FC_DL_OscShrDword := IN;
	RETURN;
END_IF;
IF N >= 32 THEN
	FC_DL_OscShrDword := DWORD#0;
	RETURN;
END_IF;
FC_DL_OscShrDword := SHR(IN, N);

END_FUNCTION
