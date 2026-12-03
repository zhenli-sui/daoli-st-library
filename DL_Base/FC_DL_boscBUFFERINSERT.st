(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscBUFFERINSERT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU _BUFFER_INSERT ｜ License MIT
 *                         来源文件：oscatBasic/_BUFFER_INSERT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION _BUFFER_INSERT
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=478*)
    lx := LEN(STR);
    end := POS + lx;
    (* first move the upper part of the buffer to make space for the string *)
    FOR i := UINT_TO_INT(SIZE) - 1 TO end BY -1 DO
    	PT[i] := PT[i-lx];
    END_FOR
    (* copy the string *)
    _BUFFER_INSERT := _STRING_TO_BUFFER(STR, POS, ADR(PT), SIZE);


    (* revision History
    hm 	9. mar. 2008	rev 1.0
    	original version

    hm	16. mar. 2008	rev 1.1
    	changed type of input SIZE to uint

    hm	13. may. 2008	rev 1.2
    	changed type of pointer to array[1..32767]
    	changed SIZE of string to STRING_LENGTH

    hm	23. mar. 2009	rev 1.3
    	avoid writing to input POS

    hm	12. nov. 2009	rev 1.4
    	code optimized

    hm 2. jan 2012	rev 1.5
    	function now returns the next position after the input string

    *)

END_FUNCTION
