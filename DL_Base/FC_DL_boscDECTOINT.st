(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscDECTOINT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU DEC_TO_INT ｜ License MIT
 *                         来源文件：oscatBasic/DEC_TO_INT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION DEC_TO_INT
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=151*)
    pt ACCESS ADR(DEC);
    stop := LEN(DEC);
    FOR i := 1 TO stop DO
    	(* read the first character and subtract 48 to get value in decimal 0 = 48 *)
    	X := pt;
        intX := BYTE_TO_USINT(X);
    	(* calculate the value of the digit *)
    	IF intX > 47 AND intX < 58 THEN
    		DEC_TO_INT := DEC_TO_INT * 10 + intX - 48;
    	ELSIF intX = 45 AND DEC_TO_INT = 0 THEN
    		sign := TRUE;
    	END_IF
    	pt ACCESS (ADR(pt) + 1);
    END_FOR
    IF sign THEN DEC_TO_INT := -DEC_TO_INT; END_IF


    (* revision histroy
    hm	20. jun. 2008	rev 1.0
    	original release

    hm	30. sep. 2008	rev 1.1
    	changed length of input string from 20 to 10
    	corrected an error where decoding of characters 8 and 9 would fail
    *)

END_FUNCTION
