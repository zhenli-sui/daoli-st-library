(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Osc2BITOFDWORD
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU BIT_OF_DWORD ｜ License OSCAT-Custom
 *                         来源文件：BASIC/BIT_OF_DWORD.st
 * 装配说明 (Assembly)   : 依赖件（为 R172 隔离件闭包而导入）；声明+实现体合一
 * 适配范围 (Scope)      : 仅命名规范化、去 @PROPERTIES/@KEY@ 标记；算法体保持上游原样
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-OSCATDEP ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
(* version 1.2	6. jun. 2008
programmer 	hugo
tested by	tobias

this function extracts a single bit from the nth position from right (right is lowest bit)
the lowest Bit (Bit0 from in) is selected with N=0. *)
FUNCTION FC_DL_Osc2BITOFDWORD:BOOL

(*Group:Default*)

VAR_INPUT
	IN :	DWORD;
	N :	INT;
END_VAR

FC_DL_Osc2BITOFDWORD := (SHR_DWORD(in,n) AND DWORD#1) > DWORD#0;

(* old code used before rev 1.1
temp := SHR(in,n);
Bit_of_Dword := temp.0;
*)

(* revision history
hm	4. aug. 2006	rev 1.0
	original version

hm	29. feb 2008	rev 1.1
	improved performance

hm	6. jun. 2008	rev 1.2
	changes type of input N from byte to int
*)

END_FUNCTION
