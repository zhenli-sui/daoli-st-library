(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscDWORDOFWORD
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU DWORD_OF_WORD ｜ License MIT
 *                         来源文件：oscatBasic/DWORD_OF_WORD.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION DWORD_OF_WORD
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=226*)
    DWORD_OF_WORD := SHL(WORD_TO_DWORD(W1),16) OR WORD_TO_DWORD(W0);


    (* revision history

    hm	18. jul. 2009	rev 1.0
    	original version

    *)

END_FUNCTION
