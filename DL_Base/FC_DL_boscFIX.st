(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFIX
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU FIX ｜ License MIT
 *                         来源文件：oscatBasic/FIX.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FIX
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=160*)
    (* make sure L does not exceed the limits of a string *)
    N := LIMIT(0,L,STRING_LENGTH) - LEN(STR);
    IF N <= 0 THEN
    	(* truncate the string at length N *)
    	IF M = 1 THEN
    		RETVAL := RIGHT(STR,L);
    	ELSE
    		RETVAL := LEFT(STR,L);
    	END_IF
    ELSIF M = 1 THEN
    	(* connect fill characters at the beginning *)
    	FILL(C,N, SX);
    	RETVAL := CONCAT(SX,STR);
    ELSIF M = 2 THEN
    	(* center STR beween fill characters *)
    	(* for an uneven number of fill characters, there is one more at the end *)
    	FILL(C,SHR(N+1,1), SX);
    	RETVAL := CONCAT(STR,SX);
    	SX := LEFT(SX,SHR(N,1));
    	RETVAL := CONCAT(SX,RETVAL);
    ELSE
    	(* connect fill characters at the end *)
    	FILL(C,N, SX);
    	RETVAL := CONCAT(STR,SX);
    END_IF
    FIX := TRUE;

    (* revision histroy
    hm	29. mar. 2008	rev 1.0
    	original release

    *)

END_FUNCTION
