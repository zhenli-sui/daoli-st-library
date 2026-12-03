(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscShr8ude
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.SHR_8UDE ｜ 原 POU SHR_8UDE ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_OscShr8ude (* FF Edge triggered *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=252 *)
	VAR_INPUT
		SET : BOOL;
		D0 : BOOL;
		D7 : BOOL;
		CLK : BOOL;
		DN : BOOL;
		RST : BOOL;
	END_VAR
	VAR_OUTPUT
		Q0 : BOOL;
		Q1 : BOOL;
		Q2 : BOOL;
		Q3 : BOOL;
		Q4 : BOOL;
		Q5 : BOOL;
		Q6 : BOOL;
		Q7 : BOOL;
	END_VAR
	VAR
		trig : R_TRIG;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=252*)
    (* trig.Q signals a rising edge on CLK *)
    trig(CLK := CLK);

    IF SET OR RST THEN
    	Q0 := NOT RST;
    	Q1 := Q0;
    	Q2 := Q0;
    	Q3 := Q0;
    	Q4 := Q0;
    	Q5 := Q0;
    	Q6 := Q0;
    	Q7 := Q0;
    ELSIF trig.Q THEN
    	IF DN THEN
    		Q0 := Q1;
    		Q1 := Q2;
    		Q2 := Q3;
    		Q3 := Q4;
    		Q4 := Q5;
    		Q5 := Q6;
    		Q6 := Q7;
    		Q7 := D7;
    	ELSE
    		Q7 := Q6;
    		Q6 := Q5;
    		Q5 := Q4;
    		Q4 := Q3;
    		Q3 := Q2;
    		Q2 := Q1;
    		Q1 := Q0;
    		Q0 := D0;
    	END_IF
    END_IF



    (* revision history
    hm	4. aug. 2006	rev 1.0
    	original version

    hm	25. oct. 2008	rev 1.1
    	optimized FC_DL_OscCode

    hm	14. mar. 2009	rev 1.2
    	removed double assignments

    *)
END_FUNCTION_BLOCK
