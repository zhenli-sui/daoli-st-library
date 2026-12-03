(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFSTRINGTOMONTH
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU FSTRING_TO_MONTH ｜ License MIT
 *                         来源文件：oscatBasic/FSTRING_TO_MONTH.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FSTRING_TO_MONTH
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=162*)
    IF LANG = 0 THEN lx := cLANGUAGE_DEFAULT; ELSE lx := MIN(LANG, cLANGUAGE_LMAX); END_IF
    TRIM(MTH, MTH);
    LOWERCASE(MTH, MTH);
    CAPITALIZE(MTH, MTH);

    FOR FSTRING_TO_MONTH := 1 TO 12 DO
    	IF MTH = cMONTHS[lx, FSTRING_TO_MONTH] THEN RETURN; END_IF
    	IF MTH = cMONTHS3[lx, FSTRING_TO_MONTH] THEN RETURN; END_IF
    END_FOR

    (* since no name matched try to decode as integer *)
    FSTRING_TO_MONTH := STRING_TO_INT(MTH);




    (* revision histroy
    hm	25. sep. 2008	rev 1.0
    	original release

    hm	19. oct. 2008	rev 1.1
    	changed language setup constants

    hm	25. oct. 2008	rev 1.2
    	optimized code
    *)

END_FUNCTION
