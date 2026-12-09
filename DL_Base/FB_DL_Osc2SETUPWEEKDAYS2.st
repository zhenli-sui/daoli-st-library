(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Osc2SETUPWEEKDAYS2
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU SETUP_WEEKDAYS2 ｜ License OSCAT-Custom
 *                         来源文件：BASIC/SETUP_WEEKDAYS2.st
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 0 个（已改名）；依赖件：-
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 语法归一 (Canon)      : 多维下标 M[i][j] -> M[i, j]（RuSTy 方言差异，索引值与赋值内容零改动）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
FUNCTION_BLOCK FB_DL_Osc2SETUPWEEKDAYS2

(*Group:Default*)

VAR_IN_OUT
	WEEKDAYS2 :	oscat_WEEKDAYS2;
END_VAR

VAR
	init :	BOOL;
END_VAR

(*@KEY@: WORKSHEET
NAME: FB_DL_Osc2SETUPWEEKDAYS2
IEC_LANGUAGE: ST
*)
(* Daten initialisieren *)
IF init THEN RETURN; END_IF;
init := TRUE;

(* ---- english --- *)
WEEKDAYS2[1, 01] := 'Mo';
WEEKDAYS2[1, 02] := 'Tu';
WEEKDAYS2[1, 03] := 'We';
WEEKDAYS2[1, 04] := 'Th';
WEEKDAYS2[1, 05] := 'Fr';
WEEKDAYS2[1, 06] := 'Sa';
WEEKDAYS2[1, 07] := 'Su';

(* ---- german --- *)
WEEKDAYS2[2, 01] := 'Mo';
WEEKDAYS2[2, 02] := 'Di';
WEEKDAYS2[2, 03] := 'Mi';
WEEKDAYS2[2, 04] := 'Do';
WEEKDAYS2[2, 05] := 'Fr';
WEEKDAYS2[2, 06] := 'Sa';
WEEKDAYS2[2, 07] := 'So';

(* ---- french --- *)
WEEKDAYS2[3, 01] := 'Lu';
WEEKDAYS2[3, 02] := 'Ma';
WEEKDAYS2[3, 03] := 'Me';
WEEKDAYS2[3, 04] := 'Je';
WEEKDAYS2[3, 05] := 'Ve';
WEEKDAYS2[3, 06] := 'Sa';
WEEKDAYS2[3, 07] := 'Di';
(*@KEY@: END_WORKSHEET *)
END_FUNCTION_BLOCK
