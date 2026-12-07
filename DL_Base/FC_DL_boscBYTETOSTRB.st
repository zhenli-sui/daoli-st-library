(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscBYTETOSTRB
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU BYTE_TO_STRB ｜ License MIT
 *                         来源文件：oscatBasic/BYTE_TO_STRB.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION BYTE_TO_STRB
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=145*)
    (* pointer für die ausgabe ermitteln *)
    pt ACCESS ADR(RETVAL);
    (* die 8 ausgabecharacter ermitteln und schreiben *)
    FOR i := 1 TO 8 DO
    	pt := USINT_TO_BYTE(BOOL_TO_USINT(IN.7) + 48);
    	IN := SHL(IN,1);
    	pt ACCESS (ADR(pt) + 1);
    END_FOR

    (* der ausgabestring muss noch mit 0 abgeschlossen werden *)
    pt := 0;
    
    BYTE_TO_STRB := TRUE;

    (* code before rev 1.1
    FOR i := 1 TO 8 DO
    	IF IN.0 = 0 THEN temp := CONCAT('0', temp); ELSE temp := CONCAT('1', temp); END_IF
    	IN := SHR(IN, 1);
    END_FOR
    BYTE_TO_STRB := temp;
    *)


    (* revision history

    hm		9.6.2007	rev 1.0		
    	original version 

    hm	15. dec 2007	rev 1.1
    	inprooved code for higher performance

    hm	29. mar. 2008	rev 1.2
    	changed STRING to STRING(8)

    hm	20. jun. 2008	rev 1.3
    	performance improvement

    *)

END_FUNCTION
