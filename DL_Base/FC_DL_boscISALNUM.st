(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscISALNUM
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU IS_ALNUM ｜ License MIT
 *                         来源文件：oscatBasic/IS_ALNUM.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION IS_ALNUM
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=165*)
    pt ACCESS ADR(STR);
    L := LEN(STR);
    FOR pos := 1 TO L DO
    	IF NOT (ISC_ALPHA(pt) OR ISC_NUM(pt)) THEN
    		IS_ALNUM := FALSE;
    		RETURN;
    	END_IF
        	pt ACCESS (ADR(pt) + 1);
    END_FOR
    IS_ALNUM := L > 0;


    (* revision history
    hm	29. feb 2008	rev 1.0
    	original version

    hm	29. mar. 2008	rev 1.1
    	changed STRING to STRING(STRING_LENGTH)
    *)

END_FUNCTION
