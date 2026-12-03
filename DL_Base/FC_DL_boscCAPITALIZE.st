(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscCAPITALIZE
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU CAPITALIZE ｜ License MIT
 *                         来源文件：oscatBasic/CAPITALIZE.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION CAPITALIZE
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=146*)
    PT ACCESS ADR(RETVAL);
    RETVAL := STR;
    L := LEN(STR);
    FOR pos := 1 TO L DO
    	IF first THEN PT := TO_UPPER(PT);	END_IF
    	(* remember in first if the next char needs to capitalized *)
    	first := PT= 32;
    	PT ACCESS (ADR(PT) + 1);
    END_FOR
    CAPITALIZE := TRUE;
    (* revision histroy
    hm		4. mar 2008	rev 1.0
    	original release

    hm	29. mar. 2008	rev 1.1
    	changed STRING to STRING(STRING_LENGTH)

    hm	20. jun. 2008	rev 1.2
    	improved performance

    *)

END_FUNCTION
