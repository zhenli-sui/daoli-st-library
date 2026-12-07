(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscRANGETOWORD
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU RANGE_TO_WORD ｜ License MIT
 *                         来源文件：oscatBasic/RANGE_TO_WORD.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION RANGE_TO_WORD
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=288*)
    RANGE_TO_WORD := DINT_TO_WORD(TRUNC((LIMIT(LOW,X,HIGH)-LOW) * 65535.0 / (HIGH - LOW)));


    (* revision history
    hm	9. jan 2008		rev 1.0
    	original version

    *)

END_FUNCTION
