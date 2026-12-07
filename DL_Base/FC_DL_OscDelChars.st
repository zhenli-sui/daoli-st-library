(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscDelChars
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU DEL_CHARS ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（0 个：无）、
 *                         全局常量（1 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscDelChars : BOOL (* String *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=151 *)
	VAR_INPUT
		IN : STRING[STRING_LENGTH];
		CX : STRING[80];
	END_VAR
	VAR_IN_OUT
		RETVAL : STRING[STRING_LENGTH]; (*Return value of the function*)
	END_VAR
	VAR
		pos : INT := 1;
		stop : INT;
	END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        STRING_LENGTH : INT := 250;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=151*)
    (* copy input string *)
    RETVAL := IN;
    stop := LEN(IN);
    WHILE pos <= stop DO
    	IF FIND(CX, MID(RETVAL, 1, pos)) > 0 THEN
    		(* wrong chracter needs to be deleted *)
    		RETVAL := DELETE(RETVAL, 1, pos);
    		stop := stop - 1;	(* the string is one character shorter now *)
    	ELSE
    		(* charcter not found skip to next one *)
    		pos := pos + 1;
    	END_IF
    END_WHILE
    FC_DL_OscDelChars := TRUE;


    (* revision history

    hm		18. jun. 2008	rev 1.0		
    	original version 


    *)
END_FUNCTION
