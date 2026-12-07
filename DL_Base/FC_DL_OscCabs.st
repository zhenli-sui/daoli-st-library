(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscCabs
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU CABS ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：HYPOT）、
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

FUNCTION FC_DL_OscCabs : REAL (* Complex *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=83 *)
	VAR_INPUT
		X : COMPLEX;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=83*)
    FC_DL_OscCabs := FC_DL_OscHypot(X.re, X.im);


    (* revision history
    hm	21. feb 2008	rev 1.0
    	original version

    *)
END_FUNCTION
