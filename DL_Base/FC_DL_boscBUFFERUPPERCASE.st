(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscBUFFERUPPERCASE
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU _BUFFER_UPPERCASE ｜ License MIT
 *                         来源文件：oscatBasic/_BUFFER_UPPERCASE.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION _BUFFER_UPPERCASE
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=479*)
    pos := 0;
    WHILE pos < SIZE DO
    	PT[pos] := TO_UPPER(PT[pos]);
    	pos := pos + 1;
    END_WHILE

    _BUFFER_UPPERCASE := TRUE;

    (* revision History
    hm 	20. jan. 2011	rev 1.0
    	original version

    *)

END_FUNCTION
