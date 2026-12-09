(*==============================================================================
 * 组件名称 (Component)  : MODR
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 自研 · OSCAT 原名桥接 ｜ License 自有
 *                         依据：隔离件按 OSCAT 原名调用，库内规范件为 FC_DL_Osc2MODR；
 *                         本件只做名字桥接，语义零改动
 * 适配范围 (Scope)      : 原名 -> FC_DL_Osc2MODR 转发
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-BRIDGE
 *============================================================================*)
FUNCTION MODR : REAL

VAR_INPUT
	IN : REAL;
	DIVI : REAL;
END_VAR

MODR := FC_DL_Osc2MODR(IN := IN, DIVI := DIVI);
END_FUNCTION
