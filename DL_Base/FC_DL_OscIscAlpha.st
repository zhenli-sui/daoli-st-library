(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscIscAlpha
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU ISC_ALPHA ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（0 个：无）、
 *                         全局常量（1 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscIscAlpha : BOOL (* String *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=169 *)
	VAR_INPUT
		IN : BYTE;
	END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        cEXTENDED_ASCII : BOOL := TRUE;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=169*)
    IF cEXTENDED_ASCII THEN
    	FC_DL_OscIscAlpha := (IN > 64 AND IN < 91) OR (IN > 191  AND IN <> 215 AND IN <> 247) OR (IN > 96 AND IN < 123);
    ELSE
    	FC_DL_OscIscAlpha := (IN > 64 AND IN < 91) OR (IN > 96 AND IN < 123);
    END_IF

    (* revision history
    hm	6. mar. 2008	rev 1.0
    	original version

    hm	19. oct. 2008	rev 1.1
    	changes setup constants
    *)

END_FUNCTION
