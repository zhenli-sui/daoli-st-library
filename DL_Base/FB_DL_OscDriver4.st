(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscDriver4
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU DRIVER_4 ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：DRIVER_1）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_OscDriver1 (* Automation *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=454 *)
	VAR_INPUT
		TOGGLE_MODE : BOOL;
		TIMEOUT : TIME;
		SET : BOOL;
		IN : BOOL;
		RST : BOOL;
	END_VAR
	VAR_OUTPUT
		Q : BOOL;
	END_VAR
	VAR
		off : TON;
		edge_ : BOOL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=454*)
    IF off.Q THEN Q := FALSE; END_IF
    IF RST THEN
    	Q := FALSE;
    ELSIF SET THEN
    	Q := TRUE;
    ELSIF IN AND NOT edge_ THEN
    	IF TOGGLE_MODE THEN Q := NOT Q; ELSE Q := TRUE; END_IF
    END_IF
    edge_ := IN;
    IF TIMEOUT > t#0s THEN off(IN := Q, PT := TIMEOUT); END_IF


    (* revision history
    hm	2. jan 2008		rev 1.0
    	original version

    *)
END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_DL_OscDriver4 (* Automation *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=454 *)
	VAR_INPUT
		TOGGLE_MODE : BOOL;
		TIMEOUT : TIME;
		SET : BOOL;
		IN0 : BOOL;
		IN1 : BOOL;
		IN2 : BOOL;
		IN3 : BOOL;
		RST : BOOL;
	END_VAR
	VAR_OUTPUT
		Q0 : BOOL;
		Q1 : BOOL;
		Q2 : BOOL;
		Q3 : BOOL;
	END_VAR
	VAR
		d0 : FB_DL_OscDriver1;
		d1 : FB_DL_OscDriver1;
		d2 : FB_DL_OscDriver1;
		d3 : FB_DL_OscDriver1;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=454*)
    d0(SET:=SET, IN:=IN0, RST:=RST, TOGGLE_MODE:=TOGGLE_MODE, TIMEOUT:=TIMEOUT);
    d1(SET:=SET, IN:=IN1, RST:=RST, TOGGLE_MODE:=TOGGLE_MODE, TIMEOUT:=TIMEOUT);
    d2(SET:=SET, IN:=IN2, RST:=RST, TOGGLE_MODE:=TOGGLE_MODE, TIMEOUT:=TIMEOUT);
    d3(SET:=SET, IN:=IN3, RST:=RST, TOGGLE_MODE:=TOGGLE_MODE, TIMEOUT:=TIMEOUT);
    Q0 := d0.Q;
    Q1 := d1.Q;
    Q2 := d2.Q;
    Q3 := d3.Q;


    (* revision history
    hm	2. jan 2008		rev 1.0
    	original version

    *)
END_FUNCTION_BLOCK
