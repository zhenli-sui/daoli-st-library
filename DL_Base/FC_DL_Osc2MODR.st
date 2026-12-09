(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Osc2MODR
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU MODR ｜ License OSCAT-Custom
 *                         来源文件：BASIC/MODR.st
 * 装配说明 (Assembly)   : 依赖件（为 R172 隔离件闭包而导入）；声明+实现体合一
 * 适配范围 (Scope)      : 仅命名规范化、去 @PROPERTIES/@KEY@ 标记；算法体保持上游原样
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-OSCATDEP ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
(* version 1.5	10. mar. 2009
programmer 	hugo
tested by	tobias

this is a modulo funtion for real numbers
FC_DL_Osc2MODR(5.5,2.5) = 0.5 *)
FUNCTION FC_DL_Osc2MODR:REAL

(*Group:Default*)

VAR_INPUT
	IN :	REAL;
	DIVI :	REAL;
END_VAR

IF divi = 0.0 THEN
	FC_DL_Osc2MODR := 0.0;
ELSE
	FC_DL_Osc2MODR := in - DINT_TO_REAL(FC_DL_Osc2FLOOR2(in / divi)) * divi;
END_IF;

(* revision history

hm	4. aug.2006		rev 1.0

hm	28. jan.2007	rev 1.1
	FC_DL_Osc2MODR(x,0) will deliver the result 0

hm	21. mar 2008	rev 1.2
	use D_trunc for compatibility reasons

hm	4. apr. 2008	rev 1.3
	added type conversion to avoid warnings under codesys 3.0

hm	31. oct. 2008	rev 1.4
	changed algorithm to the more common version using floor instead of TRUNC

hm	10. mar. 2009	rev 1.5
	real constants updated to new systax using dot

*)

END_FUNCTION
