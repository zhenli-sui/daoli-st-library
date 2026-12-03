(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscDriver4c
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.DRIVER_4C ｜ 原 POU DRIVER_4C ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_OscDriver4c (* Automation *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=455 *)
	VAR_INPUT
		IN : BOOL;
		RST : BOOL;
		TIMEOUT : TIME;
		SX : ARRAY[1..7] OF BYTE := [1,3,7,15];
	END_VAR
	VAR_OUTPUT
		SN : INT;
		Q0 : BOOL;
		Q1 : BOOL;
		Q2 : BOOL;
		Q3 : BOOL;
	END_VAR
	VAR
		off : TON;
		edge_ : BOOL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=455*)
    IF RST OR off.Q THEN
    	SN := 0;
    ELSIF IN AND NOT edge_ THEN
    	SN := SN + 1;
    	IF SN > 7 OR SX[SN] = 0 THEN SN := 0; END_IF
    END_IF
    edge_ := IN;
    IF SN > 0 THEN
    	Q0 := SX[SN].0;
    	Q1 := SX[SN].1;
    	Q2 := SX[SN].2;
    	Q3 := SX[SN].3;
    ELSE
    	Q0 := FALSE;
    	Q1 := FALSE;
    	Q2 := FALSE;
    	Q3 := FALSE;
    END_IF

    (* maximaum TIMEOUT *)
    IF TIMEOUT > t#0s THEN off(IN := SN > 0, PT := TIMEOUT); END_IF


    (* revision history
    hm	23. mar. 2009	rev 1.0
    	original version

    *)
END_FUNCTION_BLOCK
