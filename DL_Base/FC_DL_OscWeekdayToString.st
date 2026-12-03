(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscWeekdayToString
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU WEEKDAY_TO_STRING ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（0 个：无）、
 *                         全局常量（2 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscWeekdayToString : BOOL (* String *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=182 *)
	VAR_INPUT
		WDAY : INT;
		LANG : INT;
		LX : INT;
	END_VAR
	VAR_IN_OUT
		RETVAL : STRING[10]; (*Return value of the function*)
	END_VAR
	VAR
		ly : INT;
	END_VAR
	VAR CONSTANT
		cWEEKDAYS : ARRAY[1..3,1..7] OF STRING[10] := ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday','Montag','Dienstag','Mittwoch','Donnerstag','Freitag','Samstag','Sonntag','Lundi','Mardi','Mercredi','Jeudi','Vendredi','Samedi','Dimanche'];
		cWEEKDAYS2 : ARRAY[1..3,1..7] OF STRING[2] := ['Mo','Tu','We','Th','Fr','Sa','Su','Mo','Di','Mi','Do','Fr','Sa','So','Lu','Ma','Me','Je','Ve','Sa','Di'];
	END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        cLANGUAGE_DEFAULT : INT := 1;
        cLANGUAGE_LMAX : INT := 3;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=182*)
    IF LANG = 0 THEN ly := cLANGUAGE_DEFAULT; ELSE ly := MIN(LANG, cLANGUAGE_LMAX); END_IF
    IF WDAY < 1 OR WDAY > 7 THEN
    	RETURN;
    ELSIF LX = 0 THEN
    	RETVAL := cWEEKDAYS[ly, WDAY];
    ELSIF LX = 2 THEN
    	RETVAL := cWEEKDAYS2[ly, WDAY];
    END_IF
    FC_DL_OscWeekdayToString := TRUE;

    (* revisison history

    hm	21. sep. 2008	rev 1.0
    	original version

    hm	19. oct. 2008	rev 1.1
    	changed language setup constants
    *)
END_FUNCTION
