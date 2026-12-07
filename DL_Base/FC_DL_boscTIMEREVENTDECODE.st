(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscTIMEREVENTDECODE
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU TIMER_EVENT_DECODE ｜ License MIT
 *                         来源文件：oscatBuild/TIMER_EVENT_DECODE.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION TIMER_EVENT_DECODE
    (*http://www.oscat.de/images/OSCATBuilding/oscat_building100_en.pdf#page=62*)
    (* a timer EVENT is specified as follows:
    	$typ;ch;day;start;duration;land;lor#
    $ 		= start of definition
    typ 	= type of definition	(number)
    channel	= channel number		(number)
    day 	= day number			(number)
    start	= start time			(time of day)
    duration= duration of EVENT		(time)
    land	= mask for output AND	(8bit value)
    lor		= mask for ourput OR	(8bit value)
    #		= end of definition
    *)

    (* check for start and ending character *)
    IF (LEFT(EVENT,1) <> '<') AND (RIGHT(EVENT,1) <> '>') THEN RETURN; END_IF
    stop := LEN(EVENT);
    pt := ADR(EVENT);
    start := 2;

    (* parse the string for next ; *)
    FOR pos := 2 TO stop DO
    	IF pt[pos] = 59 OR pt[pos] = 62 THEN
    		tmp := MID(EVENT, pos - start, start);
    		CASE step OF
    			0:	(* read type *)
    				TIMER_EVENT_DECODE.typ := FSTRING_TO_BYTE(tmp);

    			1:	(* read channel *)
    				TIMER_EVENT_DECODE.channel := FSTRING_TO_BYTE(tmp);

    			2:	(* read day *)
    				IF IS_CC(tmp,'0123456789abcdefABCDEF#') THEN
    					TIMER_EVENT_DECODE.day := FSTRING_TO_BYTE(tmp);
    				ELSIF TIMER_EVENT_DECODE.typ = 2 THEN
    					TIMER_EVENT_DECODE.DAY := FSTRING_TO_WEEK(tmp, LANG);
    				ELSE
    					TIMER_EVENT_DECODE.DAY := INT_TO_BYTE(FSTRING_TO_WEEKDAY(tmp, LANG));
    				END_IF

    			3:	(* read start *)
    				TIMER_EVENT_DECODE.start := STRING_TO_TOD(tmp);

    			4:	(* read duaration *)
    				TIMER_EVENT_DECODE.duration := STRING_TO_TIME(tmp);

    			5:	(* read land *)
    				TIMER_EVENT_DECODE.land := FSTRING_TO_BYTE(tmp);

    			6:	(* read lor *)
    				TIMER_EVENT_DECODE.LOR := FSTRING_TO_BYTE(tmp);
    		END_CASE
    		start := pos + 1;
    		step := step + 1;
    	END_IF
    END_FOR




    (* revision history
    hm	17. jun 2008	rev 1.0
    	original version

    hm	25. oct. 2008	rev 1.1
    	adding input LANG for language selection
    *)

END_FUNCTION
