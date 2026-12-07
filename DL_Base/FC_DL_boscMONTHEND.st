(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscMONTHEND
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU MONTH_END ｜ License MIT
 *                         来源文件：oscatBasic/MONTH_END.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION MONTH_END
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=130*)
    MONTH_END := UDINT_TO_DATE(DATE_TO_UDINT(SET_DATE(YEAR_OF_DATE(IDATE),MONTH_OF_DATE(IDATE)+1,1)) - 86400);



    (* revision history
    hm	15. jun. 2008	rev 1.0
    	original version	

    hm	7. oct. 2008	rev 1.1
    	changed function year to year_of_date
    	changed function month to month_of_date

    *)

END_FUNCTION
