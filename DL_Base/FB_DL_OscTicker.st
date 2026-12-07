(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscTicker
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU TICKER ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（2 个：INC1, DELAY）、
 *                         全局常量（1 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscInc1 : INT (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=56 *)
	VAR_INPUT
		X : INT;
		N : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=56*)
    IF X >= N - 1 THEN
    	FC_DL_OscInc1 := 0;
    ELSE
    	FC_DL_OscInc1 := X + 1;
    END_IF



    (* revision history
    hm	13. oct. 2008	rev 1.0
    	original version

    hm	22. oct. 2008	rev 1.1
    	added statement to return value for compatibility reasons

    hm	23. feb. 2009	rev 1.2
     	when FC_DL_OscInc1 is called with X >= N FC_DL_OscInc will continue with 0
    *)
END_FUNCTION

FUNCTION_BLOCK FB_DL_OscDelay (* FB_DL_OscSignal processing *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=274 *)
	VAR_INPUT
		IN : REAL;
		N : INT;
		RST : BOOL;
	END_VAR
	VAR_OUTPUT
		OUT : REAL;
	END_VAR
	VAR
		buf : ARRAY[0..31] OF REAL;
		i : INT;
		init : BOOL;
		stop : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=274*)
    stop := LIMIT(0,N,32) - 1;
    IF RST OR NOT init THEN
    	init := TRUE;
    	FOR i := 0 TO stop DO buf[i] := IN; END_FOR
    	OUT := IN;
    	i := 0;
    ELSIF stop < 0 THEN
    	OUT := IN;
    ELSE
    	OUT := buf[i];
    	buf[i] := IN;
    	i := FC_DL_OscInc1(i, N);
    END_IF



    (* revision history
    hm 1.10.2006		rev 1.1
    	corrected error IN buffer management

    hm 19.1.2007		rev 1.2
    	changed reset to load the value of IN instead of 0

    hm	27. oct. 2008	rev 1.3
    	improved performance

    hm	23. feb.2009	rev 1.4
    	corrected an index problem

    hm	23. mar. 2009	rev 1.5
    	corrected non standard write to input N

    *)
END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_DL_OscTicker (* String *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=178 *)
	VAR_INPUT
		N : INT;
		PT : TIME;
	END_VAR
	VAR_OUTPUT
		DISPLAY : STRING[STRING_LENGTH];
	END_VAR
	VAR_IN_OUT
		TEXT : STRING[STRING_LENGTH];
	END_VAR
	VAR
		FB_DL_OscDelay : TP;
		step : INT;
	END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        STRING_LENGTH : INT := 250;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=178*)
    
    (* generate next FB_DL_OscTicker when FB_DL_OscDelay is low *)
    IF N < LEN(TEXT) THEN
    	IF NOT FB_DL_OscDelay.Q THEN
    		(* increase step for next tick *)
    		step := step + 1;
    		IF step > LEN(TEXT) THEN step := 1; END_IF
    		(* extract dispay from TEXT *)
    		DISPLAY := MID(TEXT, N, step);
    		(* set FB_DL_OscDelay timer for next tick *)
    		FB_DL_OscDelay(IN := TRUE, PT := PT);
    	ELSE;
    		(* execute FB_DL_OscDelay timer *)
    		FB_DL_OscDelay(IN := FALSE);
    	END_IF
    ELSE
    	DISPLAY := TEXT;
    END_IF
    (* revision history
    hm	4. dec. 2007	rev 1.0
    	original version

    hm	15. dec. 2007	rev 1.1
    	step now starts at 1 instaed of 0

    hm	29. mar. 2008	rev 1.2
    	changed STRING to STRING(STRING_LENGTH)
    *)
END_FUNCTION_BLOCK
