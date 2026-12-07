(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscBufferUppercase
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU _BUFFER_UPPERCASE ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：TO_UPPER）、
 *                         全局常量（1 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscToUpper : BYTE (* String *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=180 *)
	VAR_INPUT
		IN : BYTE;
	END_VAR
	VAR
		byteAsInt : USINT;
	END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        cEXTENDED_ASCII : BOOL := TRUE;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=180*)
    byteAsInt := BYTE_TO_USINT(IN);
    IF byteAsInt > 96 AND byteAsInt < 123 THEN
       FC_DL_OscToUpper := IN AND 16#DF;
    ELSIF byteAsInt > 223 AND byteAsInt <> 247 AND byteAsInt <> 255 AND cEXTENDED_ASCII THEN
       FC_DL_OscToUpper := IN AND 16#DF;
    ELSE
       FC_DL_OscToUpper := IN;
    END_IF




    (* revision history
    hm	6. mar. 2008	rev 1.0
    	original version

    hm	19. oct. 2008	rev 1.1
    	changed setup constants

    ks	25. oct. 2008	rev 1.2
    	optimized FC_DL_OscCode

    hm 16. jan 2009	rev 1.3
    	corrected an error IN module

    *)
END_FUNCTION

FUNCTION FC_DL_OscBufferUppercase : BOOL (* Buffer Management *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=479 *)
	VAR_INPUT
		PT : REFERENCE TO ARRAY[0..32000] OF BYTE;
		SIZE : INT;
	END_VAR
	VAR
		pos : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=479*)
    pos := 0;
    WHILE pos < SIZE DO
    	PT[pos] := FC_DL_OscToUpper(PT[pos]);
    	pos := pos + 1;
    END_WHILE

    FC_DL_OscBufferUppercase := TRUE;

    (* revision History
    hm 	20. jan. 2011	rev 1.0
    	original version

    *)
END_FUNCTION
