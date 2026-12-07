(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscMessage8
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU MESSAGE_8 ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（0 个：无）、
 *                         全局常量（1 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_OscMessage8 (* String *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=173 *)
	VAR_INPUT
		IN1 : BOOL;
		IN2 : BOOL;
		IN3 : BOOL;
		IN4 : BOOL;
		IN5 : BOOL;
		IN6 : BOOL;
		IN7 : BOOL;
		IN8 : BOOL;
		S1 : STRING[STRING_LENGTH];
		S2 : STRING[STRING_LENGTH];
		S3 : STRING[STRING_LENGTH];
		S4 : STRING[STRING_LENGTH];
		S5 : STRING[STRING_LENGTH];
		S6 : STRING[STRING_LENGTH];
		S7 : STRING[STRING_LENGTH];
		S8 : STRING[STRING_LENGTH];
	END_VAR
	VAR_OUTPUT
		M : STRING[STRING_LENGTH];
	END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        STRING_LENGTH : INT := 250;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=173*)
    (* check if an alarm is present if yes set the output M otherwise clear M *)
    IF IN1 THEN
    	M := S1;
    ELSIF IN2 THEN
    	M := S2;
    ELSIF IN3 THEN
    	M := S3;
    ELSIF IN4 THEN
    	M := S4;
    ELSIF IN5 THEN
    	M := S5;
    ELSIF IN6 THEN
    	M := S6;
    ELSIF IN7 THEN
    	M := S7;
    ELSIF IN8 THEN
    	M := S8;
    ELSE
    	M := '';
    END_IF

    (* revision history
    hm	26.12.2007		rev 1.0
    	original version

    hm	29. mar. 2008	rev 1.1
    	changed STRING to STRING(STRING_LENGTH)
    *)

END_FUNCTION_BLOCK
