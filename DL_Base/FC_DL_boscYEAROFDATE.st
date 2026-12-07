(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscYEAROFDATE
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU YEAR_OF_DATE ｜ License MIT
 *                         来源文件：oscatBasic/YEAR_OF_DATE.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION YEAR_OF_DATE
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=144*)
    YEAR_OF_DATE := UDINT_TO_INT((DATE_TO_UDINT(IDATE) + 43200) / 31557600 + 1970);


    (* revision history
    hm	4. aug 2006		rev 1.0
    	original version

    hm	1. okt 2007		rev 1.1
    	corrected error in algorithm
    	adjustment for S7 compatibility

    hm	23.12.2007		rev 1.2
    	changed code for better performance

    hm	7. apr. 2008	rev 1.3
    	deleted unused step7 code

    hm	7. oct. 2008	rev 1.4
    	renamed function (year) to YEAR_OF_DATE

    *)

END_FUNCTION
