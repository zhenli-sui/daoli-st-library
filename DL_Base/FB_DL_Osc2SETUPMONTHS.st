(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Osc2SETUPMONTHS
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU SETUP_MONTHS ｜ License OSCAT-Custom
 *                         来源文件：BASIC/SETUP_MONTHS.st
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 0 个（已改名）；依赖件：-
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 语法归一 (Canon)      : 多维下标 M[i][j] -> M[i, j]（RuSTy 方言差异，索引值与赋值内容零改动）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
FUNCTION_BLOCK FB_DL_Osc2SETUPMONTHS

(*Group:Default*)

VAR_IN_OUT
	MONTHS :	oscat_MONTHS;
END_VAR

VAR
	init :	BOOL;
END_VAR

(*@KEY@: WORKSHEET
NAME: FB_DL_Osc2SETUPMONTHS
IEC_LANGUAGE: ST
*)
(* Daten initialisieren *)
IF init THEN RETURN; END_IF;
init := TRUE;

(* ---- english --- *)
MONTHS[1, 01] := 'January';
MONTHS[1, 02] := 'February';
MONTHS[1, 03] := 'March';
MONTHS[1, 04] := 'April';
MONTHS[1, 05] := 'May';
MONTHS[1, 06] := 'June';
MONTHS[1, 07] := 'July';
MONTHS[1, 08] := 'August';
MONTHS[1, 09] := 'September';
MONTHS[1, 10] := 'October';
MONTHS[1, 11] := 'November';
MONTHS[1, 12] := 'December';

(* ---- german --- *)
MONTHS[2, 01] := 'Januar';
MONTHS[2, 02] := 'Februar';
MONTHS[2, 03] := 'Mrz';
MONTHS[2, 04] := 'April';
MONTHS[2, 05] := 'Mai';
MONTHS[2, 06] := 'Juni';
MONTHS[2, 07] := 'Juli';
MONTHS[2, 08] := 'August';
MONTHS[2, 09] := 'September';
MONTHS[2, 10] := 'Oktober';
MONTHS[2, 11] := 'November';
MONTHS[2, 12] := 'Dezember';

(* ---- french --- *)
MONTHS[3, 01] := 'Janvier';
MONTHS[3, 02] := 'Fvrier';
MONTHS[3, 03] := 'mars';
MONTHS[3, 04] := 'Avril';
MONTHS[3, 05] := 'Mai';
MONTHS[3, 06] := 'Juin';
MONTHS[3, 07] := 'Juillet';
MONTHS[3, 08] := 'Aot';
MONTHS[3, 09] := 'Septembre';
MONTHS[3, 10] := 'Octobre';
MONTHS[3, 11] := 'Novembre';
MONTHS[3, 12] := 'Decembre';
(*@KEY@: END_WORKSHEET *)
END_FUNCTION_BLOCK
