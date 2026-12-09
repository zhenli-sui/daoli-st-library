(*==============================================================================
 * 组件名称 (Component)  : GET_CHAR
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 自研 · OSCAT 原名桥接 ｜ License 自有
 *                         依据：隔离件按 OSCAT 原名调用平台层函数，库内规范件为 FC_DL_ 前缀；
 *                         本件只做名字桥接，语义零改动
 * 适配范围 (Scope)      : OSCAT 原名桥接 -> FC_DL_OscGetChar（取第 POS 个字符的 ASCII 码）
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-PLATFORM
 *============================================================================*)
FUNCTION GET_CHAR : INT

VAR_INPUT
	STR : STRING[250];
	POS : INT;
END_VAR

GET_CHAR := FC_DL_OscGetChar(STR := STR, POS := POS);

END_FUNCTION
