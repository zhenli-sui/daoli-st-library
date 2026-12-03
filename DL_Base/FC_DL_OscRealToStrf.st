(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscRealToStrf
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU REAL_TO_STRF ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：EXP10）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscExp10 : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=49 *)
	VAR_INPUT
		X : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=49*)
    FC_DL_OscExp10 := EXP(X * 2.30258509299405);

    (* revision history
    hm	2. dec 2007		rev 1.0
    	original version

    *)
END_FUNCTION

FUNCTION FC_DL_OscRealToStrf : BOOL (* String *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=176 *)
	VAR_INPUT
		IN : REAL;
		N : INT;
		D : STRING[1];
	END_VAR
	VAR_IN_OUT
		RETVAL : STRING[20]; (*Return value of the function*)
	END_VAR
	VAR
		O : REAL;
		i : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=176*)
    (* LIMIT N to 0 .. 7 *)
    N := LIMIT(0,N,7);
    (* FC_DL_OscRound the input to N digits and convert to string *)
    O := ABS(IN) * FC_DL_OscExp10(N);
    RETVAL := DINT_TO_STRING(REAL_TO_DINT(O));
    (* add zeroes IN front to make sure sting is at least 8 digits long *)
    FOR i := LEN(RETVAL) TO N DO RETVAL := CONCAT('0', RETVAL); END_FOR
    (* add a dot if N > 0 *)
    IF N > 0 THEN RETVAL := INSERT(RETVAL, D, LEN(RETVAL) - N); END_IF
    (* add a minus sign if IN is negative *)
    IF IN < 0 THEN RETVAL := CONCAT('-', RETVAL); END_IF
    FC_DL_OscRealToStrf := TRUE;

    (* revision history
    hm	26 jan 2007	rev 1.0
    	original version

    hm	20. nov. 2007	rev 1.1
    	when N=0 ther will be no dot at the end of the string.

    hm	15. dec. 2007	rev 1.2
    	changed FC_DL_OscCode for better performance

    hm	4. mar. 2008	rev 1.3
    	result is now rounded instead of trunc

    hm	20. mar. 2008	rev 1.4
    	changed trunc to real_to_dint because trunc was generating wrong values on wago 842

    hm	29. mar. 2008	rev 1.5
    	changed STRING to STRING(20)

    hm	4. apr. 2008	rev 1.6
    	added variable O to avoid an error uner CoDeSys SP PLCWinNT V2.4

    hm	27. feb. 2009	rev 1.7
    	added a missing zero for IN < 1

    hm 2. jan 2012	rev 1.8
    	added input parameter D to specify decimal separator
    *)

END_FUNCTION
