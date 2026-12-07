(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscBeta
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU BETA ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：GAMMA）、
 *                         全局常量（2 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscGamma : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=52 *)
	VAR_INPUT
		X : REAL;
	END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        ce_INV : REAL := 0.367879441171442;
        cPI2 : REAL := 6.2831853071795862;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=52*)
    IF X > 0.0 THEN
    	FC_DL_OscGamma := SQRT(cPI2 / X) * EXPT(ce_INV * (X + 1.0 / (12.0 * X - 0.1 / X)), X);
    END_IF


    (* the stirling formula is not very accurate for small values of X
    IF X >=0 THEN FC_DL_OscGamma := SQRT(cPI2 * X) * EXPT(X / ce, X); END_IF
    *)





    (* revision history
    hm	10.12.2007	rev 1.0
    	original version

    hm	18. oct. 2008	rev 1.1
    	using math constants

    hm	26. oct. 2008	rev 1.2
    	using new formula with better accuracy

    hm	10. mar. 2009	rev 1.3
    	real constants updated to new systax using dot

    *)
END_FUNCTION

FUNCTION FC_DL_OscBeta : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=41 *)
	VAR_INPUT
		X : REAL;
		Y : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=41*)
    FC_DL_OscBeta := FC_DL_OscGamma(X) * FC_DL_OscGamma(Y) / FC_DL_OscGamma(X + Y);


    (* revision history
    hm	26. oct. 2008	rev 1.0
    	original version

    *)
END_FUNCTION
