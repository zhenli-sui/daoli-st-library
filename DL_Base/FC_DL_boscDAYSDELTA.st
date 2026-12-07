(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscDAYSDELTA
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU DAYS_DELTA ｜ License MIT
 *                         来源文件：oscatBasic/DAYS_DELTA.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION DAYS_DELTA
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=118*)
    IF DATE_1 > DATE_2 THEN
    	DAYS_DELTA := - UDINT_TO_DINT((DATE_TO_UDINT(DATE_1) - DATE_TO_UDINT(DATE_2)) / 86400);
    ELSE
    	DAYS_DELTA := UDINT_TO_DINT((DATE_TO_UDINT(DATE_2) - DATE_TO_UDINT(DATE_1)) / 86400);
    END_IF

    (* revision history
    hm	27. dec 2006	rev 1.0
    	original version

    hm	16.9.2007		rev 1.1
    	coorected an error in formula and changed algorithm to show positive and negative delta

    hm	22. mar. 2008	rev 1.2
    	changed output from int to dint because the total date range is 49710 days

    hm	25. jan. 2011	rev 1.3
    	improved performance
    *)

END_FUNCTION
