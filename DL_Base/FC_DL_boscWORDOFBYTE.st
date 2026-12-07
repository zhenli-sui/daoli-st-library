(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscWORDOFBYTE
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU WORD_OF_BYTE ｜ License MIT
 *                         来源文件：oscatBasic/WORD_OF_BYTE.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION WORD_OF_BYTE
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=234*)
    WORD_OF_BYTE := SHL(BYTE_TO_WORD(B1),8) OR BYTE_TO_WORD(B0);

    (* revision history
    hm	24. jan 2007	rev 1.0
    	original version

    hm	2. jan 2008	rev 1.1
    	improved performance

    hm	19. feb 2008	rev 1.2
    	replaced and with or for better compatibility

    hm	23. apr. 2008	rev 1.3
    	reverse order of inputs to be more logical

    hm	18. jul. 2009	rev 1.4
    	added type conversions for compatibility reasons

    *)

END_FUNCTION
