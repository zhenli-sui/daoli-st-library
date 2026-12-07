(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscREPLACEUML
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU REPLACE_UML ｜ License MIT
 *                         来源文件：oscatBasic/REPLACE_UML.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION REPLACE_UML
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=178*)
    pt ACCESS ADR(STR);
    pto ACCESS ADR(RETVAL);
    ptm ACCESS (ADR(pto) + INT_TO_UDINT(STRING_LENGTH));
    pt1 ACCESS ADR(su);
    pt2 ACCESS (ADR(pt1) + 1);
    L := LEN(STR);
    WHILE pos < L AND pos < STRING_LENGTH DO
    	IF pt < 127 THEN
    		(* no uml character simlply copy the character*)
    		pto := pt;
    	ELSE
    		(* convert the uml character *)
    		TO_UML(pt, su);
    		(* we must make sure pointer are not out of range *)
    		pto := pt1;
    		IF ADR(pto) < ADR(ptm) AND pt2 > 0 THEN
    			pto ACCESS (ADR(pto) + 1);
    			pto := pt2;
    		END_IF
    	END_IF
    	(* increment pointers *)
    	pt ACCESS (ADR(pt) + 1);
    	pto ACCESS (ADR(pto) + 1);
    	pos := pos + 1;
    END_WHILE

    (* properly close the output string *)
    pto := 0;
    REPLACE_UML := TRUE;

    (* revision history
    hm	29. feb 2008	rev 1.0
    	original version

    hm	29. mar. 2008	rev 1.1
    	changed STRING to STRING(STRING_LENGHT)
    	new code to avoid pointer out of range
    	use new function to_uml
    *)

END_FUNCTION
