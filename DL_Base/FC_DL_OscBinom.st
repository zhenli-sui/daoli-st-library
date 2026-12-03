(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscBinom
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.BINOM ｜ 原 POU BINOM ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscBinom : DINT (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=42 *)
	VAR_INPUT
		N : INT;
		K : INT;
	END_VAR
	VAR
		i : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=42*)
    IF 2 * K > N THEN
    	K := N - K;
    END_IF
    IF K > N THEN
    	RETURN;
    ELSIF K = 0 OR K = N THEN
    	FC_DL_OscBinom := 1;
    ELSIF K = 1 THEN
    	FC_DL_OscBinom := N;
    ELSE
    	FC_DL_OscBinom := N;
    	N := N + 1;
    	FOR i := 2 TO K DO
    		FC_DL_OscBinom := FC_DL_OscBinom * (N - i) / i;
    	END_FOR
    END_IF



    (*
    binomialkoeffizient(N, K)
    1  wenn K = 0 return 1
    2  wenn 2k > N
    3      dann führe aus ergebnis \leftarrow binomialkoeffizient(N, N-K)
    4  sonst führe aus ergebnis \leftarrow N
    5          von i \leftarrow 2 bis K
    6              führe aus ergebnis \leftarrow ergebnis \cdot (N + 1 - i)
    7                        ergebnis \leftarrow ergebnis : i
    8  return ergebnis
    *)



    (* revision history
    hm	25. oct. 2008	rev 1.0
    	original version


    *)
END_FUNCTION
