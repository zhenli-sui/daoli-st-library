(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Osc2MD5AUX
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU MD5_AUX ｜ License OSCAT-Custom
 *                         来源文件：NETWORK/MD5_AUX.st
 * 装配说明 (Assembly)   : 依赖件（为 R172 隔离件闭包而导入）；声明+实现体合一
 * 适配范围 (Scope)      : 仅命名规范化、去 @PROPERTIES/@KEY@ 标记；算法体保持上游原样
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-OSCATDEP ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
(* version 1.0	06. dec. 2009
programmer 	ks
tested by	ks

FB_DL_Osc2MD5AUX ist ein Zusatzbaustein fr MD5_STREAM und enthlt wiederkehrende Berechnungen *)
FUNCTION FB_DL_Osc2MD5AUX:DWORD

(*Group:Default*)

VAR_INPUT
	N :	INT;
	A :	DWORD;
	B :	DWORD;
	C :	DWORD;
	D :	DWORD;
	X :	DWORD;
	U :	INT;
	T :	DWORD;
END_VAR

VAR
	w :	DWORD;
END_VAR

CASE N OF
	1: w := (B AND C) OR (NOT(B) AND D);
	2: w := (B AND D) OR (C AND NOT D);
	3: w := (B XOR C XOR D);
	4: w := (C XOR (B OR  NOT(D)));
END_CASE;

(* FB_DL_Osc2MD5AUX := B + ROL(A + w + X + T,U) *)
FB_DL_Osc2MD5AUX := UDINT_TO_DWORD(DWORD_TO_UDINT(B) + DWORD_TO_UDINT(ROL_DWORD(UDINT_TO_DWORD(DWORD_TO_UDINT(A) + DWORD_TO_UDINT(w) + DWORD_TO_UDINT(X) + DWORD_TO_UDINT(T)),U)));

(* revision history

hm	6. dec. 2009 rev 1.0
	original version

*)

END_FUNCTION
