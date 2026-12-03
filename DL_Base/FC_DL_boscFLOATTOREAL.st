(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFLOATTOREAL
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU FLOAT_TO_REAL ｜ License MIT
 *                         来源文件：oscatBasic/FLOAT_TO_REAL.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FLOAT_TO_REAL
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=160*)
    pt ACCESS ADR(FLT);
    stop := LEN(FLT);

    (* we first check for sign and exit if first number or dot is reached *)
    FOR i := 1 TO stop DO
    	X := pt[i];
        intX := BYTE_TO_USINT(X);
    	IF intX > 47 AND intX < 58 OR intX = 46 THEN
    		EXIT;
    	ELSIF intX = 45 THEN
    		(* code 45 is sign *)
    		sign := -1;
    	END_IF
    END_FOR

    (* now we scan numbers till end or dot or E is reached *)
    FOR i := i TO stop DO
    	X := pt[i];
        intX := BYTE_TO_USINT(X);
    	IF intX = 44 OR intX = 46 OR intX = 69 OR intX = 101 THEN
    		EXIT;
    	(* calculate the value of the digit *)
    	ELSIF intX > 47 AND intX < 58 THEN
    		tmp := tmp * 10 + intX - 48;
    	END_IF
    END_FOR

    (* process the portion after the comma if comma or dot is reached exit if exponent starts *)
    IF X = 44 OR X = 46 THEN
    	FOR i := i + 1 TO stop DO
    		X := pt[i];
            intX := BYTE_TO_USINT(X);
    		IF intX = 69 OR intX = 101 THEN
    			EXIT;
    		ELSIF intX > 47 AND intX < 58 THEN
    			tmp := tmp * 10 + intX - 48;
    			d := d - 1;
    		END_IF
    	END_FOR
    END_IF

    (* process exponent if present *)
    IF intX = 69 OR intX = 101 THEN
    	d := d + DEC_TO_INT(RIGHT(FLT, stop - i));
    END_IF

    FLOAT_TO_REAL :=  EXPN(10, d) * DINT_TO_REAL(tmp * sign);




    (* revision histroy
    hm	22. jun. 2008	rev 1.0
    	original release

    hm	2. oct. 2008	rev 1.1
    	fixed an error, characters 8 and 9 would not be converted

    hm	22. oct. 2008	rev 1.2
    	last fix was not done correctly

    hm	23. oct. 2008	rev 1.3
    	optimzed code
    *)

END_FUNCTION
