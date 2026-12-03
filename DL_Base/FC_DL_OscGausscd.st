(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscGausscd
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU GAUSSCD ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（2 个：ERF, SGN）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscErf : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=47 *)
	VAR_INPUT
		X : REAL;
	END_VAR
	VAR
		x2 : REAL;
		ax2 : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=47*)
    x2 := X*X;
    ax2 := 0.147 * x2 + 1.0;
    FC_DL_OscErf := SQRT(1.0 - EXP(-x2 * ((0.27323954473516 + ax2)/(ax2)))) * FC_DL_OscSgn(X);




    (* revision history
    hm	7. apr. 2008	rev 1.0
    	original version

    hm	30. jun. 2008	rev 1.1
    	added type conversions to avoid warnings under codesys 3.0

    hm	25. oct. 2008	rev 1.2
    	new FC_DL_OscCode using new algorithm

    hm	10. mar. 2009	rev 1.3
    	real constants updated to new systax using dot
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

FUNCTION FC_DL_OscGausscd : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=53 *)
	VAR_INPUT
		X : REAL;
		U : REAL;
		SI : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=53*)
    FC_DL_OscGausscd := (FC_DL_OscErf((X - U) / (SI * 1.414213562)) + 1.0) * 0.5;



    (* revision hisdtory
    hm	6. apr. 2008	rev 1.0
    	original version

    hm	10. mar. 2009	rev 1.1
    	real constants updated to new systax using dot

    *)
END_FUNCTION
