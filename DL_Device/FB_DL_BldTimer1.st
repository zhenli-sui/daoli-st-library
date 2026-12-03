(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BldTimer1
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU TIMER_1 ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（2 个：DAY_OF_WEEK, TIMECHECK）、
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

FUNCTION FC_DL_OscTimecheck : BOOL (* Time and date *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=141 *)
	VAR_INPUT
		TD : TIME_OF_DAY;
		START : TIME_OF_DAY;
		STOP : TIME_OF_DAY;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=141*)
    IF STOP < START THEN
    	FC_DL_OscTimecheck := START <= TD OR TD < STOP;
    ELSE
    	FC_DL_OscTimecheck := START <= TD AND TD < STOP;
    END_IF



    (* revision history
    hm 19. jul. 2009	rev 1.0
    	original release

    *)
END_FUNCTION

FUNCTION_BLOCK FB_DL_BldTimer1 (* Electrical *)(* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=60 *)
    VAR_INPUT 
        E : BOOL := TRUE;
        DTI : DT;
        START : TOD;
        DURATION : TIME;
        DAY : BYTE := 2#1111111;
    END_VAR
    VAR_OUTPUT 
        Q : BOOL;
        STOP : TIME;
    END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=60*)
    IF E THEN
    	STOP := TOD_TO_TIME(START) + DURATION;
    	IF STOP > T#24h THEN STOP := STOP - T#24h; END_IF
    	Q := FC_DL_OscTimecheck(DT_TO_TOD(DTI), START, TIME_TO_TOD(STOP)) AND (SHR(BYTE#128, FC_DL_OscDayOfWeek(DT_TO_DATE(DTI))) AND DAY) > BYTE#0;
    ELSE
    	Q := FALSE; (* clear output when E is not true *)
    END_IF


    (*
    1.12.2006 hm		rev 1.1
    	corrected an error with pulse width = 0.

    25.12.2006 hm		rev 1.2
    	corrected an error when timer overflows.

    14.apr 2007 hm		rev 1.3
    	corrected an error while while output would not go active when START year would be 1970.
    	increase accuracy by checking every 100ms
    	added init section to compensate for timer overflow

    15.9.2007 hm		rev 1.4
    	replaced Time() with FC_DL_OscTPlcMs for compatibility and performance reasons

    hm	1. okt 2007		rev 1.5
    	corrected an error while output would not stay active over midnight.

    hm	17. jan 2008	rev 1.6
    	New FC_DL_OscCode with better performance  
    	Output is now only active during the time of DAY it is supposed to 
    	no pulse is generated at power up

    hm	7. oct. 2008	rev 1.7
    	changed function weekday to FC_DL_OscDayOfWeek

    hm	23. oct. 2008	rev 2.0
    	new FC_DL_OscCode, added input E, now days can be selected by bits in byte DAY

    hm	6. nov. 2008	rev 2.1
    	added default for input EN and input DAY

    hm 16. dec 2009	rev 2.2
    	fixed a bug over midnight

    *)
END_FUNCTION_BLOCK
