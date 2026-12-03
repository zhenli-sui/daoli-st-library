(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscBITLOADDW
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU BIT_LOAD_DW ｜ License MIT
 *                         来源文件：oscatBasic/BIT_LOAD_DW.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION BIT_LOAD_DW
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=211*)
    IF VAL THEN
    	BIT_LOAD_DW := IN OR SHL(dat,POS);
    ELSE
    	BIT_LOAD_DW := IN AND (NOT SHL(dat,POS));
    END_IF


    (* revision history
    hm	29. feb 2008	rev 1.0
    	original version

    hm	16. mar 2008	rev 1.1
    	change input bit to VAL for compatibility reasons
    *)

END_FUNCTION
