(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscArrayVar
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU ARRAY_VAR ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（0 个：无）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscArrayVar : REAL (* Array *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=81 *)
	VAR_INPUT
		PT : REFERENCE TO ARRAY[0..32000] OF REAL;
		SIZE : UINT;
	END_VAR
	VAR
		avg : REAL;
		i : UINT;
		stop : UINT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=81*)
    (* at first we calualte the arithmetic average of the array *)

    stop := (SIZE / 4)-1;
    avg := PT[0];
    FOR i := 1 TO stop DO
    	avg := avg + PT[i];
    END_FOR
    avg := avg / UINT_TO_REAL(stop + 1);

    (* in a FC_DL_OscSecond run we calculate the variance of the array *)

    FC_DL_OscArrayVar := (PT[0] - avg) * (PT[0] - avg);
    FOR i := 1 TO stop DO
    	FC_DL_OscArrayVar := FC_DL_OscArrayVar + (PT[i] - avg) * (PT[i] - avg);
    END_FOR
    FC_DL_OscArrayVar := FC_DL_OscArrayVar / UINT_TO_REAL(stop);

    (* revision history
    hm 	1.4.2007	rev 1.0
    	function created

    hm	12.12.2007	rev 1.1
    	changed FC_DL_OscCode for better performance

    hm	16. mar. 2008	rev 1.2
    	changed type of input SIZE to uint

    hm	10. mar. 2009	rev 1.3
    	added type conversions for compatibility reasons
    *)
END_FUNCTION
