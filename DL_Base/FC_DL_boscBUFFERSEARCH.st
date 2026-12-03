(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscBUFFERSEARCH
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU BUFFER_SEARCH ｜ License MIT
 *                         来源文件：oscatBasic/BUFFER_SEARCH.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION BUFFER_SEARCH
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=481*)
    ps ACCESS ADR(STR);
    lx := LEN(STR);
    end := MIN(SIZE - lx, SIZE - 1);
    lx := lx - 1;
    FOR i := POS TO end DO
    	FOR k := 0 TO lx DO
    		IF IGN THEN chx := TO_UPPER(PT[i+k]); ELSE chx := PT[i+k]; END_IF
    		IF ps[k] <> chx THEN EXIT; END_IF
    	END_FOR
    	IF k > lx THEN
    		BUFFER_SEARCH := i;
    		RETURN;
    	END_IF
    END_FOR
    BUFFER_SEARCH := -1;


    (* revision History

    hm 5. mar. 2008	rev 1.0
    	original version

    hm	16. mar. 2008	rev 1.1
    	chaged type of input SIZE to uint

    hm	13. may. 2008	rev 1.2
    	changed type of pointer to array[1..32767]
    	changed SIZE of string to STRING_LENGTH

    hm	12. nov. 2009	rev 1.3
    	limit end to array SIZE

    hm	25. jan. 2011	rev 1.4
    	IGN = True will now ignore case
    	return -1 if nothing found
    *)

END_FUNCTION
