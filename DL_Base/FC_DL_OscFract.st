(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscFract
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU FRACT ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：D_TRUNC）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscDTrunc : DINT (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=46 *)
	VAR_INPUT
		X : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=46*)
    FC_DL_OscDTrunc := REAL_TO_DINT(X);
    IF X > 0.0 THEN
    	IF DINT_TO_REAL(FC_DL_OscDTrunc) > X THEN FC_DL_OscDTrunc := FC_DL_OscDTrunc - 1; END_IF
    ELSE
    	IF DINT_TO_REAL(FC_DL_OscDTrunc) < X THEN FC_DL_OscDTrunc := FC_DL_OscDTrunc + 1; END_IF
    END_IF


    (* for systems that support a dint truncation this routine can be replaced by trunc() *)


    (* revision history
    hm	21. mar. 2008	rev 1.0
    	original version

    hm	31. oct. 2008	rev 1.1
    	optimized performance

    hm	10. mar. 2009	rev 1.2
    	real constants updated to new systax using dot
    *)
END_FUNCTION

FUNCTION FC_DL_OscFract : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=51 *)
	VAR_INPUT
		X : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=51*)
    IF ABS(X) < 2.0E9 THEN
    	FC_DL_OscFract := X - DINT_TO_REAL(FC_DL_OscDTrunc(X));
    ELSE
    	FC_DL_OscFract := 0.0;
    END_IF

    (* revision history
    hm	4. aug 2006	rev 1.0
    	original version

    hm	11. mar 2008	rev 1.1
    	added dint_to_real for compatibility reasons
    	now returns 0 for number > 2e9
    	changed input to X

    hm	21. mar. 2008	rev 1.2
    	use FC_DL_OscDTrunc instead of TRUNC for compatibility reasons

    hm	10. mar. 2009	rev 1.3
    	real constants updated to new systax using dot

    *)
END_FUNCTION
