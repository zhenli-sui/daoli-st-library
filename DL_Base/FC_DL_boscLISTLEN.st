(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscLISTLEN
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU LIST_LEN ｜ License MIT
 *                         来源文件：oscatBasic/LIST_LEN.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION LIST_LEN
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=487*)
    pt ACCESS ADR(LIST);
    LIST_LEN := 0;
    REPEAT
    	c := pt[pos];
    	IF c = SEP THEN LIST_LEN := LIST_LEN + 1; END_IF
    	pos := pos + 1;
    UNTIL
    	c = 0 OR pos > LIST_LENGTH
    END_REPEAT



    (* revision histroy
    hm	25. jun. 2008	rev 1.0
    	original release

    hm	16. oct. 2008	rev 1.1
    	fixed a problem where LIST_LEN would only work up to LIST_LENGTH

    hm	19. jan. 2001	rev 1.2
    	changed string(255) to string(LIST_LENGTH)

    hm	21. mar. 2011	rev 2.0
    	all LIST elements start with SEP

    *)

END_FUNCTION
