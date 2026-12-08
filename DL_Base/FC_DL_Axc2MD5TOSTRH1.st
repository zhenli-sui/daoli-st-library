(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Axc2MD5TOSTRH1
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/aixocat/aixocat ｜ 原 POU MD5_TO_STRH_1 ｜ License MIT
 *                         来源文件：AixOCAT-master/OSCAT/OSCAT/OSCAT/oscat_network/POUs/CO_NVERT/MD5_TO_STRH_1.TcPOU
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 0 个（已改名）；依赖件：MD5_TO_STRH
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_Axc2MD5TOSTRH1 : STRING(32)
VAR_INPUT
	MD5 : ARRAY [0..15] OF BYTE;
END_VAR
VAR
	i : INT;
	tmp : BYTE;
	pt : POINTER TO BYTE;
END_VAR
(*
version 1.0	06. dec. 2009
programmer 	ks
tested BY	ks

MD5_TO_STRH konvertiert das MD5 Hash Array in einen HEX-String
*)
pt := ADR(MD5_TO_STRH); (* read output adress to pointer *)

FOR i := 0 TO 15 DO; (* write the 8 hex characters backwards *)
	tmp := SHR(MD5[i],4);
	PT^ := tmp + SEL(tmp <= 9,87,48);
	pt := pt + 1; (* decrement the pointer *)
	tmp := MD5[i] AND 2#1111;
	PT^ := tmp + SEL(tmp <= 9,87,48);
	pt := pt + 1; (* decrement the pointer *)
END_FOR;
pt^:= 0; (* write the closing byte for the string *)

(* revision history

ks	6. dec. 2009 rev 1.0
	original version

*)
END_FUNCTION

