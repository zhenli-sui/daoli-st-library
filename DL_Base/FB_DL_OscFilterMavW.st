(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscFilterMavW
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU FILTER_MAV_W ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：INC1）、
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

FUNCTION_BLOCK FB_DL_OscFilterMavW (* FB_DL_OscSignal processing *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=279 *)
	VAR_INPUT
		X : WORD;
		N : UINT;
		RST : BOOL;
	END_VAR
	VAR_OUTPUT
		Y : WORD;
	END_VAR
	VAR
		init : BOOL;
		buffer : ARRAY[1..32] OF UINT;
		i : INT;
		sum : UDINT;
		tmp : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=279*)
    (* limit N to size of buffer *)
    N := MIN(N, 32);

    (* startup initialisation *)
    IF NOT init OR RST OR N = 0 THEN
    	init := TRUE;
    	tmp := UINT_TO_INT(N) - 1;
    	FOR i := 1 TO tmp DO
    		buffer[i] := WORD_TO_UINT(X);
    	END_FOR
    	sum := WORD_TO_UINT(Y) * N;
    	Y := X;
    ELSE
    	tmp := UINT_TO_INT(N);
    	i := FC_DL_OscInc1(i, tmp);
    	sum := sum + WORD_TO_UINT(X) - buffer[i];
    	Y := UDINT_TO_WORD(sum / N);
    	buffer[i] := WORD_TO_UINT(X);
    END_IF



    (*
    hm 13. oct. 2008	rev 1.0
    	original version

    hm	18. oct. 2008	rev 1.1
    	added typecast to avoid warnings

    hm	24. nov. 2008	rev 1.2
    	added typecasts to avoid warnings
    	avoid devide by 0 if N = 0

    hm	23. feb. 2009	rev 1.3
    	limit N to max array size

    hm	26. mar. 2011	rev 1.4
    	corrected error in calculation
    *)
END_FUNCTION_BLOCK
