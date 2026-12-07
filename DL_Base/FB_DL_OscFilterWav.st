(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscFilterWav
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU FILTER_WAV ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（2 个：DEC1, INC1）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscDec1 : INT (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=46 *)
	VAR_INPUT
		X : INT;
		N : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=46*)
    IF X = 0 THEN
    	FC_DL_OscDec1 := N - 1;
    ELSE
    	FC_DL_OscDec1 := X - 1;
    END_IF


    (* this is a very elegant version but 50% slower
    X := (X - 1 + N) MOD N;
    *)


    (* revision history
    hm	13. oct. 2008	rev 1.0
    	original version

    hm	27. oct. 2008	rev 1.1
    	added statement to return value for compatibility reasons

    *)
END_FUNCTION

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

FUNCTION_BLOCK FB_DL_OscFilterWav (* FB_DL_OscSignal processing *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=280 *)
	VAR_INPUT
		X : REAL;
		W : ARRAY[0..15] OF REAL;
		RST : BOOL;
	END_VAR
	VAR_OUTPUT
		Y : REAL;
	END_VAR
	VAR
		init : BOOL;
		buffer : ARRAY[0..15] OF REAL;
		i : INT;
		n : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=280*)
    (* startup initialisation *)
    IF NOT init OR RST THEN
    	init := TRUE;
    	FOR i := 0 TO 15 DO
    		buffer[i] := X;
    	END_FOR
    	i := 15;
    	Y := X;
    ELSE
    	i := FC_DL_OscInc1(i, 16);
    	buffer[i] := X;
    END_IF

    (* calculate the weighted average *)
    Y := 0.0;
    FOR n := 0 TO 15 DO
    	Y := buffer[i] * W[n] + Y;
    	i := FC_DL_OscDec1(i, 16);
    END_FOR


    (*
    hm 	14. oct. 2008	rev 1.0
    	original version

    hm	27. oct. 2008	rev 1.1
    	changed _DEC and _INC to FC_DL_OscDec1 and FC_DL_OscInc1

    hm	10. mar. 2009	rev 1.2
    	real constants updated to new systax using dot

    *)

END_FUNCTION_BLOCK
