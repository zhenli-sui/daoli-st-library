(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscCountBr
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU COUNT_BR ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：INC）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscInc : INT (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=55 *)
	VAR_INPUT
		X : INT;
		D : INT;
		M : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=55*)
    FC_DL_OscInc := (X + D + M + 1) MOD (M + 1);

    (* revision history
    hm	7. feb 2007		REV 1.0
    	original version

    hm	15. jan 2008	rev 1.1
    	allow for neagtive increment

    *)
END_FUNCTION

FUNCTION_BLOCK FB_DL_OscCountBr (* FF Edge triggered *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=236 *)
	VAR_INPUT
		SET : BOOL;
		IN : BYTE;
		UP : BOOL;
		DN : BOOL;
		STEP : BYTE := 1;
		MX : BYTE := 255;
		RST : BOOL;
	END_VAR
	VAR_OUTPUT
		CNT : BYTE;
	END_VAR
	VAR
		last_up : BOOL;
		last_dn : BOOL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=236*)
    IF RST THEN
    	CNT := 0;
    ELSIF SET THEN
    	CNT := LIMIT(0,IN,MX);
    ELSIF UP AND NOT last_up THEN
    	CNT := INT_TO_BYTE(FC_DL_OscInc(BYTE_TO_USINT(CNT),BYTE_TO_USINT(STEP),BYTE_TO_USINT(MX)));
    ELSIF DN AND NOT last_dn THEN
    	CNT := INT_TO_BYTE(FC_DL_OscInc(BYTE_TO_USINT(CNT),-BYTE_TO_USINT(STEP),BYTE_TO_USINT(MX)));
    END_IF
    last_up := UP;
    last_dn := DN;

    (* revision history
    hm	16. jan 2008	rev 1.0
    	original version

    *)
END_FUNCTION_BLOCK
