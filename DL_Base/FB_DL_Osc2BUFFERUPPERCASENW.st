(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Osc2BUFFERUPPERCASENW
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU _BUFFER_UPPERCASE_NW ｜ License OSCAT-Custom
 *                         来源文件：NETWORK/_BUFFER_UPPERCASE_NW.st
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 0 个（已改名）；依赖件：-
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
FUNCTION_BLOCK FB_DL_Osc2BUFFERUPPERCASENW

(*Group:Default*)

VAR_INPUT
	SIZE :	UINT;
END_VAR

VAR_OUTPUT
	_BUFFER_UPPERCASE :	BOOL;
END_VAR

VAR_IN_OUT
	PT :	oscat_NW_BUF_LONG;
END_VAR

VAR
	pos :	INT;
	size2 :	INT;
END_VAR

(*@KEY@: WORKSHEET
NAME: FB_DL_Osc2BUFFERUPPERCASENW
IEC_LANGUAGE: ST
*)
pos := 0;
size2 := UINT_TO_INT(SIZE);

WHILE pos < size2 DO
	PT[pos] := TO_UPPER(PT[pos]);
	pos := pos + 1;
END_WHILE;

_BUFFER_UPPERCASE := TRUE;

(* revision History
hm 	20. jan. 2011	rev 1.0
	original version

*)
(*@KEY@: END_WORKSHEET *)
END_FUNCTION_BLOCK
