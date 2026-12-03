(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscDWORDTOSTRH
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU DWORD_TO_STRH ｜ License MIT
 *                         来源文件：oscatBasic/DWORD_TO_STRH.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION DWORD_TO_STRH
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=154*)
    (* read output adress to pointer *)
    pt ACCESS (ADR(DWORD_TO_STRH) + 8);
    (* wirte the closing byte for the string *)
    pt:= 0;

    (* write the 8 hex characters backwards *)
    FOR i := 1 TO 8 DO;
    	(* decrement the pointer *)
    	pt ACCESS (ADR(pt) - 1);
    	(* read the lowest order hex value *)
    	temp := DWORD_TO_BYTE(IN AND 16#0000000F);
        intTemp := BYTE_TO_USINT(temp);
    	(* convert value to hex character *)
    	IF intTemp <= 9 THEN temp := USINT_TO_BYTE(intTemp + 48); ELSE temp := USINT_TO_BYTE(intTemp + 55); END_IF
    	(* write character to output string *)
    	pt := temp;
    	(* shift IN for nect hex character *)
    	IN := SHR(IN,4);
    END_FOR


    (* code beofre rev 1.2
    FOR i := 1 TO 8 DO
    	X := DWORD_TO_BYTE(IN AND 2#1111);
    	IF X <= 9 THEN X := X + 48; ELSE X := X + 55; END_IF
    	Cx := CHR(X);
    	temp := CONCAT(Cx, temp);
    	IN := SHR(IN,4);
    END_FOR
    DWORD_TO_STRH := temp;
    *)


    (* revision history
    hm	9. jun. 2007	rev 1.0		
    	original version 

    hm	11. sep. 2007	rev 1.1
    	changed coding for compatibility with twincat, concat cannot support a function as an argument.

    hm	15. dec. 2007	rev 1.2
    	changed code for better performance

    hm	29. mar. 2008	rev 1.3
    	changed STRING to STRING(8)

    *)

END_FUNCTION
