(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscSTRINGTOBUFFER
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU _STRING_TO_BUFFER ｜ License MIT
 *                         来源文件：oscatBasic/_STRING_TO_BUFFER.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION _STRING_TO_BUFFER
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=479*)
    ps ACCESS ADR(STR);
    end := MIN(POS + LEN(STR), UINT_TO_INT(SIZE));
    IF end > 0 THEN end := end -1; END_IF
    FOR i := POS TO end DO
    	PT[i] := ps;
    	ps ACCESS (ADR(ps) + 1);
    END_FOR

    _STRING_TO_BUFFER := i;

    (* revision History

    hm 	5. mar. 2008	rev 1.0
    	original version

    hm	16. mar. 2008	rev 1.1
    	changed type of input SIZE to uint

    hm	13. may. 2008	rev 1.2
    	changed type of pointer to array[1..32767]
    	changed SIZE of string to STRING_LENGTH

    hm	12. nov. 2009	rev 1.3
    	limit end to SIZE - 1

    hm	2. jan 2012	rev 1.4
    	return the position after the input string when finished
    *)

END_FUNCTION
