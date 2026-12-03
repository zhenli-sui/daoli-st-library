(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscWorkWeek
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU WORK_WEEK ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（4 个：DAY_OF_WEEK, LEAP_YEAR, YEAR_BEGIN, YEAR_OF_DATE）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscDayOfWeek : INT (* Time and date *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=117 *)
	VAR_INPUT
		IDATE : DATE;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=117*)
    FC_DL_OscDayOfWeek := UDINT_TO_INT((DATE_TO_UDINT(IDATE) / 86400 + 3) MOD 7) + 1;


    (* revision history
    hm 	21.8.06 		rev 1.1
    	corrected a miscalculation

    hm	23.12.2007		rev 1.2
    	correction for step7

    hm	7. apr. 2008	rev 1.3
    	deleted unused step7 FC_DL_OscCode

    hm	7. oct. 2008	rev 1.4
    	changed name of function from weekday to FC_DL_OscDayOfWeek

    *)




END_FUNCTION

FUNCTION FC_DL_OscLeapYear : BOOL (* Time and date *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=127 *)
	VAR_INPUT
		YR : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=127*)
    FC_DL_OscLeapYear := (YR * 16384) = 0;

    (* this FC_DL_OscCode was used prior to rev 1.1

    IF YR MOD 400 = 0 THEN FC_DL_OscLeapYear := TRUE;
    ELSIF YR MOD 100 = 0 THEN FC_DL_OscLeapYear := FALSE;
    ELSIF YR MOD 4 =0 THEN FC_DL_OscLeapYear := TRUE;
    ELSE FC_DL_OscLeapYear := FALSE;
    END_IF

    *)

    (* change history

    hm 	2.10.2006		rev 1.1
    	the function now works for any year from 1970 up to 2100

    hm	1. oct 2007		rev 1.2
    	chaged FC_DL_OscCode for higher performance
    *)
END_FUNCTION

FUNCTION FC_DL_OscYearBegin : DATE (* Time and date *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=143 *)
	VAR_INPUT
		Y : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=143*)
    FC_DL_OscYearBegin := UDINT_TO_DATE((INT_TO_UDINT(Y) * 1461 - 2878169 / 4) * 86400);



    (* revision history
    hm	19. dec 2007	rev 1.0
    	original version

    hm	4. jan 2008		rev 1.1
    	formula for step7 was incorrect during leap years

    hm	7. apr. 2008	rev 1.2
    	deleted unused step7 FC_DL_OscCode
    *)

END_FUNCTION

FUNCTION FC_DL_OscYearOfDate : INT (* Time and date *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=144 *)
	VAR_INPUT
		IDATE : DATE;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=144*)
    FC_DL_OscYearOfDate := UDINT_TO_INT((DATE_TO_UDINT(IDATE) + 43200) / 31557600 + 1970);


    (* revision history
    hm	4. aug 2006		rev 1.0
    	original version

    hm	1. okt 2007		rev 1.1
    	corrected error in algorithm
    	adjustment for S7 compatibility

    hm	23.12.2007		rev 1.2
    	changed FC_DL_OscCode for better performance

    hm	7. apr. 2008	rev 1.3
    	deleted unused step7 FC_DL_OscCode

    hm	7. oct. 2008	rev 1.4
    	renamed function (year) to FC_DL_OscYearOfDate

    *)
END_FUNCTION

FUNCTION FC_DL_OscWorkWeek : INT (* Time and date *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=142 *)
	VAR_INPUT
		IDATE : DATE;
	END_VAR
	VAR
		d1 : DATE;
		w1 : INT;
		ds : UDINT;
		yr : INT;
		w31 : INT;
		w01 : INT;
		wm : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=142*)
    (* berechne den 1.1 des jahres von IDATE. *)
    yr := FC_DL_OscYearOfDate(IDATE);
    d1 := FC_DL_OscYearBegin(yr);
    (* wochentag von d1 *)
    w1 := FC_DL_OscDayOfWeek(d1);
    (* FC_DL_OscOffset des montags der eletzten KW des vorjahres *)
    (* wenn der erste tag des jahres größer als donnerstag ist dann beginnt die letzte kw am montag davor *)
    (* wenn der erste tag des jahres ein donnerstag oder kleiner ist beginnt die erste kw 2 montage davor *)
    IF w1 < 5 THEN
    	ds := DATE_TO_UDINT(d1) - INT_TO_UDINT(w1+6) * 86400;
    ELSE
    	ds := DATE_TO_UDINT(d1) - INT_TO_UDINT(w1-1) * 86400;
    END_IF

    (* kalenderwoche des eingangsdatums *)
    FC_DL_OscWorkWeek := UDINT_TO_INT((DATE_TO_UDINT(IDATE) - ds) / 604800);

    (* korrektur wenn FC_DL_OscWorkWeek = 0 *)
    IF FC_DL_OscWorkWeek = 0 THEN
    	(* FC_DL_OscWorkWeek needs to be 53 when 1.jan of the year before is thursday or dec 31. is thursday. *)
    	(* first and last weekday of a year is equal and one more day for a FC_DL_OscLeapYear. *)
    	IF w1 > 1 THEN w31 := w1 - 1; ELSE w31 := 7; END_IF
    	IF FC_DL_OscLeapYear(yr - 1) AND w31 > 1 THEN w01 := w31 - 1; ELSE w1 := 7; END_IF
    	(* if first or last day of a year is a thursday, the year has 53 weeks *)
    	FC_DL_OscWorkWeek := 52 + BOOL_TO_INT(w31 = 4 OR w01 = 4);
    ELSE
    	(* end of year calculation *)
    	(* calculated the first and last weekday *)
    	IF FC_DL_OscLeapYear(yr) THEN
    		IF w1 < 7 THEN w31 := w1 + 1; ELSE w31 := 1; END_IF
    	ELSE
    		w31 := w1;
    	END_IF
    	(* if first or last day is thursday then the year has 53 weeks otherwise only 52 *)
    	wm := 52 + BOOL_TO_INT(w31 = 4 OR w1 = 4);
    	IF FC_DL_OscWorkWeek > wm THEN FC_DL_OscWorkWeek := 1; END_IF
    END_IF



    (* revision history

    hm 	17.1.2007		rev 1.1
    	deleted unused variable yday

    hm	19. dec 2007	rev 1.2
    	changed FC_DL_OscCode for better performance
    	changed FC_DL_OscCode to comply with ISO8601

    hm	16. mar 2008	rev 1.3
    	added type conversions to avoid warnings under codesys 3.0

    hm	7. oct. 2008	rev 1.4
    	changed function year to FC_DL_OscYearOfDate
    	changed function weekday to FC_DL_OscDayOfWeek

    hm	25. oct. 2008	rev 1.5
    	optimized FC_DL_OscCode for performance
    *)
END_FUNCTION
