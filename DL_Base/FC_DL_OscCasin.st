(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscCasin
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU CASIN ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（6 个：ATAN2, CASINH, CLOG, CSQRT, HYPOT, SGN）、
 *                         全局常量（2 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
TYPE COMPLEX :
STRUCT
        re : REAL;
        im : REAL;
    END_STRUCT;
END_TYPE

FUNCTION FC_DL_OscAtan2 : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=40 *)
	VAR_INPUT
		Y : REAL;
		X : REAL;
	END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        cPI : REAL := 3.1415926535897931;
        cPI05 : REAL := 1.5707963267949;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=40*)
    IF X > 0.0 THEN
    	FC_DL_OscAtan2 := ATAN(Y/X);
    ELSIF X < 0.0 THEN
    	IF Y >=0.0 THEN
    		FC_DL_OscAtan2 := ATAN(Y/X) + cPI;
    	ELSE
    		FC_DL_OscAtan2 := ATAN(Y/X) - cPI;
    	END_IF
    ELSIF Y > 0.0 THEN
    	FC_DL_OscAtan2 := cPI05;
    ELSIF Y < 0.0 THEN
    	FC_DL_OscAtan2 := -cPI05;
    ELSE
    	FC_DL_OscAtan2 := 0.0;
    END_IF


    (* revision history
    hm	20.  apr. 2008	rev 1.0
    	original version

    hm	18. oct. 2008	rev 1.1
    	changed to use math constants

    hm	10. mar. 2009	rev 1.2
    	real constants updated to new systax using dot

    *)

END_FUNCTION

FUNCTION FC_DL_OscCasinh : BOOL (* Complex *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=85 *)
	VAR_INPUT
		X : COMPLEX;
	END_VAR
	VAR_IN_OUT
		RETVAL : COMPLEX; (*Return value of the function*)
	END_VAR
	VAR
		Y : COMPLEX;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=85*)
    Y.re := (X.re - X.im)*(X.re + X.im) + 1.0;
    Y.im := 2.0 * X.re * X.im;
    FC_DL_OscCsqrt(Y,Y);
    Y.re := Y.re + X.re;
    Y.im := Y.im + X.im;
    FC_DL_OscClog(Y,RETVAL);
    FC_DL_OscCasinh  := TRUE;


    (* revision history
    hm	21. feb 2008	rev 1.0
    	original version


    *)
END_FUNCTION

FUNCTION FC_DL_OscClog : BOOL (* Complex *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=88 *)
	VAR_INPUT
		X : COMPLEX;
	END_VAR
	VAR_IN_OUT
		RETVAL : COMPLEX; (*Return value of the function*)
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=88*)
    RETVAL.re := LN(FC_DL_OscHypot(X.re, X.im));
    RETVAL.im := FC_DL_OscAtan2(X.im, X.re);
    FC_DL_OscClog := TRUE;

    (* revision history
    hm	21. feb 2008	rev 1.0
    	original version

    hm	20. apr. 2008	rev 1.1
    	use FC_DL_OscAtan2 instead of ATAN
    *)
END_FUNCTION

FUNCTION FC_DL_OscCsqrt : BOOL (* Complex *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=91 *)
	VAR_INPUT
		X : COMPLEX;
	END_VAR
	VAR_IN_OUT
		RETVAL : COMPLEX; (*Return value of the function*)
	END_VAR
	VAR
		temp : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=91*)
    temp := FC_DL_OscHypot(X.re, X.im);
    RETVAL.re :=  SQRT(0.5 * (temp + X.re));
    RETVAL.im :=  FC_DL_OscSgn(X.im) * SQRT(0.5 * (temp - X.re));
    FC_DL_OscCsqrt:=TRUE;

    (* revision history
    hm	21. feb 2008	rev 1.0
    	original version

    *)
END_FUNCTION

FUNCTION FC_DL_OscHypot : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=55 *)
	VAR_INPUT
		X : REAL;
		Y : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=55*)
    FC_DL_OscHypot := SQRT(X*X + Y*Y);


    (* revision history
    hm	21. feb 2008	rev 1.0
    	original version

    *)

END_FUNCTION

FUNCTION FC_DL_OscSgn : INT (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=65 *)
	VAR_INPUT
		X : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=65*)
    IF X > 0 THEN
    	FC_DL_OscSgn := 1;
    ELSIF X < 0 THEN
    	FC_DL_OscSgn := -1;
    ELSE
    	FC_DL_OscSgn := 0;
    END_IF



    (* revision histroy
    hm	16. oct 2007	rev 1.0
    	original version

    hm	11. nov 2007	rev 1.1
    	changed type of function from real to int

    *)
END_FUNCTION

FUNCTION FC_DL_OscCasin : BOOL (* Complex *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=85 *)
	VAR_INPUT
		X : COMPLEX;
	END_VAR
	VAR_IN_OUT
		RETVAL : COMPLEX; (*Return value of the function*)
	END_VAR
	VAR
		Y : COMPLEX;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=85*)
    Y.re := -X.im;
    Y.im := X.re;
    FC_DL_OscCasinh(Y, Y);
    RETVAL.re := Y.im;
    RETVAL.im := -Y.re;
    FC_DL_OscCasin := TRUE;


    (* revision history
    hm	21. feb 2008	rev 1.0
    	original version


    *)
END_FUNCTION
