(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscFtAvg
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU FT_AVG ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（2 个：INC1, DELAY）、
 *                         全局常量（0 个）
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

FUNCTION_BLOCK FB_DL_OscFtAvg (* Functions *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=98 *)
	VAR_INPUT
		IN : REAL;
		E : BOOL := TRUE;
		N : INT := 32;
		RST : BOOL;
	END_VAR
	VAR_OUTPUT
		AVG : REAL;
	END_VAR
	VAR
		buff : FB_DL_OscDelay;
		i : INT;
		init : BOOL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=98*)
    (* limit N to a max of 32 because FB_DL_OscDelay can do max 32 cycles *)
    buff.N := LIMIT(0, N, 32);

    IF NOT init OR RST THEN
    	FOR i := 1 TO N DO
    		buff(IN := IN);
    	END_FOR
    	AVG := IN;
    	init := TRUE;
    ELSIF E THEN
    	buff(IN := IN);
    	AVG := AVG + (IN - buff.OUT ) / INT_TO_REAL(N);
    END_IF

    (* revision history

    hm	7. jan. 2007	rev 1.1
    	chaged RST logic to load the buffer with the actual input value instead of 0.
    	added en input to allow better control of FB_DL_OscSignal flow
    	added init to load the buffer with IN at startup to avoid rampup at beginning.
    	deleted unused variable cnt.

    hm	14. jun. 2008	rev 1.2
    	set default for input en = TRUE and N = 32

    hm	10. oct. 2008	rev 1.3
    	improved performance

    hm	18. oct. 2008	rev 1.4
    	changed input en to E for compatibility reasons

    hm	10. mar. 2009	rev 1.5
    	added type conversion for compatibility reasons

    *)
END_FUNCTION_BLOCK
