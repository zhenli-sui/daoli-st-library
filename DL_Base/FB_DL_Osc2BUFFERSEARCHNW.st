(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Osc2BUFFERSEARCHNW
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU BUFFER_SEARCH_NW ｜ License OSCAT-Custom
 *                         来源文件：NETWORK/BUFFER_SEARCH_NW.st
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 0 个（已改名）；依赖件：-
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
FUNCTION_BLOCK FB_DL_Osc2BUFFERSEARCHNW

(*Group:Default*)

VAR_INPUT
	SIZE :	UINT;
	STR :	oscat_STRING250;
	POS :	INT;
	IGN :	BOOL;
END_VAR

VAR_IN_OUT
	PT :	oscat_NW_BUF_LONG;
END_VAR

VAR_OUTPUT
	BUFFER_SEARCH :	INT;
END_VAR

VAR
	i :	INT;
	end :	INT;
	k :	INT;
	k2 :	INT;
	lx :	INT;
	char :	BYTE;
	chx :	BYTE;
END_VAR

(*@KEY@: WORKSHEET
NAME: FB_DL_Osc2BUFFERSEARCHNW
IEC_LANGUAGE: ST
*)
lx := LEN(str);
IF pos >= 0 AND lx > 0 THEN 
	end := UINT_TO_INT(size) - lx;
	lx := lx - 1;
	FOR i := pos TO end DO
		FOR k := 0 TO lx DO
			char := INT_TO_BYTE(GET_CHAR(str,k + 1));
			k2 := i + k;
			IF IGN THEN
				chx := TO_UPPER(pt[k2]);
			ELSE
				chx := pt[k2];
			END_IF;
			IF char <> chx THEN EXIT; END_IF;
		END_FOR;
		IF k > lx THEN
			BUFFER_SEARCH := i;
			RETURN;
		END_IF;
	END_FOR;
END_IF;
BUFFER_SEARCH := -1;

(* revision History

hm 5. mar. 2008	rev 1.0
	original version

hm	16. mar. 2008	rev 1.1
	chaged type of input size to uint

hm	13. may. 2008	rev 1.2
	changed type of pointer to array[1..32767]
	changed size of string to STRING_LENGTH

hm	12. nov. 2009	rev 1.3
	limit end to array size

hm	19. jan. 2011	rev 1.4
	return -1 if nothing found

*)
(*@KEY@: END_WORKSHEET *)
END_FUNCTION_BLOCK
