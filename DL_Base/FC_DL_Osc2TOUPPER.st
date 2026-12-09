(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Osc2TOUPPER
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU TO_UPPER ｜ License OSCAT-Custom
 *                         来源文件：BASIC/TO_UPPER.st
 * 装配说明 (Assembly)   : 依赖件（为 R172 隔离件闭包而导入）；声明+实现体合一
 * 适配范围 (Scope)      : 仅命名规范化、去 @PROPERTIES/@KEY@ 标记；算法体保持上游原样
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-OSCATDEP ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
(* version 1.3	16. jan. 2009
programmer 	hugo
tested by	oscat

FC_DL_Osc2TOUPPER converts a character from lowercase to uppercase *)
FUNCTION FC_DL_Osc2TOUPPER:BYTE

(*Group:Default*)

VAR_INPUT
	IN :	BYTE;
END_VAR

IF in > BYTE#96 AND in < BYTE#123 THEN
   FC_DL_Osc2TOUPPER := in AND BYTE#16#DF;
ELSIF in > BYTE#223 AND in <> BYTE#247 AND in <> BYTE#255 AND SETUP_EXTENDED_ASCII(FALSE) THEN
   FC_DL_Osc2TOUPPER := in AND BYTE#16#DF;
ELSE
   FC_DL_Osc2TOUPPER := in;
END_IF;

(* revision history
hm	6. mar. 2008	rev 1.0
	original version

hm	19. oct. 2008	rev 1.1
	changed setup constants

ks	25. oct. 2008	rev 1.2
	optimized code

hm 16. jan 2009	rev 1.3
	corrected an error in module

*)

END_FUNCTION
