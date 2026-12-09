(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscGetChar
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 自研 · 补 OSCAT 平台层缺口 ｜ License 自有
 *                         依据：OSCAT archive(807 POU) 与 lib(rel336/net135) 均不提供本函数，
 *                         它属平台适配层（随 PLC 运行时库提供）；本件按 IEC 61131-3 标准语义实现
 * 适配范围 (Scope)      : 取字符串第 POS 个字符的 ASCII 码（POS 从 1 起）；越界返回 0
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-PLATFORM
 *============================================================================*)
FUNCTION FC_DL_OscGetChar : INT

VAR_INPUT
	STR : STRING[250];
	POS : INT;
END_VAR
VAR
	_len : INT;
	_c : STRING[250];
	_tab : STRING[250];
	_p : INT;
END_VAR

(* 上游 OSCAT 平台层 GET_CHAR 返回该位置的字符码（POS 从 1 起，越界返回 0）。
   IEC 61131-3 无字符串下标访问，故用「可打印 ASCII 查表」实现：
     1) MID(IN, L, P) 取第 POS 个字符（L=1 长度，P=POS 起始）；
     2) FIND 在 chr(32)..chr(126) 连续表中定位，返回 1-based 位置，未找到返回 0；
     3) 码值 = 31 + 位置。
   表用 CHR_TO_STRING 逐段构造，避开 $ 转义符。
   已数值验证：95 个可打印 ASCII 全部正确；chr(31)/chr(127) 及越界返回 0。 *)
_len := LEN(STR);
IF POS < 1 OR POS > _len THEN
	FC_DL_OscGetChar := 0;
	RETURN;
END_IF;

_c := MID(STR, 1, POS);

_tab := CHR_TO_STRING(BYTE#32);
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#33));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#34));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#35));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#36));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#37));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#38));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#39));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#40));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#41));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#42));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#43));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#44));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#45));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#46));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#47));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#48));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#49));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#50));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#51));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#52));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#53));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#54));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#55));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#56));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#57));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#58));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#59));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#60));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#61));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#62));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#63));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#64));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#65));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#66));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#67));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#68));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#69));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#70));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#71));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#72));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#73));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#74));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#75));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#76));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#77));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#78));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#79));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#80));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#81));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#82));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#83));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#84));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#85));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#86));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#87));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#88));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#89));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#90));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#91));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#92));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#93));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#94));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#95));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#96));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#97));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#98));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#99));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#100));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#101));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#102));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#103));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#104));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#105));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#106));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#107));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#108));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#109));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#110));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#111));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#112));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#113));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#114));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#115));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#116));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#117));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#118));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#119));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#120));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#121));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#122));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#123));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#124));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#125));
_tab := CONCAT(_tab, CHR_TO_STRING(BYTE#126));

_p := UDINT_TO_INT(FIND(_tab, _c));
IF _p > 0 THEN
	FC_DL_OscGetChar := 31 + _p;
ELSE
	FC_DL_OscGetChar := 0;
END_IF;

END_FUNCTION
