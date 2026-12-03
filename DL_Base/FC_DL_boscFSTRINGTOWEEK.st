(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFSTRINGTOWEEK
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU FSTRING_TO_WEEK ｜ License MIT
 *                         来源文件：oscatBasic/FSTRING_TO_WEEK.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FSTRING_TO_WEEK
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=163*)
    pos := FIND(WEEK, ',');
    WHILE pos > 0 DO
    	FSTRING_TO_WEEK := FSTRING_TO_WEEK OR SHR(BYTE#128, FSTRING_TO_WEEKDAY(MID(WEEK, pos - 1, 1), LANG));
    	WEEK := RIGHT(WEEK, LEN(WEEK) - pos);
    	pos := FIND(WEEK, ',');
    END_WHILE
    FSTRING_TO_WEEK := (FSTRING_TO_WEEK OR SHR(BYTE#128, FSTRING_TO_WEEKDAY(WEEK, LANG))) AND BYTE#127;


    (* revision histroy
    hm	18. jun. 2008	rev 1.0
    	original release

    hm	25. oct. 2008	rev 1.1
    	using language defauls and input LANG
    *)

END_FUNCTION
