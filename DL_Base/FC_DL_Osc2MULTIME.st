(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Osc2MULTIME
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU MULTIME ｜ License OSCAT-Custom
 *                         来源文件：BASIC/MULTIME.st
 * 装配说明 (Assembly)   : 依赖件（为 R172 隔离件闭包而导入）；声明+实现体合一
 * 适配范围 (Scope)      : 仅命名规范化、去 @PROPERTIES/@KEY@ 标记；算法体保持上游原样
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-OSCATDEP ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
(* version 1.1	14 mar 2008
programmer 	hugo
tested by	tobias

multiplies a time by a real number and returns a time *)
FUNCTION FC_DL_Osc2MULTIME:TIME

(*Group:Default*)

VAR_INPUT
	T :	TIME;
	M :	REAL;
END_VAR

FC_DL_Osc2MULTIME := DWORD_TO_TIME(FC_DL_Osc2REALTODWORD2(FC_DL_Osc2DWORDTOREAL(TIME_TO_DWORD(t))*M));

(* revision history
hm		2. oct 2006	rev 1.0
	original version

hm		14. mar 2008	rev 1.1
	rounded the result after the last digit

*)

END_FUNCTION
