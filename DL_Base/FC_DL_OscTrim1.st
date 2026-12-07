(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscTrim1
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU TRIM1 ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（0 个：无）、
 *                         全局常量（1 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscTrim1 : BOOL (* String *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=181 *)
	VAR_INPUT
		STR : STRING[STRING_LENGTH];
	END_VAR
	VAR_IN_OUT
		RETVAL : STRING[STRING_LENGTH]; (*Return value of the function*)
	END_VAR
	VAR
		pos : INT;
	END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        STRING_LENGTH : INT := 250;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=181*)
    RETVAL := STR;
    REPEAT
    	pos := FIND(RETVAL,'  ');
    	IF pos > 0 THEN RETVAL := REPLACE(RETVAL,' ',2,pos); END_IF
    UNTIL pos = 0	END_REPEAT
    (* beginning and ending blanks need to be stripped off *)
    IF LEFT(RETVAL,1) = ' ' THEN RETVAL := DELETE(RETVAL,1,1); END_IF
    IF RIGHT(RETVAL,1) = ' ' THEN RETVAL := DELETE(RETVAL,1,LEN(RETVAL)); END_IF
    FC_DL_OscTrim1 := TRUE;

    (* revision histroy
    hm	4. feb. 2008    rev 1.0
    	original release

    hm	20. mar. 2008	rev 1.1
    	avoid to call replace with pos = 0 because some systems will produce an error

    hm	29. mar. 2008	rev 1.2
    	changed STRING to STRING(STRING_LENGTH)
    *)
END_FUNCTION
