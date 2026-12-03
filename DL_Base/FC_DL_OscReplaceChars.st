(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscReplaceChars
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU REPLACE_CHARS ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（0 个：无）、
 *                         全局常量（1 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscReplaceChars : BOOL (* String *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=177 *)
	VAR_INPUT
		STR : STRING[STRING_LENGTH];
		SRC : STRING[255];
		REP : STRING[255];
	END_VAR
	VAR_IN_OUT
		RETVAL : STRING[STRING_LENGTH]; (*Return value of the function*)
	END_VAR
	VAR
		a : INT;
		b : INT;
		c : STRING[1];
		stp : INT;
	END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        STRING_LENGTH : INT := 250;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=177*)
    RETVAL := STR;
    (* make sure REP and SRC are of same FB_DL_OscLength and FB_DL_OscLength is > 0 *)
    a := LEN(SRC);
    b := LEN(REP);
    IF a < b THEN
    	REP := LEFT(REP, a);
    ELSIF b < a THEN
    	SRC := LEFT(SRC, b);
    END_IF

    (* search the string and replace if necessary *)
    stp := LEN(STR);
    FOR a := 1 TO stp DO
    	c := MID(RETVAL, 1, a);
    	b := FIND(SRC, c);
    	IF b > 0 THEN
    		RETVAL := REPLACE(RETVAL, MID(REP, 1, b), 1, a);
    	END_IF
    END_FOR
    FC_DL_OscReplaceChars := TRUE;


    (* revision history
    hm	14. may. 2008	rev 1.0
    	original version

    *)

END_FUNCTION
