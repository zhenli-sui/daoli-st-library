(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Osc2SETUPCHARNAMES
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU SETUP_CHARNAMES ｜ License OSCAT-Custom
 *                         来源文件：BASIC/SETUP_CHARNAMES.st
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 0 个（已改名）；依赖件：-
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
FUNCTION_BLOCK FB_DL_Osc2SETUPCHARNAMES

(*Group:Default*)

VAR_IN_OUT
	CHARNAMES :	oscat_CHARNAMES;
END_VAR

VAR
	init :	BOOL;
END_VAR

(*@KEY@: WORKSHEET
NAME: FB_DL_Osc2SETUPCHARNAMES
IEC_LANGUAGE: ST
*)
(* Daten initialisieren *)
IF init THEN RETURN; END_IF;

init := TRUE;

CHARNAMES[01] := ';"&quot;&&amp;<&lt;>&gt;&euro;&nbsp;&iexcl;&cent;&pound;&curren;&yen;';
CHARNAMES[02] := ';&brvbar;&sect;&uml;&copy;&ordf;&laquo;&not;&shy;&reg;&macr;&deg;';
CHARNAMES[03] := ';&plusmn;&sup2;&sup3;&acute;&micro;&para;&middot;&cedil;&sup1;&ordm;';
CHARNAMES[04] := ';&raquo;&frac14;&frac12;&frac34;&iquest;&Agrave;&Aacute;&Acirc;&Atilde;';
CHARNAMES[05] := ';&Auml;&Aring;&AElig;&Ccedil;&Egrave;&Eacute;&Ecirc;&Euml;&Igrave;';
CHARNAMES[06] := ';&Iacute;&Icirc;&Iuml;&ETH;&Ntilde;&Ograve;&Oacute;&Ocirc;&Otilde;';
CHARNAMES[07] := ';&Ouml;&times;&Oslash;&Ugrave;&Uacute;&Ucirc;&Uuml;&Yacute;&THORN;';
CHARNAMES[08] := ';&szlig;&agrave;&aacute;&acirc;&atilde;&auml;&aring;&aelig;&ccedil;';
CHARNAMES[09] := ';&egrave;&eacute;&ecirc;&euml;&igrave;&iacute;&icirc;&iuml;&eth;';
CHARNAMES[10] := ';&ntilde;&ograve;&oacute;&ocirc;&otilde;&ouml;&divide;&oslash;&ugrave;';
CHARNAMES[11] := ';&uacute;&ucirc;&uuml;&yacute;&thorn;&yuml;';
(*@KEY@: END_WORKSHEET *)
END_FUNCTION_BLOCK
