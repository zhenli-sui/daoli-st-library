(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscDAYOFMONTH
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU DAY_OF_MONTH ｜ License MIT
 *                         来源文件：oscatBasic/DAY_OF_MONTH.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION DAY_OF_MONTH
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=116*)
    (* calculate the day in the year *)
    DAY_OF_MONTH := DAY_OF_YEAR(IDATE);
    (* leap will be set to one for a leap year *)
    leap := BOOL_TO_INT(LEAP_OF_DATE(IDATE));
    (* if leap year deduct one from the days of the year *)
    DAY_OF_MONTH := DAY_OF_MONTH - leap;
    (* search if we are in month december to march ? *)
    IF DAY_OF_MONTH > cMTH_OFS[9] THEN
    	IF DAY_OF_MONTH > cMTH_OFS[11] THEN
    		IF DAY_OF_MONTH > cMTH_OFS[12] THEN
    			DAY_OF_MONTH := DAY_OF_MONTH - cMTH_OFS[12];
    		ELSE
    			DAY_OF_MONTH := DAY_OF_MONTH - cMTH_OFS[11];
    		END_IF
    	ELSE
    		IF DAY_OF_MONTH > cMTH_OFS[10] THEN
    			DAY_OF_MONTH := DAY_OF_MONTH - cMTH_OFS[10];
    		ELSE
    			DAY_OF_MONTH := DAY_OF_MONTH - cMTH_OFS[9];
    		END_IF
    	END_IF
    ELSIF DAY_OF_MONTH > cMTH_OFS[5] THEN
    	IF DAY_OF_MONTH > cMTH_OFS[7] THEN
    		IF DAY_OF_MONTH > cMTH_OFS[8] THEN
    			DAY_OF_MONTH := DAY_OF_MONTH - cMTH_OFS[8];
    		ELSE
    			DAY_OF_MONTH := DAY_OF_MONTH - cMTH_OFS[7];
    		END_IF
    	ELSE
    		IF DAY_OF_MONTH > cMTH_OFS[6] THEN
    			DAY_OF_MONTH := DAY_OF_MONTH - cMTH_OFS[6];
    		ELSE
    			DAY_OF_MONTH := DAY_OF_MONTH - cMTH_OFS[5];
    		END_IF
    	END_IF
    ELSIF DAY_OF_MONTH > cMTH_OFS[3] THEN
    	IF DAY_OF_MONTH > cMTH_OFS[4] THEN
    		DAY_OF_MONTH := DAY_OF_MONTH - cMTH_OFS[4];
    	ELSE
    		DAY_OF_MONTH := DAY_OF_MONTH - cMTH_OFS[3];
    	END_IF
    ELSE
    	(* since now we must be in february or january we need to add leap again *)
    	DAY_OF_MONTH := DAY_OF_MONTH + leap;
    	IF DAY_OF_MONTH > cMTH_OFS[2] THEN DAY_OF_MONTH := DAY_OF_MONTH - cMTH_OFS[2]; END_IF
    	(* since nothing was true before, DAY_OF_MONTH must already be good *)
    END_IF


    (*
    Revision history

    hm 22.1.2007		rev 1.1
    	deleted unused variable day_in_year and day_in_year_begin

    hm	1. okt 2007	rev 1.2
    	changed code to use day_of_year and leap_of_date
    	added compatibility to STEP7

    hm	8. oct 2007	rev 1.3
    	deleted unused variable yr

    hm	8. jan 2008	rev 1.4
    	improved performance

    hm	25. oct. 2008	rev 2.0
    	new code using setup constants

    hm	10. mar. 2009	rev 2.1
    	removed nested comments

    *)

END_FUNCTION
