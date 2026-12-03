(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscClickDec
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.CLICK_DEC ｜ 原 POU CLICK_DEC ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_OscClickDec (* Generators *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=190 *)
	VAR_INPUT
		IN : BOOL;
		TC : TIME;
	END_VAR
	VAR_OUTPUT
		Q0 : BOOL;
		Q1 : BOOL;
		Q2 : BOOL;
		Q3 : BOOL;
	END_VAR
	VAR
		tx : TP;
		edge_ : BOOL;
		cnt : INT := -1;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=190*)
    (* Q shall only be active for one cycle only *)
    IF IN = FALSE THEN
    	Q0 := FALSE;
    	Q1 := FALSE;
    	Q2:= FALSE;
    	Q3 := FALSE;
    END_IF

    IF IN AND NOT edge_ AND NOT tx.Q THEN
    	(* a rising edge_ on IN sets the counter to 0 *)
    	cnt := 0;
    ELSIF tx.Q AND NOT IN AND edge_ THEN
    	(* count falling edges when tp.q is true *)
    	cnt := cnt + 1;
    ELSIF NOT tx.Q THEN
    	CASE cnt OF
    		0 : Q0 := TRUE;
    		1 : Q1 := TRUE;
    		2 : Q2 := TRUE;
    		3 : Q3 := TRUE;
    	END_CASE
    	cnt := -1;
    END_IF

    (* remember the status of IN *)
    edge_ := IN;
    tx(IN := IN, PT := TC);



    (* revision history

    hm 17. jul. 2008	rev 1.0
    	original version released

    hm	14. mar. 2009	rev 1.1
    	removed double assignments

    *)
END_FUNCTION_BLOCK
