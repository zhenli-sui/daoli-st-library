(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Osc2FINDCHAR
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU FIND_CHAR ｜ License OSCAT-Custom
 *                         来源文件：BASIC/FIND_CHAR.st
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 0 个（已改名）；依赖件：-
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
FUNCTION_BLOCK FB_DL_Osc2FINDCHAR

(*Group:Default*)

VAR_INPUT
	STR :	STRING;
	POS :	INT;
END_VAR

VAR_OUTPUT
	FB_DL_Osc2FINDCHAR :	INT;
END_VAR

VAR
	EXT_ASCII :	BOOL;
	X :	INT;
	stop :	INT;
	i :	INT;
END_VAR

(*@KEY@: WORKSHEET
NAME: FB_DL_Osc2FINDCHAR
IEC_LANGUAGE: ST
*)
EXT_ASCII := SETUP_EXTENDED_ASCII(FALSE);

stop := LEN(str);
FOR i := MAX(pos,1) TO stop DO;
    X := GET_CHAR(str,i);
	IF X > 31 AND ((EXT_ASCII AND X <> 127) OR (NOT EXT_ASCII AND X < 127)) THEN
		FB_DL_Osc2FINDCHAR := i;
		RETURN;
	END_IF;
END_FOR;
FB_DL_Osc2FINDCHAR := 0;

(* revision history
hm	29. feb 2008	rev 1.0
	original version

hm	26. mar. 2008	rev 1.1
	char will now accept extended ascii

hm	29. mar. 2008	rev 1.2
	changed STRING to STRING(STRING_LENGTH)

hm	19. oct. 2008	rev 1.3
	changes setup constants
*)
(*@KEY@: END_WORKSHEET *)
END_FUNCTION_BLOCK
