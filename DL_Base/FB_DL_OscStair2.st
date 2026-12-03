(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscStair2
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU STAIR2 ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：FLOOR）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscFloor : INT (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=50 *)
	VAR_INPUT
		X : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=50*)
    FC_DL_OscFloor := REAL_TO_INT(X);
    IF FC_DL_OscFloor > X THEN
    	FC_DL_OscFloor := FC_DL_OscFloor - 1;
    END_IF

    (* revision history
    hm		7. feb 2007		rev 1.0
    	originlal version

    hm		21. mar. 2008	rev 1.1
    	replaced trunc with real_to_int for compatibility reasons

    *)
END_FUNCTION

FUNCTION_BLOCK FB_DL_OscStair2 (* FB_DL_OscSignal processing *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=304 *)
	VAR_INPUT
		X : REAL;
		D : REAL;
	END_VAR
	VAR_OUTPUT
		Y : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=304*)
    IF D > 0.0 THEN
    	IF X >= Y + D OR X <= Y - D THEN Y := FC_DL_OscFloor(X/D) * D; END_IF
    ELSE
    	Y := X;
    END_IF



    (* revision history
    hm	28 jan 2007		rev 1.0
    	original version

    hm	27. dec 2007	rev 1.1
    	changed FC_DL_OscCode for better performance

    hm	30. jun. 2008	rev 1.2
    	added type conversions to avoid warnings under codesys 3.0																																																																																																																																																																																																																																																											

    ks	26. oct. 2008	rev 1.3
    	improved FC_DL_OscCode

    hm	10. mar. 2009	rev 1.4
    	real constants updated to new systax using dot

    *)
END_FUNCTION_BLOCK
