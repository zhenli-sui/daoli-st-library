(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Osc2INSERT250
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU _INSERT250 ｜ License OSCAT-Custom
 *                         来源文件：BASIC/_INSERT250.st
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 0 个（已改名）；依赖件：-
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
FUNCTION_BLOCK FB_DL_Osc2INSERT250

(*Group:Default*)

VAR_INPUT
	IN1 :	oscat_STRING250;(*Eingangszeichenfolge*)
	IN2 :	oscat_STRING250;(*Einfgestring*)
	P :	INT;(*Einfgeposition*)
END_VAR

VAR_OUTPUT
	_INSERT :	oscat_STRING250;(*Ergebnis*)
END_VAR

VAR
	size :	INT;
END_VAR

(*@KEY@: WORKSHEET
NAME: FB_DL_Osc2INSERT250
IEC_LANGUAGE: ST
*)
size := LEN(IN1);
IF size + LEN(IN2) <= 250 THEN
    P := LIMIT(0,P,size);
    IF P = 0 THEN
        _INSERT := CONCAT(IN2,IN1);
    ELSE
        _INSERT := INSERT(IN1, IN2, P);
    END_IF;
END_IF;

(*@KEY@: END_WORKSHEET *)
END_FUNCTION_BLOCK
