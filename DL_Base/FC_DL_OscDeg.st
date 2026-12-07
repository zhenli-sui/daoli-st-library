(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscDeg
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU DEG ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（2 个：FLOOR2, MODR）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscFloor2 : DINT (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=51 *)
	VAR_INPUT
		X : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=51*)
    FC_DL_OscFloor2 := REAL_TO_DINT(X);
    IF DINT_TO_REAL(FC_DL_OscFloor2) > X THEN
    	FC_DL_OscFloor2 := FC_DL_OscFloor2 - 1;
    END_IF

    (* revision history
    hm	21. mar. 2008	rev 1.0
    	originlal version

    hm	4. apr. 2008	rev 1.1
    	added type conversion to avoid warnings under codesys 3.0
    *)
END_FUNCTION

FUNCTION FC_DL_OscModr : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=60 *)
	VAR_INPUT
		IN : REAL;
		DIVI : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=60*)
    IF DIVI = 0.0 THEN
    	FC_DL_OscModr := 0.0;
    ELSE
    	FC_DL_OscModr := IN - DINT_TO_REAL(FC_DL_OscFloor2(IN / DIVI)) * DIVI;
    END_IF

    (* revision history

    hm	4. aug.2006		rev 1.0

    hm	28. jan.2007	rev 1.1
    	FC_DL_OscModr(x,0) will deliver the result 0

    hm	21. mar 2008	rev 1.2
    	use FC_DL_OscDTrunc for compatibility reasons

    hm	4. apr. 2008	rev 1.3
    	added type conversion to avoid warnings under codesys 3.0

    hm	31. oct. 2008	rev 1.4
    	changed algorithm to the more common version using FC_DL_OscFloor instead of TRUNC

    hm	10. mar. 2009	rev 1.5
    	real constants updated to new systax using dot

    *)
END_FUNCTION

FUNCTION FC_DL_OscDeg : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=46 *)
	VAR_INPUT
		FC_DL_OscRad : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=46*)
    FC_DL_OscDeg := FC_DL_OscModr(57.29577951308232 * FC_DL_OscRad, 360.0);

    (* revision history
    hm	4. aug 2006	rev 1.0
    	original version

    hm 16. oct 2007	rev 1.1
    	added FC_DL_OscModr statement which prohibits FC_DL_OscDeg to become bigger than 360

    hm	10. mar. 2009	rev 1.2
    	real constants updated to new systax using dot
    *)
END_FUNCTION
