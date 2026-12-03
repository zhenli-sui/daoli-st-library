(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscArrayTrend
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU ARRAY_TREND ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：EVEN）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscEven : BOOL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=48 *)
	VAR_INPUT
		IN : DINT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=48*)
    FC_DL_OscEven := NOT IN.0;

    (* revision history
    hm	1. oct 2006	rev 1.0
    	ORIGINAL VERSION

    hm	01.12.2007	rev 1.1
    	changed FC_DL_OscCode for improved performance

    hm	21. mar. 2008	rev 1.2
    	changed type of input IN from INT to DINT
    *)
END_FUNCTION

FUNCTION FC_DL_OscArrayTrend : REAL (* Array *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=81 *)
	VAR_INPUT
		PT : REFERENCE TO ARRAY[0..32000] OF REAL;
		SIZE : UINT;
	END_VAR
	VAR
		i : UINT;
		stop : UINT;
		x : REAL;
		stop2 : UINT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=81*)
    stop := (SIZE / 4)-1;
    stop2 := (stop / 2);
    FOR i := 0 TO stop2 DO x := x - PT[i]; END_FOR
    IF FC_DL_OscEven(UINT_TO_INT(stop)) THEN
    	FOR i := stop2 TO stop DO x := x + PT[i]; END_FOR
    ELSE
    	FOR i := stop2 + 1 TO stop DO x := x + PT[i]; END_FOR
    END_IF
    FC_DL_OscArrayTrend := x / UINT_TO_REAL(stop2 + 1);

    (* revision history
    hm	2 oct 2007	rev 1.0
    	original version

    hm	12 dec 2007	rev 1.1
    	changed FC_DL_OscCode for better performance

    hm	16. mar. 2008	rev 1.2
    	changed type of input SIZE to uint

    hm	10. mar. 2009	rev 1.3
    	added type conversions for compatibility reasons
    *)
END_FUNCTION
