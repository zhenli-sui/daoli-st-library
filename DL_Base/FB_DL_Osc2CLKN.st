(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Osc2CLKN
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU CLK_N ｜ License OSCAT-Custom
 *                         来源文件：BASIC/CLK_N.st
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 0 个（已改名）；依赖件：-
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
FUNCTION_BLOCK FB_DL_Osc2CLKN

(*Group:Default*)

VAR_INPUT
	N :	INT;
END_VAR

VAR_OUTPUT
	Q :	BOOL;
END_VAR

VAR
	T_PLC_MS :	T_PLC_MS;
	edge :	BOOL;
	clk :	BOOL;
END_VAR

(*@KEY@: WORKSHEET
NAME: FB_DL_Osc2CLKN
IEC_LANGUAGE: ST
*)
T_PLC_MS();
clk := BIT_OF_DWORD(SHR(UDINT_TO_DWORD(T_PLC_MS.T_PLC_MS),N),0);
Q := clk XOR edge;
edge := clk;

(* revision history
hm	16. dec 2007		rev 1.0
	original version

*)
(*@KEY@: END_WORKSHEET *)
END_FUNCTION_BLOCK
