(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFINDCHAR
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU FIND_CHAR ｜ License MIT
 *                         来源文件：oscatBasic/FIND_CHAR.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FIND_CHAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=156*)
    pt ACCESS ADR(STR);
    stop := LEN(STR);
    FOR i := MAX(POS,1) TO stop DO;
    	X := pt[i];
    	IF X > 31 AND ((cEXTENDED_ASCII AND X <> 127) OR (NOT cEXTENDED_ASCII AND X < 127)) THEN
    		FIND_CHAR := i;
    		RETURN;
    	END_IF
    END_FOR
    FIND_CHAR := 0;


    (* revision history
    hm	29. feb 2008	rev 1.0
    	original version

    hm	26. mar. 2008	rev 1.1
    	char will now accept extended ascii

    hm	29. mar. 2008	rev 1.2
    	changed STRING to STRING(STRING_LENGTH)

    hm	21. oct. 2008	rev 1.3
    	changes setup constants
    	optimized code
    *)

END_FUNCTION
