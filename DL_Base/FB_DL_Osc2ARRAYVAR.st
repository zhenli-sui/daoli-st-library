(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Osc2ARRAYVAR
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU ARRAY_VAR ｜ License OSCAT-Custom
 *                         来源文件：BASIC/ARRAY_VAR.st
 * 装配说明 (Assembly)   : 依赖件（为 R172 隔离件闭包而导入）；声明+实现体合一
 * 适配范围 (Scope)      : 仅命名规范化、去 @PROPERTIES/@KEY@ 标记；算法体保持上游原样
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-OSCATDEP ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
(* version 1.3	10. mar. 2009
programmer 	hugo
tested by		tobias

this function will calculate the variance of a given array. *)
FUNCTION_BLOCK FB_DL_Osc2ARRAYVAR

(*Group:Default*)

VAR_IN_OUT
	PT :	oscat_pt_ARRAY;
END_VAR

VAR_INPUT
	SIZE :	UINT;
END_VAR

VAR_OUTPUT
	FB_DL_Osc2ARRAYVAR :	REAL;
END_VAR

VAR
	i :	INT;
	stop :	INT;
	avg :	REAL;
END_VAR

(* at first we calualte the arithmetic average of the array *)

stop :=LIMIT_INT(1,UINT_TO_INT(size),1000);
avg := pt[1];
FOR i := 2 TO stop DO
	avg := avg + pt[i];
END_FOR;
avg := avg / INT_TO_REAL(stop);

(* in a second run we calculate the variance of the array *)

FB_DL_Osc2ARRAYVAR := EXPT(pt[1] - avg, 2.0);
FOR i := 2 TO stop DO
	FB_DL_Osc2ARRAYVAR := FB_DL_Osc2ARRAYVAR + EXPT(pt[i] - avg, 2.0);
END_FOR;
FB_DL_Osc2ARRAYVAR := FB_DL_Osc2ARRAYVAR / INT_TO_REAL(stop-1);

(* revision history
hm 	1.4.2007	rev 1.0
	function created

hm	12.12.2007	rev 1.1
	changed code for better performance

hm	16. mar. 2008	rev 1.2
	changed type of input size to uint

hm	10. mar. 2009	rev 1.3
	added type conversions for compatibility reasons
*)

END_FUNCTION_BLOCK
