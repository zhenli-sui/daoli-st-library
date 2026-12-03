(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscDirToDeg
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU DIR_TO_DEG ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（0 个：无）、
 *                         全局常量（2 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscDirToDeg : INT (* Conversion *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=360 *)
	VAR_INPUT
		DIR : STRING[3];
		L : INT;
	END_VAR
	VAR
		ly : INT;
		i : INT;
		cDIRS : ARRAY[1..3,0..15] OF STRING[3] := ['N','NNE','NE','ENE','E','ESE','SE','SSE','S','SSW','SW','WSW','W','WNW','NW','NNW','N','NNO','NO','ONO','O','OSO','SO','SSO','S','SSW','SW','WSW','W','WNW','NW','NNW','N','NNO','NO','ONO','O','OSO','SO','SSO','S','SSW','SW','WSW','W','WNW','NW','NNW'];
	END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        cLOCATION_DEFAULT : INT := 1;
        cLOCATION_LMAX : INT := 5;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=360*)
    IF L = 0 THEN ly := cLOCATION_DEFAULT; ELSE ly := MIN(L, cLOCATION_LMAX); END_IF
    FOR i := 0 TO 15 DO
    	IF cDIRS[ly, i] = DIR THEN EXIT; END_IF
    END_FOR
    FC_DL_OscDirToDeg := (i * 45 + 1 / 2);






    (* revision histroy
    hm	22. oct. 2008	rev 1.1
    	original release

    *)
END_FUNCTION
