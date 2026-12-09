(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Osc2DWORDOFBYTE
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU DWORD_OF_BYTE ｜ License OSCAT-Custom
 *                         来源文件：BASIC/DWORD_OF_BYTE.st
 * 装配说明 (Assembly)   : 依赖件（为 R172 隔离件闭包而导入）；声明+实现体合一
 * 适配范围 (Scope)      : 仅命名规范化、去 @PROPERTIES/@KEY@ 标记；算法体保持上游原样
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-OSCATDEP ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
(* version 1.3	18. jul. 2009
programmer 	hugo
tested by	tobias

this function creates a Dword from 4 individual bytes *)
FUNCTION FC_DL_Osc2DWORDOFBYTE:DWORD

(*Group:Default*)

VAR_INPUT
	B3 :	BYTE;
	B2 :	BYTE;
	B1 :	BYTE;
	B0 :	BYTE;
END_VAR

FC_DL_Osc2DWORDOFBYTE := SHL(SHL(SHL(BYTE_TO_DWORD(B3),8) OR BYTE_TO_DWORD(B2),8) OR BYTE_TO_DWORD(B1),8) OR BYTE_TO_DWORD(B0);

(* revision history
hm	24. jan 2007	rev 1.0
	original version

hm 2. jan 2008	rev 1.1
	inproved performance

hm	23. apr. 2008	rev 1.2
	reverse order of inputs to be more logical

hm	18. jul. 2009	rev 1.3
	added type conversions for compatibility reasons
*)

END_FUNCTION
