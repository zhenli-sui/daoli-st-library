(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscCODE
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU CODE ｜ License MIT
 *                         来源文件：oscatBasic/CODE.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION CODE
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=149*)
    IF POS < 1 OR POS > LEN(STR) THEN
    	CODE := 0;
    	RETURN;
    ELSE
    	PT ACCESS (ADR(STR) + POS - 1);
    	CODE := PT;
    END_IF

    (* revision history
    hm	9. mar. 2008	rev 1.0
    	original version

    hm	29. mar. 2008	rev 1.1
    	changed STRING to STRING(STRING_LENGTH)
    *)

END_FUNCTION
