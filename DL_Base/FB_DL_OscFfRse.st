(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscFfRse
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.FF_RSE ｜ 原 POU FF_RSE ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_OscFfRse (* FF Edge triggered *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=242 *)
	VAR_INPUT
		CS : BOOL;
		CR : BOOL;
		RST : BOOL;
	END_VAR
	VAR_OUTPUT
		Q : BOOL;
	END_VAR
	VAR
		es : BOOL;
		er : BOOL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=242*)
    IF RST THEN
    	(* asynchronous reset *)
    	Q := FALSE;
    ELSIF CR AND NOT er THEN
    	(* rising edge on CR *)
    	Q := FALSE;
    ELSIF CS AND NOT es THEN
    	(* rising edge on CS *)
    	Q := TRUE;
    END_IF

    es := CS;
    er := CR;

    (* revision history

    hm	16. jul. 2008	rev 1.0
    	original version

    *)




END_FUNCTION_BLOCK
