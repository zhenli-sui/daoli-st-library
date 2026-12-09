(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscShlWord
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 自研 · 补 OSCAT 平台层缺口 ｜ License 自有
 *                         依据：OSCAT archive(807 POU) 与 lib(rel336/net135) 均不提供本函数，
 *                         它属平台适配层（随 PLC 运行时库提供）；本件按 IEC 61131-3 标准语义实现
 * 适配范围 (Scope)      : WORD 逻辑左移 N 位（高位丢弃，低位补 0）
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-PLATFORM
 *============================================================================*)
FUNCTION FC_DL_OscShlWord : WORD

VAR_INPUT
	IN : WORD;
	N : INT;
END_VAR
VAR
	_d : DWORD;
END_VAR

(* 先升到 DWORD 再移位，避免 WORD 位宽下移位结果被截断的语义歧义 *)
_d := WORD_TO_DWORD(IN);
IF N <= 0 THEN
	FC_DL_OscShlWord := IN;
	RETURN;
END_IF;
IF N >= 16 THEN
	FC_DL_OscShlWord := WORD#0;
	RETURN;
END_IF;
_d := SHL(_d, N);
FC_DL_OscShlWord := DWORD_TO_WORD(_d);

END_FUNCTION
