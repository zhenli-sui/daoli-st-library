(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscLISTRETRIEVE
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU LIST_RETRIEVE ｜ License MIT
 *                         来源文件：oscatBasic/LIST_RETRIEVE.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION LIST_RETRIEVE
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=488*)
    (* load pointers *)
    pt ACCESS ADR(LIST);
    po ACCESS ADR(RETVAL);

    IF POS > 0 THEN
    	FOR i := 1 TO LIST_LENGTH DO
    		c := pt[i];
    		IF c = 0 THEN
    			po[o] := 0;
    			IF cnt < POS THEN pt[w + 1] := 0; ELSE pt[w] := 0; END_IF
                LIST_RETRIEVE := TRUE;
    			RETURN;
    		ELSIF cnt = POS AND c <> SEP THEN				(* we have found the element *)
    			po[o] := pt[i];
    			o := o + 1;
    		ELSIF cnt >= POS THEN
    			pt[w] := c;
    			w := w + 1;
    		ELSE
    			w := i;
    		END_IF
    		IF c = SEP THEN cnt := cnt + 1; END_IF
    	END_FOR
    ELSE
    	RETVAL := '';
        LIST_RETRIEVE := FALSE;
    END_IF
    

    (* revision histroy
    hm	28. jun. 2008	rev 1.0
    	original release

    hm	19. jan. 2011	rev 1.1
    	changed string(255) to string(LIST_LENGTH)

    hm	21. mar. 2011	rev 2.0
    	all elements start with SEP
    *)

END_FUNCTION
