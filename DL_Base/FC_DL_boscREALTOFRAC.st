(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscREALTOFRAC
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU REAL_TO_FRAC ｜ License MIT
 *                         来源文件：oscatBasic/REAL_TO_FRAC.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION REAL_TO_FRAC
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=64*)
    IF X < 0.0 THEN
    	sign := TRUE;								(* Vorzeichen merken *)
    	X := ABS(X);								(* Absolutwert berechnen *)
    END_IF

    REPEAT
    	X_gerundet := REAL_TO_DINT(X);

    	(* Zaehler berechnen *)
    	temp := Numerator * X_gerundet + Numerator_old;		(* Zaehler um Vorkammawert erweitern *)
    	Numerator_old := Numerator;							(* Zaehler der letzten Berechnung speichern *)
    	Numerator := temp;									(* Zaehler dieser Berechnung speichern *)

    	(* Nenner berechnen *)
    	temp := Denominator * X_gerundet + Denominator_old;	(* Nenner um Vorkammawert erweitern *)
    	Denominator_old := Denominator;						(* Nenner der letzten Berechnung speichern *)
    	Denominator := temp;								(* Nenner dieser Berechnung speichern *)

    	(* Restwert berechnen *)
    	X_ohne_Nachkomma := DINT_TO_REAL(X_gerundet);
    	IF X = X_ohne_Nachkomma THEN						(* Bruch geht ohne Rest auf *)
    		IF ABS(Denominator) <= N THEN						(* kein Rundungsfehler *)
    			Numerator_old := Numerator;					(* Numerator_old wird von Funktion zurückgegeben *)
    			Denominator_old := Denominator;			(* Denominator_old wird von Funktion zurückgegeben *)
    		END_IF
    		EXIT;											(* keine weitere Berechnung notwendig *)
    	ELSE
    		X := 1.0 / (X - X_ohne_Nachkomma);				(* Kehrwert vom Rest -> Neuer Bruch *)
    	END_IF

    UNTIL
    	ABS(Denominator) > N
    END_REPEAT

    (* correct sign if X was negative *)
    IF sign THEN
    	RETVAL.NUMERATOR := -1 * ABS(DINT_TO_INT(Numerator_old));
    ELSE
    	RETVAL.NUMERATOR :=  ABS(DINT_TO_INT(Numerator_old));
    END_IF
    RETVAL.DENOMINATOR := ABS(DINT_TO_INT(Denominator_old));
    REAL_TO_FRAC:=TRUE;

    (* revision history
    hm		19. jan. 2011	rev 1.0
    	original version

    ad		06. apr. 2011	rev 1.1
    	optimized code
    *)

END_FUNCTION
