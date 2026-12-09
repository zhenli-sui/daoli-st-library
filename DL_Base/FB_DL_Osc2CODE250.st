(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Osc2CODE250
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU CODE_250 ｜ License OSCAT-Custom
 *                         来源文件：BASIC/CODE_250.st
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 0 个（已改名）；依赖件：-
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
FUNCTION_BLOCK FB_DL_Osc2CODE250

(*Group:Default*)

VAR_INPUT
	STR :	oscat_STRING250;
	POS :	INT;
END_VAR

VAR_OUTPUT
	CODE :	BYTE;
END_VAR

(*@KEY@: WORKSHEET
NAME: FB_DL_Osc2CODE250
IEC_LANGUAGE: ST
*)
IF pos < 1 OR pos > LEN(str) THEN
	CODE := BYTE#0;
	RETURN;
ELSE
    CODE := INT_TO_BYTE(GET_CHAR(STR,POS));
END_IF;

(* revision history
hm	9. mar. 2008	rev 1.0
	original version

hm	29. mar. 2008	rev 1.1
	changed STRING to STRING(STRING_LENGTH)
*)
(*@KEY@: END_WORKSHEET *)
END_FUNCTION_BLOCK
