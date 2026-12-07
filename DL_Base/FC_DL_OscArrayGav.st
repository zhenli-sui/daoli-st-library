(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscArrayGav
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU ARRAY_GAV ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：SQRTN）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscSqrtn : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=68 *)
	VAR_INPUT
		X : REAL;
		N : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=68*)
    IF N > 0 THEN
    	FC_DL_OscSqrtn := EXP(LN(X) / INT_TO_REAL(N));
    ELSE
    	FC_DL_OscSqrtn := 0.0;
    END_IF


    (* revision history
    hm		12 jan 2007	rev 1.0
    	original version

    hm		2. dec 2007	rev 1.1
    	changed FC_DL_OscCode for better performance

    hm		11. mar 2008	rev 1.2
    	added result 0 for compatibility reasons

    hm 10. mar. 2009	rev 1.3
    	added type conversions for compatibility reasons																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																									

    *)
END_FUNCTION

FUNCTION FC_DL_OscArrayGav : REAL (* Array *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=76 *)
	VAR_INPUT
		PT : REFERENCE TO ARRAY[0..32000] OF REAL;
		SIZE : UINT;
	END_VAR
	VAR
		i : UINT;
		stop : UINT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=76*)
    stop := (SIZE / 4)-1;
    FC_DL_OscArrayGav := 1.0;
    FOR i := 0 TO stop DO
    	IF PT[i] > 0.0 THEN
    		FC_DL_OscArrayGav := FC_DL_OscArrayGav * PT[i];
    	ELSE
    		FC_DL_OscArrayGav := 0.0;
    		RETURN;
    	END_IF
    END_FOR
    FC_DL_OscArrayGav := FC_DL_OscSqrtn(FC_DL_OscArrayGav,UINT_TO_INT(stop)+1);


    (* revision history
    hm	2. apr 2008	rev 1.0
    	original version

    hm	10. mar. 2009	rev 1.1
    	real constants updated to new systax using dot

    *)
END_FUNCTION
