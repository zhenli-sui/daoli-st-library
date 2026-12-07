(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscManual1
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.MANUAL_1 ｜ 原 POU MANUAL_1 ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_OscManual1 (* Automation *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=464 *)
	VAR_INPUT
		IN : BOOL;
		MAN : BOOL;
		M_I : BOOL;
		SET : BOOL;
		RST : BOOL;
	END_VAR
	VAR_OUTPUT
		Q : BOOL;
		STATUS : BYTE;
	END_VAR
	VAR
		S_edge : BOOL;
		r_edge : BOOL;
		edge_ : BOOL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=464*)
    IF NOT MAN THEN
    	Q := IN;
    	STATUS := 100;
    	edge_ := FALSE;
    ELSIF NOT S_edge AND SET THEN
    	Q := TRUE;
    	edge_ := TRUE;
    	STATUS := 101;
    ELSIF NOT r_edge AND RST THEN
    	Q := FALSE;
    	edge_ := TRUE;
    	STATUS := 102;
    ELSIF NOT edge_ THEN
    	Q := M_I;
    	STATUS := 103;
    END_IF

    (* remember levels of FC_DL_OscManual signals *)
    S_edge := SET;
    r_edge := RST;



    (* revision history
    hm	17. jun 2008	rev 1.0
    	original version

    hm	17. oct 2008	rev 1.1
    	deleted unnecessary variable m_edge

    hm	14. mar. 2009	rev 1.2
    	replaced double assignments

    *)
END_FUNCTION_BLOCK
