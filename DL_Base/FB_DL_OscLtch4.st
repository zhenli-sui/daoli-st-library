(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscLtch4
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.LTCH_4 ｜ 原 POU LTCH_4 ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_OscLtch4 (* FF pulse triggered *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=246 *)
	VAR_INPUT
		D0 : BOOL;
		D1 : BOOL;
		D2 : BOOL;
		D3 : BOOL;
		L : BOOL;
		RST : BOOL;
	END_VAR
	VAR_OUTPUT
		Q0 : BOOL;
		Q1 : BOOL;
		Q2 : BOOL;
		Q3 : BOOL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=246*)
    (* as long as L is true, the latch is transparent and and change of D is transferred to Q *)
    (* of course only when there is no asynchronous reset *)
    IF RST THEN			(* if asynchronous reset then Q=0 *)
    	Q0 := FALSE;
    	Q1 := FALSE;
    	Q2 := FALSE;
    	Q3 := FALSE;
    ELSIF L THEN			(* latch is transparent *)
    	Q0 := D0;
    	Q1 := D1;
    	Q2 := D2;
    	Q3 := D3;
    END_IF

    (* revision history
    hm	4. aug 2006	rev 1.0
    	original version

    hm	27. dec 2007	rev 1.1
    	changed FC_DL_OscCode for better performance

    hm	30. oct. 2008	rev 1.2
    	deleted unnecessary init with 0

    hm	14. mar. 2009	rev 1.3
    	removed double assignments

    *)
END_FUNCTION_BLOCK
