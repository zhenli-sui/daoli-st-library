(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscClickCnt
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.CLICK_CNT ｜ 原 POU CLICK_CNT ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_OscClickCnt (* Generators *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=189 *)
	VAR_INPUT
		IN : BOOL;
		N : INT;
		TC : TIME;
	END_VAR
	VAR_OUTPUT
		Q : BOOL;
	END_VAR
	VAR
		tx : TP;
		edge_ : BOOL;
		cnt : INT := -1;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=189*)
    (* Q shall only be active for one cycle only *)
    Q := FALSE;

    IF IN AND NOT edge_ AND NOT tx.Q THEN
    	(* a rising edge_ on IN sets the counter to 0 *)
    	cnt := 0;
    ELSIF tx.Q AND NOT IN AND edge_ THEN
    	(* count falling edges when tp.Q is true *)
    	cnt := cnt + 1;
    ELSIF NOT tx.Q THEN
    	Q := cnt = N;
    	cnt := -1;
    END_IF

    (* remember the status of IN *)
    edge_ := IN;
    tx(IN := IN, PT := TC);


    (* revision history

    hm 	16. jul. 2008	rev 1.0
    	original version released


    *)
END_FUNCTION_BLOCK
