(*==============================================================================
 * 组件名称 (Component)  : BIT_OF_DWORD
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 自研 · OSCAT 原名桥接 ｜ License 自有
 *                         依据：隔离件按 OSCAT 原名调用，库内规范件为 FC_DL_Osc2BITOFDWORD；
 *                         本件只做名字桥接，语义零改动
 * 适配范围 (Scope)      : 原名 -> FC_DL_Osc2BITOFDWORD 转发
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-BRIDGE
 *============================================================================*)
FUNCTION BIT_OF_DWORD : BOOL

VAR_INPUT
	IN : DWORD;
	N : INT;
END_VAR

BIT_OF_DWORD := FC_DL_Osc2BITOFDWORD(IN := IN, N := N);
END_FUNCTION
