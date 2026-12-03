(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscRnd
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU RND ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（2 个：CEIL, EXPN）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscCeil : INT (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=43 *)
	VAR_INPUT
		X : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=43*)
    FC_DL_OscCeil := REAL_TO_INT(X);
    IF FC_DL_OscCeil < X THEN
    	FC_DL_OscCeil := FC_DL_OscCeil + 1;
    END_IF


    (* revision history
    hm	7. feb. 2007	rev 1.0
    	original version

    hm	21. mar. 2008	rev 1.1
    	use REAL_TO_INT instead of trunc for compatibility reasons

    *)

END_FUNCTION

FUNCTION FC_DL_OscExpn : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=49 *)
	VAR_INPUT
		X : REAL;
		N : INT;
	END_VAR
	VAR
		sign : BOOL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=49*)
    sign := N.15;
    N := ABS(N);
    IF N.0 THEN FC_DL_OscExpn := X; ELSE FC_DL_OscExpn := 1.0; END_IF
    N := (N / 2);
    WHILE N > 0 DO
       X := X * X;
       IF N.0 THEN FC_DL_OscExpn := FC_DL_OscExpn * X; END_IF
       N := (N / 2);
    END_WHILE
    IF sign THEN FC_DL_OscExpn := 1.0 / FC_DL_OscExpn; END_IF



    (* revision history
    hm	4. dec 2007	rev 1.0
    	original version

    hm	22. oct. 2008	rev 1.1
    	optimized FC_DL_OscCode

    hm	10. mar. 2009	rev 1.2
    	removed nested comments
    	real constants updated to new systax using dot

    *)
END_FUNCTION

FUNCTION FC_DL_OscRnd : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=64 *)
	VAR_INPUT
		X : REAL;
		N : INT;
	END_VAR
	VAR
		M : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=64*)
    IF X = 0.0 THEN
    	FC_DL_OscRnd := 0.0;
    ELSE
    	M := FC_DL_OscExpn(10.0,N - FC_DL_OscCeil(LOG(ABS(X))));
    	FC_DL_OscRnd := DINT_TO_REAL(REAL_TO_DINT(X * M)) / M;
    END_IF


    (* revision history
    hm	11. mar 2008	rev 1.0
    	original version

    hm	26. oct. 2008	rev 1.1
    	FC_DL_OscCode optimization

    hm	10. mar. 2009	rev 1.2
    	real constants updated to new systax using dot																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																											

    *)


END_FUNCTION
