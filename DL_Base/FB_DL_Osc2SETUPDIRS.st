(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Osc2SETUPDIRS
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU SETUP_DIRS ｜ License OSCAT-Custom
 *                         来源文件：BASIC/SETUP_DIRS.st
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 0 个（已改名）；依赖件：-
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 语法归一 (Canon)      : 多维下标 M[i][j] -> M[i, j]（RuSTy 方言差异，索引值与赋值内容零改动）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
FUNCTION_BLOCK FB_DL_Osc2SETUPDIRS

(*Group:Default*)

VAR_IN_OUT
	DIRS :	oscat_DIRS;
END_VAR

VAR
	init :	BOOL;
END_VAR

(*@KEY@: WORKSHEET
NAME: FB_DL_Osc2SETUPDIRS
IEC_LANGUAGE: ST
*)
(* Daten initialisieren *)
IF init THEN RETURN; END_IF;
init := TRUE;

(* ---- english --- *)
DIRS[1, 00] := 'N';
DIRS[1, 01] := 'NNE';
DIRS[1, 02] := 'NE';
DIRS[1, 03] := 'ENE';
DIRS[1, 04] := 'E';
DIRS[1, 05] := 'ESE';
DIRS[1, 06] := 'SE';
DIRS[1, 07] := 'SSE';
DIRS[1, 08] := 'S';
DIRS[1, 09] := 'SSW';
DIRS[1, 10] := 'SW';
DIRS[1, 11] := 'WSW';
DIRS[1, 12] := 'W';
DIRS[1, 13] := 'WNW';
DIRS[1, 14] := 'NW';
DIRS[1, 15] := 'NNW';

(* ---- german --- *)
DIRS[2, 00] := 'N';
DIRS[2, 01] := 'NNO';
DIRS[2, 02] := 'NO';
DIRS[2, 03] := 'ONO';
DIRS[2, 04] := 'O';
DIRS[2, 05] := 'OSO';
DIRS[2, 06] := 'SO';
DIRS[2, 07] := 'SSO';
DIRS[2, 08] := 'S';
DIRS[2, 09] := 'SSW';
DIRS[2, 10] := 'SW';
DIRS[2, 11] := 'WSW';
DIRS[2, 12] := 'W';
DIRS[2, 13] := 'WNW';
DIRS[2, 14] := 'NW';
DIRS[2, 15] := 'NNW';

(* ---- french --- *)
DIRS[3, 00] := 'N';
DIRS[3, 01] := 'NNO';
DIRS[3, 02] := 'NO';
DIRS[3, 03] := 'ONO';
DIRS[3, 04] := 'O';
DIRS[3, 05] := 'OSO';
DIRS[3, 06] := 'SO';
DIRS[3, 07] := 'SSO';
DIRS[3, 08] := 'S';
DIRS[3, 09] := 'SSW';
DIRS[3, 10] := 'SW';
DIRS[3, 11] := 'WSW';
DIRS[3, 12] := 'W';
DIRS[3, 13] := 'WNW';
DIRS[3, 14] := 'NW';
DIRS[3, 15] := 'NNW';
(*@KEY@: END_WORKSHEET *)
END_FUNCTION_BLOCK
