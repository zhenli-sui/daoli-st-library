(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscLtch
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.LTCH ｜ 原 POU LTCH ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_OscLtch (* FF pulse triggered *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=242 *)
	VAR_INPUT
		D : BOOL;
		L : BOOL;
		RST : BOOL;
	END_VAR
	VAR_OUTPUT
		Q : BOOL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=242*)
    (* as long as L is true, the latch is transparent and and change of D is transferred to Q *)
    (* of course only when there is no asynchronous reset *)
    IF RST THEN				(* if asynchronous reset then Q=0 *)
    	Q := FALSE;
    ELSIF L THEN			(* latch is transparent *)
    	Q := D;
    END_IF


    (* revision history
    hm	4. aug 2006		rev 1.0
    	original version

    hm	27. dec 2007	rev 1.1
    	changed FC_DL_OscCode for better performance

    hm	30. oct. 2008	rev 1.2
    	deleted unnecessary init with 0

    *)
END_FUNCTION_BLOCK
