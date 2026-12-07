(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFINDP
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU FINDP ｜ License MIT
 *                         来源文件：oscatBasic/FINDP.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FINDP
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=159*)
    ls := LEN(STR);
    lx := LEN(SRC);
    IF ls < lx OR lx = 0 THEN RETURN; END_IF
    stp := ls - lx + 1;
    FOR i := MAX(POS,1) TO stp DO
    	IF MID(STR,lx,i) = SRC THEN
    		FINDP := i;
    		RETURN;
    	END_IF
    END_FOR
    FINDP := 0;

    (* revision histroy
    hm	4. feb. 2008	rev 1.0
    	original release

    hm	29. feb 2008	rev 1.1
    	ADDED MAX(POS,1) in loop initialization

    hm	29. mar. 2008	rev 1.2
    	changed STRING to STRING(STRING_LENGTH)
    *)

END_FUNCTION
