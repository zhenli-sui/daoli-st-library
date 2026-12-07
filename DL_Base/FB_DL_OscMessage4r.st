(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscMessage4r
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU MESSAGE_4R ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：INC1）、
 *                         全局常量（1 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscInc1 : INT (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=56 *)
	VAR_INPUT
		X : INT;
		N : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=56*)
    IF X >= N - 1 THEN
    	FC_DL_OscInc1 := 0;
    ELSE
    	FC_DL_OscInc1 := X + 1;
    END_IF



    (* revision history
    hm	13. oct. 2008	rev 1.0
    	original version

    hm	22. oct. 2008	rev 1.1
    	added statement to return value for compatibility reasons

    hm	23. feb. 2009	rev 1.2
     	when FC_DL_OscInc1 is called with X >= N FC_DL_OscInc will continue with 0
    *)
END_FUNCTION

FUNCTION_BLOCK FB_DL_OscMessage4r (* String *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=173 *)
	VAR_INPUT
		M0 : STRING[STRING_LENGTH];
		M1 : STRING[STRING_LENGTH];
		M2 : STRING[STRING_LENGTH];
		M3 : STRING[STRING_LENGTH];
		MM : INT := 3;
		ENQ : BOOL := TRUE;
		CLK : BOOL := TRUE;
		T1 : TIME := TIME#3s0ms;
	END_VAR
	VAR_OUTPUT
		MX : STRING[STRING_LENGTH];
		MN : INT;
		TR : BOOL;
	END_VAR
	VAR
		timer : TON;
		edge_ : BOOL;
	END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        STRING_LENGTH : INT := 250;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=173*)
    (* check for rising edge_ on EN *)
    TR := FALSE;
    IF ENQ THEN
    	IF (NOT edge_ AND CLK) OR timer.Q THEN
    			MN := FC_DL_OscInc1(MN, MM);
    			TR := TRUE;
    			timer(IN := FALSE);
    			CASE MN OF
    				0 : MX := M0;
    				1 : MX := M1;
    				2 : MX := M2;
    				3 : MX := M3;
    			END_CASE
    	END_IF
    	edge_ := CLK;
    	timer( IN := CLK, PT := T1);
    ELSE
    	MX := '';
    	MN := 0;
    END_IF




    (* revision history
    hm	8. oct. 2008	rev 1.0
    	original version

    hm	27. oct. 2008	rev 1.1
    	changed _INC to FC_DL_OscInc1

    *)

END_FUNCTION_BLOCK
