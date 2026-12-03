(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscDELCHARS
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU DEL_CHARS ｜ License MIT
 *                         来源文件：oscatBasic/DEL_CHARS.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION DEL_CHARS
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=151*)
    (* copy input string *)
    RETVAL := IN;
    stop := LEN(IN);
    WHILE pos <= stop DO
    	IF FIND(CX, MID(RETVAL, 1, pos)) > 0 THEN
    		(* wrong chracter needs to be deleted *)
    		RETVAL := DELETE(RETVAL, 1, pos);
    		stop := stop - 1;	(* the string is one character shorter now *)
    	ELSE
    		(* charcter not found skip to next one *)
    		pos := pos + 1;
    	END_IF
    END_WHILE
    DEL_CHARS := TRUE;


    (* revision history

    hm		18. jun. 2008	rev 1.0		
    	original version 


    *)

END_FUNCTION
