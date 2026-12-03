(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFINDB
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU FINDB ｜ License MIT
 *                         来源文件：oscatBasic/FINDB.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FINDB
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=158*)
    length := LEN(STR2);
    FOR pos := LEN(STR1) - length + 1 TO 1 BY -1 DO
    	IF MID(STR1,length,pos) = STR2 THEN
    		FINDB := pos;
    		RETURN;
    	END_IF
    END_FOR
    FINDB := 0;

    (* revision history
    hm	6. oct 2006		rev 1.0
    	original version

    hm	15 dec 2007		rev 1.1
    	changed code for better performance

    hm	29. feb 2008	rev 1.2
    	added FINDB := 0 for compatibility reasons

    hm	29. mar. 2008	rev 1.3
    	changed STRING to STRING(STRING_LENGTH)
    *)

END_FUNCTION
