(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Osc2SETDATE
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU SET_DATE ｜ License OSCAT-Custom
 *                         来源文件：BASIC/SET_DATE.st
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 0 个（已改名）；依赖件：-
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
FUNCTION FC_DL_Osc2SETDATE:UDINT

(*Group:default*)

VAR_INPUT
	YEAR :	INT;
	MONTH :	INT;
	DAY :	INT;
END_VAR

VAR
	count :	INT;
END_VAR

(*@KEY@: WORKSHEET
NAME: FC_DL_Osc2SETDATE
IEC_LANGUAGE: ST
*)
IF month > 2 THEN
	count := (month - 1) * 30;
	IF month > 7 THEN
		count := count + DWORD_TO_INT(SHR_DWORD(DINT_TO_DWORD(INT_TO_DINT(month) - INT_TO_DINT(3)),1));
	ELSE
		count := count + DWORD_TO_INT(SHR_DWORD(DINT_TO_DWORD(INT_TO_DINT(month) - INT_TO_DINT(4)),1));
	END_IF;
	(* chech for leap year and add one day if true *)
	IF SHL_WORD(INT_TO_WORD(year),14) = WORD#0 THEN
		count := count + 1;
	END_IF;
ELSE
	count := (month - 1) * 31;
END_IF;
FC_DL_Osc2SETDATE := (_INT_TO_UDINT(count + day - 1) + DWORD_TO_UDINT(SHR(UDINT_TO_DWORD(_INT_TO_UDINT(year) * UDINT#1461 - UDINT#2878169), 2))) * UDINT#86400;

(* revision history
hm	4. aug. 2006	rev 1.0
	original version

hm	19 sep. 2007	rev 1.1
	use function leap_year to calculate leap year, more exceptions are handled

hm	1. okt	2007	rev 1.2
	added compatibility to step7

hm	16.dec 2007		rev 1.3
	changed code to improove performance

hm	3. jan. 2008	rev 1.4
	further improvements in performance

hm	16. mar. 2008	rev 1.5
	added type conversions to avoid warnings under codesys 3.0

hm	7. apr. 2008	rev 1.6
	deleted unused step7 code

hm	14. oct. 2008	rev 1.7
	optimized code for better performance

hm	25. oct. 2008	rev 2.0
	new code using setup constants

hm	16. nov. 2008	rev 2.1
	added typecasts to avoid warnings

hm	22. jan. 2011	rev 2.2
	improved performance

hm	29. dec. 2011	rev 2.3
	improved performance
*)

(*@KEY@: END_WORKSHEET *)
END_FUNCTION
