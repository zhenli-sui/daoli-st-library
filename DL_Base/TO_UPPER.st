(*==============================================================================
 * 组件名称 (Component)  : TO_UPPER
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 自研 · OSCAT 原名桥接 ｜ License 自有
 *                         依据：隔离件按 OSCAT 原名调用，库内规范件为 FC_DL_Osc2TOUPPER；
 *                         本件只做名字桥接，语义零改动
 * 适配范围 (Scope)      : 原名 -> FC_DL_Osc2TOUPPER 转发
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-BRIDGE
 *============================================================================*)
FUNCTION TO_UPPER : BYTE

VAR_INPUT
	IN : BYTE;
END_VAR

TO_UPPER := FC_DL_Osc2TOUPPER(IN := IN);
END_FUNCTION
