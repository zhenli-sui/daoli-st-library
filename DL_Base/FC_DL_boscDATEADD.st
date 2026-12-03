(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscDATEADD
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU DATE_ADD ｜ License MIT
 *                         来源文件：oscatBasic/DATE_ADD.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION DATE_ADD
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=115*)
    DATE_ADD := UDINT_TO_DATE(DATE_TO_UDINT(IDATE) + INT_TO_UDINT(D + W * 7) * UDINT#86400);
    yr := Y + YEAR_OF_DATE(DATE_ADD);
    mo := M + MONTH_OF_DATE(DATE_ADD);
    dm := DAY_OF_MONTH(DATE_ADD);
    WHILE mo > 12 DO
    	mo := mo - 12;
    	yr := yr + 1;
    END_WHILE
    WHILE mo < 1 DO
    	mo := mo + 12;
    	yr := yr - 1;
    END_WHILE
    DATE_ADD := SET_DATE(yr, mo, dm);


    (* revision history

    hm 27.12.2006	rev 1.0
    	nrw module

    hm 12.4.2007		rev 1.1
    	corrected an error while date would be incorrect when year  = 0

    hm	1.11.2007		rev 1.2
    	added int_to_dword stetements to avoid possible overrun with möller ecp4

    hm	22. mar. 2008	rev 1.3
    	fixed some bugs when month was negative

    hm	7. oct. 2008	rev 1.4
    	changed function year to year_of_date
    	changed function month to month_of_date

    hm	29. mar. 2009	rev 1.5
    	improved performance

    hm	27. jan. 2011	rev 1.6
    	faster code

    hm	2. feb. 2011		rev 1.7
    	fixed an error, weeks not calculated

    hm	22. mar. 2011	rev 1.8
    	fixed an error in formula
    *)

END_FUNCTION
