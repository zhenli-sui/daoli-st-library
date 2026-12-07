(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscBYTEOFBIT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU BYTE_OF_BIT ｜ License MIT
 *                         来源文件：oscatBasic/BYTE_OF_BIT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION BYTE_OF_BIT
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=215*)
    BYTE_OF_BIT := SHL(SHL(SHL(SHL(SHL(SHL(SHL(BOOL_TO_BYTE(B7),1) OR BOOL_TO_BYTE(B6),1) OR BOOL_TO_BYTE(B5),1) OR BOOL_TO_BYTE(B4),1)
    	OR BOOL_TO_BYTE(B3),1) OR BOOL_TO_BYTE(B2),1) OR BOOL_TO_BYTE(B1),1) OR BOOL_TO_BYTE(B0);


    (* revision history

    hm	4. aug 2006		rev 1.0
    	original version

    hm	18. feb. 2008	rev 1.1
    	improved performance

    *)

END_FUNCTION
