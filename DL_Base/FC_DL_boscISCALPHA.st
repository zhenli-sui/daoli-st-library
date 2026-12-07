(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscISCALPHA
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU ISC_ALPHA ｜ License MIT
 *                         来源文件：oscatBasic/ISC_ALPHA.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION ISC_ALPHA
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=169*)
    IF cEXTENDED_ASCII THEN
    	ISC_ALPHA := (IN > 64 AND IN < 91) OR (IN > 191  AND IN <> 215 AND IN <> 247) OR (IN > 96 AND IN < 123);
    ELSE
    	ISC_ALPHA := (IN > 64 AND IN < 91) OR (IN > 96 AND IN < 123);
    END_IF

    (* revision history
    hm	6. mar. 2008	rev 1.0
    	original version

    hm	19. oct. 2008	rev 1.1
    	changes setup constants
    *)

END_FUNCTION
