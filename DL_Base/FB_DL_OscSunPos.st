(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscSunPos
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU SUN_POS ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（5 个：DEG, FLOOR2, MODR, RAD, REFRACTION）、
 *                         全局常量（3 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscDeg : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=46 *)
	VAR_INPUT
		FC_DL_OscRad : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=46*)
    FC_DL_OscDeg := FC_DL_OscModr(57.29577951308232 * FC_DL_OscRad, 360.0);

    (* revision history
    hm	4. aug 2006	rev 1.0
    	original version

    hm 16. oct 2007	rev 1.1
    	added FC_DL_OscModr statement which prohibits FC_DL_OscDeg to become bigger than 360

    hm	10. mar. 2009	rev 1.2
    	real constants updated to new systax using dot
    *)
END_FUNCTION

FUNCTION FC_DL_OscFloor2 : DINT (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=51 *)
	VAR_INPUT
		X : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=51*)
    FC_DL_OscFloor2 := REAL_TO_DINT(X);
    IF DINT_TO_REAL(FC_DL_OscFloor2) > X THEN
    	FC_DL_OscFloor2 := FC_DL_OscFloor2 - 1;
    END_IF

    (* revision history
    hm	21. mar. 2008	rev 1.0
    	originlal version

    hm	4. apr. 2008	rev 1.1
    	added type conversion to avoid warnings under codesys 3.0
    *)
END_FUNCTION

FUNCTION FC_DL_OscModr : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=60 *)
	VAR_INPUT
		IN : REAL;
		DIVI : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=60*)
    IF DIVI = 0.0 THEN
    	FC_DL_OscModr := 0.0;
    ELSE
    	FC_DL_OscModr := IN - DINT_TO_REAL(FC_DL_OscFloor2(IN / DIVI)) * DIVI;
    END_IF

    (* revision history

    hm	4. aug.2006		rev 1.0

    hm	28. jan.2007	rev 1.1
    	FC_DL_OscModr(x,0) will deliver the result 0

    hm	21. mar 2008	rev 1.2
    	use FC_DL_OscDTrunc for compatibility reasons

    hm	4. apr. 2008	rev 1.3
    	added type conversion to avoid warnings under codesys 3.0

    hm	31. oct. 2008	rev 1.4
    	changed algorithm to the more common version using FC_DL_OscFloor instead of TRUNC

    hm	10. mar. 2009	rev 1.5
    	real constants updated to new systax using dot

    *)
END_FUNCTION

FUNCTION FC_DL_OscRad : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=61 *)
	VAR_INPUT
		FC_DL_OscDeg : REAL;
	END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        cPI2 : REAL := 6.2831853071795862;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=61*)
    FC_DL_OscRad := FC_DL_OscModr(0.0174532925199433 * FC_DL_OscDeg, cPI2);

    (* revision history
    hm	4. aug 2006		rev 1.0
    	original version

    hm 	16. oct 2007	rev 1.1
    	added FC_DL_OscModr statement which prohibits FC_DL_OscRad to become bigger than 2PI

    hm	18. oct 2008	rev 1.2
    	using math constants

    *)
END_FUNCTION

FUNCTION FC_DL_OscRefraction : REAL (* Time and date *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=132 *)
	VAR_INPUT
		ELEV : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=132*)
    ELEV := LIMIT(-1.9, ELEV, 80.0);
    FC_DL_OscRefraction := 0.0174532925199433 / TAN(0.0174532925199433 * (ELEV + 10.3 / (ELEV + 5.11)));


    (* revision histroy
    hm	14. jul. 2008	rev 1.0
    	original release

    hm	7. mar. 2009	rev 1.1
    	using new formula

    *)	

END_FUNCTION

FUNCTION_BLOCK FB_DL_OscSunPos (* Time and date *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=138 *)
	VAR_INPUT
		LATITUDE : REAL; (* latitude of geographical position  *)
		LONGITUDE : REAL; (* longitude of geographical position  *)
		UTC : DATE_AND_TIME; (*	world time				*)
	END_VAR
	VAR_OUTPUT
		B : REAL;
		H : REAL;
		HR : REAL;
	END_VAR
	VAR
		g : REAL;
		a : REAL;
		d : REAL;
		t1 : REAL;
		n : REAL;
		e : REAL;
		c : REAL;
		tau : REAL;
		sin_d : REAL;
		rlat : REAL;
		sin_lat : REAL;
		cos_lat : REAL;
		cos_tau : REAL;
		cos_d : REAL;
	END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        cPI : REAL := 3.1415926535897931;
        cPI2 : REAL := 6.2831853071795862;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=138*)
    
    (* n is the julian date and the number of days since 1.1.2000-12:00 midday *)
    (* be careful for step7 date startes 1.1.1990 instead of 1.1.1970 *)
    (* for step7 this line must change *)
    n := UDINT_TO_REAL(DT_TO_UDINT(UTC) - 946728000) * 0.000011574074074074;
    g :=FC_DL_OscModr(6.240040768 + 0.01720197 * n, cPI2);
    d := FC_DL_OscModr(4.89495042 + 0.017202792 * n, cPI2) + 0.033423055 * SIN(g) + 0.000349066 * SIN(2.0*g);
    e := 0.409087723 - 0.000000006981317008 * n;
    cos_d := COS(d);
    sin_d := SIN(d);
    a := ATAN(COS(e) * sin_d / cos_d);
    IF cos_d < 0.0 THEN a := a + cPI; END_IF
    c := ASIN(SIN(e) * sin_d);

    (* also here we must be very careful UTC is from 1.1.1970 for step7 the formula must change *)
    tau := FC_DL_OscRad(FC_DL_OscModr(6.697376 + (n - 0.25) * 0.0657098245037645 + UDINT_TO_REAL(TOD_TO_UDINT(DT_TO_TOD(UTC))) * 0.0000002785383333, 24.0) * 15.0 + LONGITUDE) - a;
    rlat := FC_DL_OscRad(LATITUDE);
    sin_lat := SIN(rlat);
    cos_lat := COS(rlat);
    cos_tau := COS(tau);
    t1 := cos_tau * sin_lat - TAN(c) * cos_lat;
    B := ATAN(SIN(tau) / t1);
    IF t1< 0.0 THEN B := B + cPI2; ELSE B := B + cPI; END_IF
    B := FC_DL_OscDeg(FC_DL_OscModr(B, cPI2));
    H := FC_DL_OscDeg(ASIN(COS(c) * cos_tau * cos_lat +SIN(c) * sin_lat));
    IF H > 180.0 THEN H := H - 360.0; END_IF
    (* consider FC_DL_OscRefraction *)
    HR := H + FC_DL_OscRefraction(H);


    (* revision history
    hm	1. feb 2007	rev 1.0
    	original version

    hm	6. jan 2008	rev 1.1
    	performance improvements

    hm	18. jan 2008	rev 1.2
    	further performance improvements
    	only calculate once every 10 seconds

    hm	16. mar. 2008	rev 1.3
    	added type conversion to avoid warnings under codesys 3.0

    hm	30. jun. 2008	rev 1.4
    	added type conversions to avoid warnings under codesys 3.0

    hm	18. oct. 2008	rev 1.5
    	using math constants

    hm	17. dec. 2008	rev 1.6
    	angles below horizon are displayed in negative degrees

    hm	27. feb. 2009	rev 2.0
    	new FC_DL_OscCode with better accuracy

    hm	7. mar. 2009	rev 2.1
    	FC_DL_OscRefraction is added after angle normalization
    	deleted 10 FC_DL_OscSecond lockout
    	added output for astronomical heigth H
    *)
END_FUNCTION_BLOCK
