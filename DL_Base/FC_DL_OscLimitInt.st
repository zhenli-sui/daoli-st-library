(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscLimitInt
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 自研 · 补 OSCAT 平台层缺口 ｜ License 自有
 *                         依据：OSCAT archive(807 POU) 与 lib(rel336/net135) 均不提供本函数，
 *                         它属平台适配层（随 PLC 运行时库提供）；本件按 IEC 61131-3 标准语义实现
 * 适配范围 (Scope)      : INT 限幅：结果夹在 [MN, MX] 之间
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-PLATFORM
 *============================================================================*)
FUNCTION FC_DL_OscLimitInt : INT

VAR_INPUT
	MN : INT;
	IN : INT;
	MX : INT;
END_VAR

IF IN < MN THEN
	FC_DL_OscLimitInt := MN;
	RETURN;
END_IF;
IF IN > MX THEN
	FC_DL_OscLimitInt := MX;
	RETURN;
END_IF;
FC_DL_OscLimitInt := IN;

END_FUNCTION
