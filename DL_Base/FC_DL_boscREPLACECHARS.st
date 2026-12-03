(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscREPLACECHARS
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU REPLACE_CHARS ｜ License MIT
 *                         来源文件：oscatBasic/REPLACE_CHARS.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION REPLACE_CHARS
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=177*)
    RETVAL := STR;
    (* make sure REP and SRC are of same length and length is > 0 *)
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
    REPLACE_CHARS := TRUE;


    (* revision history
    hm	14. may. 2008	rev 1.0
    	original version

    *)

END_FUNCTION
