(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFIB
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU FIB ｜ License MIT
 *                         来源文件：oscatBasic/FIB.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FIB
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=50*)
    IF X < 0 OR X > 46 THEN
    	FIB := -1;
    ELSIF X < 2 THEN
    	FIB := X;
    	RETURN;
    ELSE
    	(* the fibonacci number is the sum of the two suceeding fibonaci numbers *)
    	(* we store the numbers alternatively in t1 and t2 depending on pt *)
    	t2 := 1;
    	WHILE X > 3 DO
    		X := X-2;
    		t1 := t1 + t2;
    		t2 := t1 + t2;
    	END_WHILE
    	IF X > 2 THEN t1 := t1 + t2; END_IF
    	FIB := t1 + t2;
    END_IF

    (* alternative code for very big numbers

    IF X < 31 THEN
    	FIB := 0.4472136 * (expn(1.618034,X) - expn(-0.618034,X));
    ELSE
    	FIB := 0.4472133 * expn(1.618034,X);
    END_IF

    *)

    (* revision history
    hm		27. dec 2007	rev 1.0
    	original version

    hm		2. jan 2008	rev 1.1
    	deleted unused variable pt

    hm		10. mar 2008	rev 1.2
    	changed output to dint instead of real

    hm		26. mar. 2008	rev 1.3
    	function now returns -1 for input < 0 or > 46

    *)

END_FUNCTION
