(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscSunMidday
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU SUN_MIDDAY ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（2 个：DAY_OF_YEAR, HOUR_TO_TOD）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscDayOfYear : INT (* Time and date *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=117 *)
	VAR_INPUT
		IDATE : DATE;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=117*)
    FC_DL_OscDayOfYear := UDINT_TO_INT((DATE_TO_UDINT(IDATE) / UDINT#86400) MOD UDINT#1461);
    IF FC_DL_OscDayOfYear > 729 THEN
    	IF FC_DL_OscDayOfYear > 1095 THEN FC_DL_OscDayOfYear := FC_DL_OscDayOfYear - 1095; ELSE FC_DL_OscDayOfYear := FC_DL_OscDayOfYear - 729; END_IF
    ELSIF FC_DL_OscDayOfYear > 364 THEN
    	FC_DL_OscDayOfYear := FC_DL_OscDayOfYear - 364;
    ELSE
    	FC_DL_OscDayOfYear := FC_DL_OscDayOfYear + 1;
    END_IF


    (*
    FC_DL_OscDayOfYear := DWORD_TO_INT((DATE_TO_DWORD(IDATE) - DATE_TO_DWORD(FC_DL_OscYearBegin(FC_DL_OscYearOfDate(IDATE)))) / 86400) + 1;
    *)


    (* revivision history
    hm	4. aug. 2007		rev 1.0
    	original version

    hm	1. oct. 2007		rev 1.1
    	added compatibility to STEP7

    hm	4. jan. 2008		rev 1.2
    	changed FC_DL_OscCode for better performance

    hm	7. oct. 2008		rev 1.3
    	changed name of function year to FC_DL_OscYearOfDate

    hm	28. jan. 2011	rev 1.4
    	improved FC_DL_OscCode
    *)
END_FUNCTION

FUNCTION FC_DL_OscHourToTod : TIME_OF_DAY (* Time and date *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=125 *)
	VAR_INPUT
		IN : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=125*)
    FC_DL_OscHourToTod := DWORD_TO_TOD(REAL_TO_DWORD(IN * 3600000));


    (* revision history
    hm	4. aug. 2006	rev 1.0
    	original version

    hm	14. mar. 2008	rev 1.1
    	rounded the input after the last digit

    hm	24. feb. 2009	rev 1.2
    	changed input to IN
    *)
END_FUNCTION

FUNCTION FC_DL_OscSunMidday : TIME_OF_DAY (* Time and date *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=138 *)
	VAR_INPUT
		LON : REAL;
		UTC : DATE;
	END_VAR
	VAR
		T : REAL;
		FC_DL_OscOffset : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=138*)
    T := INT_TO_REAL(FC_DL_OscDayOfYear(UTC));
    FC_DL_OscOffset := -0.1752 * SIN(0.033430 * T + 0.5474) - 0.1340 * SIN(0.018234 * T - 0.1939);
    FC_DL_OscSunMidday := FC_DL_OscHourToTod(12.0 - FC_DL_OscOffset - LON * 0.0666666666666);


    (* revision history

    hm	26. jan. 2011	rev 1.0
    	initial release

    *)
END_FUNCTION
