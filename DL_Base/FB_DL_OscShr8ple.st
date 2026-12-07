(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscShr8ple
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.SHR_8PLE ｜ 原 POU SHR_8PLE ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_OscShr8ple (* FF Edge triggered *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=251 *)
	VAR_INPUT
		DIN : BOOL;
		DLOAD : BYTE;
		CLK : BOOL;
		UP : BOOL := 1;
		LOAD : BOOL;
		RST : BOOL;
	END_VAR
	VAR_OUTPUT
		DOUT : BOOL;
	END_VAR
	VAR
		edge_ : BOOL := 1;
		register : BYTE;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=251*)
    (* flankenerkennung CLK wird high und edge_ war high reset ist nicht aktiv und set ist nicht aktiv *)
    IF CLK AND edge_ AND NOT RST THEN
    	edge_ := FALSE;	(* flanke wurde erkannt und weitere flankenerkennung wird verhindert bis edge_ wieder true ist *)
    	(* hier ist der FC_DL_OscCode für das flankenevent *)
    	IF UP THEN						(*shift UP *)
    		register := SHL(register,1);
    		register.0 := DIN;
    		DOUT := register.7;
    	ELSE								(* shift down *);
    		register := SHR(register,1);
    		register.7 := DIN;
    		DOUT := register.0;
    	END_IF
    	IF LOAD THEN							(* the byte on DIN will be loaded if LOAD = true *)
    		register := DLOAD;
    		IF UP THEN DOUT := register.7; ELSE DOUT := register.0; END_IF
    	END_IF
    END_IF
    IF NOT CLK THEN edge_ := TRUE; END_IF	(* sobald CLK wieder low wird warten auf nächste flanke *)
    IF RST THEN									(* wenn reset aktiv dann ausgang rücksetzen *)
    	register := 0;
    	DOUT := FALSE;
    END_IF

END_FUNCTION_BLOCK
