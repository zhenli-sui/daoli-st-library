(*==============================================================================
 * 组件名称 (Component)  : SETUP_EXTENDED_ASCII
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU SETUP_EXTENDED_ASCII ｜ License OSCAT-Custom
 *                         来源文件：BASIC/SETUP_EXTENDED_ASCII.st
 * 适配范围 (Scope)      : 仅命名规范化；算法体保持上游原样
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-OSCATDUT ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
FUNCTION SETUP_EXTENDED_ASCII : BOOL

VAR_INPUT
	X : BOOL;
END_VAR

	SETUP_EXTENDED_ASCII := X OR TRUE; (* Dummy damit VAR_INPUT auch benutzt wird *)
END_FUNCTION
