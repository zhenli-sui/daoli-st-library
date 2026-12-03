(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BldDewTemp
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU DEW_TEMP ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：EXP10）、
 *                         全局常量（1 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscExp10 : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=49 *)
	VAR_INPUT
		X : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=49*)
    FC_DL_OscExp10 := EXP(X * 2.30258509299405);

    (* revision history
    hm	2. dec 2007		rev 1.0
    	original version

    *)
END_FUNCTION

FUNCTION FC_DL_BldDewTemp : REAL (* HLK *)(* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=436 *)
    VAR_INPUT 
        RH : REAL;
        T : REAL;
    END_VAR
    VAR CONSTANT
        a : REAL := 7.5;
        b : REAL := 237.3;
    END_VAR
    VAR 
        V : REAL;
    END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        cT0 : REAL := -273.15;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=436*)
    IF RH > 0.0 THEN
    (*	old FC_DL_OscCode was rewritten for better performance
    	FC_DL_BldSdd := 6.1078*EXPT(10,(a*T)/(b+T));
    	DD := RH/100 * FC_DL_BldSdd;
    	V := LOG(DD/6.1078);
    	FC_DL_BldDewTemp := b*V/(a-V);
    *)
    	V := LOG(RH * 0.01 * FC_DL_OscExp10((a*T) / (b+T)));
    	FC_DL_BldDewTemp := b*V / (a-V);
    ELSE
    	FC_DL_BldDewTemp:= cT0;
    END_IF

    (* revision history

    hm		2.10.2006	rev 1.0
    	original version created

    hm		29.4.2007	rev 1.1
    	checked for RH not to be 0 because log(0) is not defined

    hm		13.9.2007	rev 1.2
    	FC_DL_OscCode rewritten for better performance

    hm	2. dec 2007	rev 1.3
    	changed FC_DL_OscCode for better performance

    hm	8. jan 2008	rev 1.4
    	further improvement in performance

    hm	18. oct. 2008	rev 1.5
    	using phys constants	

    hm	13. mar. 2009	rev 1.6
    	real constants updated to new systax using dot
    	function will now return -273.15 °C for RH = 0
    *)

    (*
    Bezeichnungen:
    r = relative Luftfeuchte
    T = Temperatur in °C
    TK = Temperatur in Kelvin (TK = T + 273.15)
    TD = Taupunkttemperatur in °C
    DD = Dampfdruck in hPa
    FC_DL_BldSdd = Sättigungsdampfdruck in hPa

    Parameter:
    a = 7.5, b = 237.3 für T >= 0
    a = 7.6, b = 240.7 für T < 0 über Wasser (Taupunkt)
    a = 9.5, b = 265.5 für T < 0 über Eis (Frostpunkt)

    R* = 8314.3 J/(kmol*K) (universelle Gaskonstante)
    mw = 18.016 kg (Molekulargewicht des Wasserdampfes)
    AF = absolute Feuchte in g Wasserdampf pro m3 Luft

    Formeln:

       1. FC_DL_BldSdd(T) = 6.1078 * 10((a*T)/(b+T))
       2. DD(r,T) = r/100 * FC_DL_BldSdd(T)
       3. r(T,TD) = 100 * FC_DL_BldSdd(TD) / FC_DL_BldSdd(T)
       4. TD(r,T) = b*V/(a-V) mit V(r,T) = log10(DD(r,T)/6.1078)
       5. AF(r,TK) = 105 * mw/R* * DD(r,T)/TK; AF(TD,TK) = 105 * mw/R* * FC_DL_BldSdd(TD)/TK 

    *)
END_FUNCTION
