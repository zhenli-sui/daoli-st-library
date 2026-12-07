(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscCHARCODE
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU CHARCODE ｜ License MIT
 *                         来源文件：oscatBasic/CHARCODE.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION CHARCODE
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=147*)
    IF LEN(STR) = 1 THEN
    	CHARCODE := CODE(STR, 1);
    ELSIF STR <> '' THEN
    	(* construct search string *)
    	search := CONCAT('&', STR);
    	search := CONCAT(search, ';');
    	WHILE pos = 0 AND (i < 4) DO
    		i := i + 1;
    		pos := FIND(cCHARNAMES[i], search);
    	END_WHILE
    	found := MID(cCHARNAMES[i], 1, pos - 1);
    	CHARCODE := CODE(found, 1);
    END_IF




    (* revision history
    hm	13. may. 2008	rev 1.0
    	original version

    hm	19. oct. 2008	rev 1.1
    	changed setup constants

    hm	24. oct. 2008	rev 1.2
    	optimized code
    *)

END_FUNCTION
