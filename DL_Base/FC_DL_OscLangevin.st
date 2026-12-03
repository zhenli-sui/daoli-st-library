(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscLangevin
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU LANGEVIN ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：COTH）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscCoth : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=45 *)
	VAR_INPUT
		X : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=45*)
    IF X > 20.0 THEN
    	FC_DL_OscCoth :=1.0;
    ELSIF X < -20.0 THEN
    	FC_DL_OscCoth := -1.0;
    ELSE
    	FC_DL_OscCoth := 1.0 + 2.0 / (EXP(X * 2.0) - 1.0);
    END_IF


    (* revision histroy
    hm		12.1.2007	rev 1.0
    	original version

    hm	1.12.2007		rev 1.1
    	changed FC_DL_OscCode to improve performance

    hm	8. jan 2008	rev 1.2
    	further improvement in performance

    hm	10. mar 2008	rev 1.3
    	extended range of valid inputs to +/- FC_DL_OscInv
    	changed formula for better accuracy

    hm	10. mar. 2009	rev 1.4
    	real constants updated to new systax using dot
    *)
END_FUNCTION

FUNCTION FC_DL_OscLangevin : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=58 *)
	VAR_INPUT
		X : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=58*)
    IF X = 0.0 THEN
    	FC_DL_OscLangevin := 0.0;
    ELSE
    	FC_DL_OscLangevin := FC_DL_OscCoth(X) - 1.0 / X;
    END_IF

    (* revision history
    hm	10.12.2007	rev 1.0
    	original version

    hm	11. mar 2008	rev 1.1
    	changed formula to avoid problems when X = 0

    hm	10. mar. 2009	rev 1.2
    	real constants updated to new systax using dot

    *)
END_FUNCTION
