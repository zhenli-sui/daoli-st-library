(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscBUFFERCOMP
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU BUFFER_COMP ｜ License MIT
 *                         来源文件：oscatBasic/BUFFER_COMP.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION BUFFER_COMP
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=480*)
    (* search for first character match *)
    IF SIZE2 <= SIZE1 THEN
    	end := SIZE1 - SIZE2;
    	firstbyte := PT2[0];
    	FOR i := START TO end DO
    		IF PT1[i] = firstbyte THEN
    			(* first character matches, now compare rest of array *)
    			j := 1;
    			WHILE j < SIZE2 DO
    				IF PT2[j] <> PT1[j+i] THEN EXIT; END_IF
    				j := j + 1;
    			END_WHILE
    			(* when j > SIZE2 a match was found return the position i in buffer1 *)
    			IF j = SIZE2 THEN
    				BUFFER_COMP := i;
    				RETURN;
    			END_IF
    		END_IF
    	END_FOR
    END_IF
    BUFFER_COMP := -1;


    (*
    hm 14. nov. 2008	rev 1.0
    	original version

    hm	12. nov. 2009	rev 1.1
    	performance increase

    *)

END_FUNCTION
