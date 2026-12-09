(*==============================================================================
 * 组件名称 (Component)  : LIMIT_INT
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 自研 · OSCAT 原名桥接 ｜ License 自有
 *                         依据：隔离件按 OSCAT 原名调用平台层函数，库内规范件为 FC_DL_ 前缀；
 *                         本件只做名字桥接，语义零改动
 * 适配范围 (Scope)      : OSCAT 原名桥接 -> FC_DL_OscLimitInt（INT 限幅）
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-PLATFORM
 *============================================================================*)
FUNCTION LIMIT_INT : INT

VAR_INPUT
	MN : INT;
	IN : INT;
	MX : INT;
END_VAR

LIMIT_INT := FC_DL_OscLimitInt(MN := MN, IN := IN, MX := MX);

END_FUNCTION
