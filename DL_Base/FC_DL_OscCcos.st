(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscCcos
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU CCOS ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（4 个：CCOSH, COSH, CSET, SINH）、
 *                         全局常量（0 个）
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

FUNCTION FC_DL_OscCcosh : BOOL (* Complex *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=87 *)
	VAR_INPUT
		X : COMPLEX;
	END_VAR
	VAR_IN_OUT
		RETVAL : COMPLEX; (*Return value of the function*)
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=87*)
    RETVAL.re := FC_DL_OscCosh(X.re) * COS(X.im);
    RETVAL.im := FC_DL_OscSinh(X.re) * SIN(X.im);
    FC_DL_OscCcosh := TRUE;

    (* revision history
    hm	21. feb 2008	rev 1.0
    	original version

    *)
END_FUNCTION

FUNCTION FC_DL_OscCosh : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=45 *)
	VAR_INPUT
		X : REAL;
	END_VAR
	VAR
		t : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=45*)
    t := EXP(X);
    FC_DL_OscCosh := (1.0 / t + t) * 0.5;

    (* revision histroy
    hm	12.1.2007	rev 1.0
    	original version

    hm	1.12.2007	rev 1.1
    	changed FC_DL_OscCode to improve performance

    hm	5. jan 2008	rev 1.2
    	further performance improvement

    hm	10. mar. 2009	rev 1.3
    	real constants updated to new systax using dot
    *)
END_FUNCTION

FUNCTION FC_DL_OscCset : BOOL (* Complex *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=90 *)
	VAR_INPUT
		RE : REAL;
		IM : REAL;
	END_VAR
	VAR_IN_OUT
		RETVAL : COMPLEX; (*Return value of the function*)
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=90*)
    RETVAL.re := RE;
    RETVAL.im := IM;
    FC_DL_OscCset:=TRUE;
    (* revision history
    hm	21. feb 2008	rev 1.0
    	original version

    *)
END_FUNCTION

FUNCTION FC_DL_OscSinh : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=67 *)
	VAR_INPUT
		X : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=67*)
    IF ABS(X) < 2E-3 THEN
    	FC_DL_OscSinh := X;
    ELSE
    	FC_DL_OscSinh := (EXP(X) - EXP(-X)) * 0.5;
    END_IF


    (* revision history
    hm	12.1.2007	rev 1.0
    	original version

    hm	1.12.2007	rev 1.1
    	changed FC_DL_OscCode to improve performance

    hm	5. jan 2008	rev 1.2
    	further performance improvement

    hm	11. mar 2008	rev 1.3
    	improved accuracy around 0

    *)
END_FUNCTION

FUNCTION FC_DL_OscCcos : BOOL (* Complex *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=87 *)
	VAR_INPUT
		X : COMPLEX;
	END_VAR
	VAR_IN_OUT
		RETVAL : COMPLEX; (*Return value of the function*)
	END_VAR
	VAR
		temp : COMPLEX;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=87*)
    FC_DL_OscCset(-X.im, X.re, temp);
    FC_DL_OscCcosh(temp,RETVAL);
    FC_DL_OscCcos := TRUE;

    (* revision history
    hm	21. feb 2008	rev 1.0
    	original version

    *)
END_FUNCTION
