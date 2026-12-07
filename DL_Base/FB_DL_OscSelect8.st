(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscSelect8
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU SELECT_8 ｜ License MIT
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

FUNCTION_BLOCK FB_DL_OscSelect8 (* FF Edge triggered *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=247 *)
	VAR_INPUT
		E : BOOL;
		SET : BOOL;
		IN : BYTE;
		UP : BOOL;
		DN : BOOL;
		RST : BOOL;
	END_VAR
	VAR_OUTPUT
		Q0 : BOOL;
		Q1 : BOOL;
		Q2 : BOOL;
		Q3 : BOOL;
		Q4 : BOOL;
		Q5 : BOOL;
		Q6 : BOOL;
		Q7 : BOOL;
		STATE : INT;
	END_VAR
	VAR
		last_up : BOOL;
		last_dn : BOOL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=247*)
    IF RST THEN
    	STATE := 0;
    ELSIF SET THEN
    	STATE := BYTE_TO_INT(IN);
    ELSIF UP AND NOT last_up THEN
    	STATE := FC_DL_OscInc(STATE,1,7);
    ELSIF DN AND NOT last_dn THEN
    	STATE := FC_DL_OscInc(STATE,-1,7);
    END_IF
    last_up := UP;
    last_dn := DN;

    Q0 := FALSE;
    Q1 := FALSE;
    Q2 := FALSE;
    Q3 := FALSE;
    Q4 := FALSE;
    Q5 := FALSE;
    Q6 := FALSE;
    Q7 := FALSE;

    IF E THEN
    	CASE STATE OF
    		0: Q0 := TRUE;
    		1: Q1 := TRUE;
    		2: Q2 := TRUE;
    		3: Q3 := TRUE;
    		4: Q4 := TRUE;
    		5: Q5 := TRUE;
    		6: Q6 := TRUE;
    		7: Q7 := TRUE;
    	END_CASE
    END_IF

    (* revision history
    hm	16. jan 2008	rev 1.0
    	original version

    hm	27. feb. 2009	rev 1.1
    	renamed input en to E
    *)
END_FUNCTION_BLOCK
