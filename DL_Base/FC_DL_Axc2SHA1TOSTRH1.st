(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Axc2SHA1TOSTRH1
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/aixocat/aixocat ｜ 原 POU SHA1_TO_STRH_1 ｜ License MIT
 *                         来源文件：AixOCAT-master/OSCAT/OSCAT/OSCAT/oscat_network/POUs/CO_NVERT/SHA1_TO_STRH_1.TcPOU
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 0 个（已改名）；依赖件：SHA1_TO_STRH
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_Axc2SHA1TOSTRH1 : STRING(40)
VAR_INPUT
	SHA1 : ARRAY [0..19] OF BYTE;
END_VAR
VAR
	i : INT;
	tmp : BYTE;
	pt : POINTER TO BYTE;
END_VAR
(*
version 1.1	03. dec. 2011
programmer 	ks
tested BY	ks

SHA1_TO_STRH konvertiert das SHA1 Hash Array in einen HEX-String
*)
pt := ADR(SHA1_TO_STRH); (* read output adress to pointer *)

FOR i := 0 TO 19 DO; (* write the 10 hex characters backwards *)
	tmp := SHR(SHA1[i],4);
	PT^ := tmp + SEL(tmp <= 9,87,48);
	pt := pt + 1; (* decrement the pointer *)
	tmp := SHA1[i] AND 2#1111;
	PT^ := tmp + SEL(tmp <= 9,87,48);
	pt := pt + 1; (* decrement the pointer *)
END_FOR;
pt^:= 0; (* write the closing byte for the string *)

(* revision history

ks	6. dec. 2009 rev 1.0
	original version

ks	3. dec. 2011 rev 1.1
	incorrect string size
*)
END_FUNCTION

