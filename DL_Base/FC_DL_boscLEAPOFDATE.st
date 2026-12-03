(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscLEAPOFDATE
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU LEAP_OF_DATE ｜ License MIT
 *                         来源文件：oscatBasic/LEAP_OF_DATE.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION LEAP_OF_DATE
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=127*)
    LEAP_OF_DATE := SHL(((DATE_TO_UDINT(IDATE) + 43200) / 31557600), 30) = 16#80000000;


    (* change history

    2.10.2006		rev 1.1
    the function now calls leap_year to accomodate further accuracy.
    the function now works for any year from 1970 to 2100

    8. jan 2008		rev 1.2
    	improved code for better performance

    28. jan. 2011	rev 1.3
    	improved performance
    *)

END_FUNCTION
