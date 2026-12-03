(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscParity
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.PARITY ｜ 原 POU PARITY ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscParity : BOOL (* Gate logic *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=230 *)
	VAR_INPUT
		IN : DWORD;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=230*)
    WHILE IN > 0 DO
    	FC_DL_OscParity := FC_DL_OscParity XOR IN.0 XOR IN.1 XOR IN.2 XOR IN.3;
    	IN := SHR(IN,4);
    END_WHILE

    (* FC_DL_OscCode before rev 1.2
    WHILE IN > 0 DO
    	IF IN.0 THEN cnt := cnt +1; END_IF
    	IN := SHR(IN,1);
    END_WHILE
    IF (cnt MOD 2) = 1 THEN FC_DL_OscParity := TRUE; ELSE FC_DL_OscParity := FALSE; END_IF
    *)

    (* revision history

    rev 1.0 hm 1 sep 2006
    	original version

    rev 1.1 hm 10.9.2007
    	changed algorithm to improve performance

    rev 1.2	hm	8 dec 2007
    	changed algorithm to improve performance

    rev 1.3	hm	18 feb 2008
    	changed algorithm to improve performance
    *)
END_FUNCTION
