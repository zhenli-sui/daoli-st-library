(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscLISTINSERT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU LIST_INSERT ｜ License MIT
 *                         来源文件：oscatBasic/LIST_INSERT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION LIST_INSERT
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=486*)
    (* load pointers *)
    pt ACCESS ADR(LIST);

    IF LEN(INS) + 1 + LEN(LIST) > LIST_LENGTH THEN
    	LIST_INSERT := FALSE;
    ELSE
    	LIST_INSERT := TRUE;
    	(* search for position *)
    	WHILE read < LIST_LENGTH DO
    		IF cnt >= POS THEN
    			CHR_TO_STRING(SEP, sx);
    			INS := CONCAT(sx, INS);
    			LIST := INSERT(LIST, INS, read - 1);
    			LIST_INSERT := TRUE;
    			RETURN;
    		END_IF
    		IF pt[read]  = 0 THEN				(* LIST is too short add empty element *)
    			pt[read] := SEP;
    			pt[read + 1] := 0;
    		END_IF
    		read := read + 1;
    		IF pt[read] = SEP OR pt[read] = 0 THEN cnt := cnt + 1; END_IF
    	END_WHILE
    END_IF



    (* revision histroy
    hm	28. jun. 2008	rev 1.0
    	original release

    hm	17. dec. 2008	rev 1.1
    	changes name of function chr to chr_to_string

    hm	19. jan. 2011	rev 1.2
    	changed string(255) to string(LIST_LENGTH)

    hm	21. mar. 2011	rev 2.0
    	all LIST elements start with SEP
    	
    *)

END_FUNCTION
