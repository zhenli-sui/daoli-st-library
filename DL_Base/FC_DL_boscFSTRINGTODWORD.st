(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFSTRINGTODWORD
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU FSTRING_TO_DWORD ｜ License MIT
 *                         来源文件：oscatBasic/FSTRING_TO_DWORD.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FSTRING_TO_DWORD
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=162*)
    IF LEFT(IN, 2) = '2#' THEN
    	(* we need to convert binary *)
    	FSTRING_TO_DWORD := BIN_TO_DWORD(RIGHT(IN, LEN(IN) - 2));
    ELSIF LEFT(IN, 2) = '8#' THEN
    	(* weneed to convert octals *)
    	FSTRING_TO_DWORD := OCT_TO_DWORD(RIGHT(IN, LEN(IN) - 2));
    ELSIF LEFT(IN, 3) = '16#' THEN
    	(* we need to convert hexadecimal *)
    	FSTRING_TO_DWORD := HEX_TO_DWORD(RIGHT(IN, LEN(IN) - 3));
    ELSE
    	(* we assume decimal representation *)
        CLEAN(IN,'0123456789', temp);
    	FSTRING_TO_DWORD := DEC_TO_DWORD(temp);
    END_IF


    (* revision histroy
    hm	18. jun. 2008	rev 1.0
    	original release

    hm	20. sep. 2008	rev 1.1
    	changed length of input dtring from 20 to 40


    *)

END_FUNCTION
