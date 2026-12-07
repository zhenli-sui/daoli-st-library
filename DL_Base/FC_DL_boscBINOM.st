(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscBINOM
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU BINOM ｜ License MIT
 *                         来源文件：oscatBasic/BINOM.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION BINOM
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=42*)
    IF 2 * K > N THEN
    	K := N - K;
    END_IF
    IF K > N THEN
    	RETURN;
    ELSIF K = 0 OR K = N THEN
    	BINOM := 1;
    ELSIF K = 1 THEN
    	BINOM := N;
    ELSE
    	BINOM := N;
    	N := N + 1;
    	FOR i := 2 TO K DO
    		BINOM := BINOM * (N - i) / i;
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
