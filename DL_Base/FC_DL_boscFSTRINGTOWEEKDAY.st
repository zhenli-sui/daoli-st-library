(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFSTRINGTOWEEKDAY
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU FSTRING_TO_WEEKDAY ｜ License MIT
 *                         来源文件：oscatBasic/FSTRING_TO_WEEKDAY.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FSTRING_TO_WEEKDAY
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=164*)
    IF LANG = 0 THEN ly := cLANGUAGE_DEFAULT; ELSE ly := MIN(LANG, cLANGUAGE_LMAX); END_IF
    (* tmp needs to be calculated first otherwise find can return wrong values *)
    TRIM(WDAY, tmp);
    LOWERCASE(tmp, tmp);
    CAPITALIZE(tmp, tmp);
    FOR i := 1 TO 7 DO
    	IF cWEEKDAYS2[ly, i] = tmp THEN
    		FSTRING_TO_WEEKDAY := i;
    		RETURN;
    	END_IF
    END_FOR
    FSTRING_TO_WEEKDAY := STRING_TO_INT(WDAY);




    (* revision histroy
    hm	18. jun. 2008	rev 1.0
    	original release

    hm	18. jul. 2008	rev 1.1
    	changed nested call of left(trim()) for compatibility reasons

    hm	25. oct. 2008	rev 1.2
    	using language constants
    *)

END_FUNCTION
