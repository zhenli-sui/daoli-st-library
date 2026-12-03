(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscReplaceAll
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU REPLACE_ALL ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：FINDP）、
 *                         全局常量（2 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscFindp : INT (* String *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=159 *)
	VAR_INPUT
		STR : STRING[STRING_LENGTH];
		SRC : STRING[STRING_LENGTH];
		POS : INT;
	END_VAR
	VAR
		i : INT;
		ls : INT;
		lx : INT;
		stp : INT;
	END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        STRING_LENGTH : INT := 250;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=159*)
    ls := LEN(STR);
    lx := LEN(SRC);
    IF ls < lx OR lx = 0 THEN RETURN; END_IF
    stp := ls - lx + 1;
    FOR i := MAX(POS,1) TO stp DO
    	IF MID(STR,lx,i) = SRC THEN
    		FC_DL_OscFindp := i;
    		RETURN;
    	END_IF
    END_FOR
    FC_DL_OscFindp := 0;

    (* revision histroy
    hm	4. feb. 2008	rev 1.0
    	original release

    hm	29. feb 2008	rev 1.1
    	ADDED MAX(POS,1) in loop initialization

    hm	29. mar. 2008	rev 1.2
    	changed STRING to STRING(STRING_LENGTH)
    *)	

END_FUNCTION

FUNCTION FC_DL_OscReplaceAll : BOOL (* String *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=177 *)
	VAR_INPUT
		STR : STRING[STRING_LENGTH];
		SRC : STRING[STRING_LENGTH];
		REP : STRING[STRING_LENGTH];
	END_VAR
	VAR_IN_OUT
		RETVAL : STRING[STRING_LENGTH]; (*Return value of the function*)
	END_VAR
	VAR
		pos : INT;
		lp : INT;
		lx : INT;
	END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        STRING_LENGTH : INT := 250;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=177*)
    RETVAL := STR;
    lx := LEN(SRC);
    lp := LEN(REP);
    pos := FC_DL_OscFindp(RETVAL, SRC, 1);
    WHILE pos > 0 DO
    	RETVAL := REPLACE(RETVAL,REP,lx, pos);
    	pos := FC_DL_OscFindp(RETVAL, SRC, pos + lp);
    END_WHILE
    FC_DL_OscReplaceAll := TRUE;
    (* revision histroy
    hm	4. feb. 2008	rev 1.0
    	original release

    hm	29. mar. 2008	rev 1.1
    	changed STRING to STRING(STRING_LENGTH)
    *)	

END_FUNCTION
