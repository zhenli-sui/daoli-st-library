(*==============================================================================
 * 组件名称 (Component)  : FC_DL_APLCSHA1TOSTRH
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/cangkui/AutoPLC ｜ 原 POU SHA1_TO_STRH ｜ License MIT
 *                         来源文件：data/rag_data/st/st_case_code/SHA1_TO_STRH.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-APLC
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION SHA1_TO_STRH : string
VAR_INPUT
    SHA1: ARRAY[0..19] OF BYTE;
END_VAR

VAR
    i: INT;
    tmp: BYTE;
    pt: POINTER TO BYTE;
END_VAR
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
