(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscLISTGET
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU LIST_GET ｜ License MIT
 *                         来源文件：oscatBasic/LIST_GET.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION LIST_GET
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=485*)
    pt ACCESS ADR(LIST);							(* load pointers *)
    po ACCESS ADR(LIST_GET);

    REPEAT
    	c := pt[i];
    	IF cnt = POS THEN						(* copy element to output string *)
    		IF c = SEP  THEN EXIT; END_IF		(* next element stop copy and finish *)
    		po[o] := c;
    		o := o + 1;
    	ELSIF c = SEP THEN
    		cnt := cnt + 1;
    	END_IF
    	i := i + 1;
    UNTIL
    	(i = LIST_LENGTH) OR (c = 0)
    END_REPEAT
    po[o] := 0;						(* close the output string *)



    (* revision histroy
    hm	20. jun. 2008	rev 1.0
    	original release

    hm	19. jan. 2011	rev 1.1
    	changed string(255) to strring(LIST_LENGTH)

    hm	21. mar. 2011	rev 2.0
    	all LIST elements start with SEP
    *)

END_FUNCTION
