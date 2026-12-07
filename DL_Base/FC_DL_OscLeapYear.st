(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscLeapYear
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU LEAP_YEAR ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（0 个：无）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscLeapYear : BOOL (* Time and date *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=127 *)
	VAR_INPUT
		YR : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=127*)
    FC_DL_OscLeapYear := (YR * 16384) = 0;

    (* this FC_DL_OscCode was used prior to rev 1.1

    IF YR MOD 400 = 0 THEN FC_DL_OscLeapYear := TRUE;
    ELSIF YR MOD 100 = 0 THEN FC_DL_OscLeapYear := FALSE;
    ELSIF YR MOD 4 =0 THEN FC_DL_OscLeapYear := TRUE;
    ELSE FC_DL_OscLeapYear := FALSE;
    END_IF

    *)

    (* change history

    hm 	2.10.2006		rev 1.1
    	the function now works for any year from 1970 up to 2100

    hm	1. oct 2007		rev 1.2
    	chaged FC_DL_OscCode for higher performance
    *)
END_FUNCTION
