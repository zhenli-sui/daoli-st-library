(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BldDewRh
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU DEW_RH ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（2 个：DEW_CON, SDD）、
 *                         全局常量（1 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_BldDewCon : REAL (* HLK *)(* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=434 *)
    VAR_INPUT 
        RH : REAL;
        T : REAL;
    END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        cT0 : REAL := -273.15;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=434*)
    (*	this FC_DL_OscCode is good to read but need to be improoved
    	FC_DL_BldSdd := 6.1078*EXPT(10,(a*T)/(b+T));
    	DD := RH/100 * FC_DL_BldSdd;
    	V := LOG(DD/6.1078);
    	TD := b*V/(a-v);
    	FC_DL_BldDewCon := 0.1 * mw / RU * DD / (T - TK);
    *)
    IF RH > 0.0 AND T > -50.0 THEN
    	FC_DL_BldDewCon := 2.166824303E-2 * RH * FC_DL_BldSdd(T,FALSE)  / (T - cT0);
    ELSE
    	FC_DL_BldDewCon := 0.0;
    END_IF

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
       4. TD(r,T) = b*v/(a-v) mit v(r,T) = log10(DD(r,T)/6.1078)
       5. AF(r,TK) = 105 * mw/R* * DD(r,T)/TK; AF(TD,TK) = 105 * mw/R* * FC_DL_BldSdd(TD)/TK 

    *)

    (* revision history

    hm 29 apr 2007	rev 1.0
    	original version

    hm	13.sep 2007	rev 1.1
    	improoved coding for FB_DL_OscSpeed
    	deleted unused variabled FC_DL_BldSdd,DD,V, TD

    hm	2. dec 2007	rev 1.2
    	changed FC_DL_OscCode for better performance
    	output is now in Gramms / Qubic FB_DL_OscMeter

    hm	14. oct. 2008	rev 1.3
    	performance improvement

    hm	18. oct. 2008	rev 1.4
    	using phys constants

    hm	13. mar. 2009	rev 1.5
    	improved FC_DL_OscCode

    hm	19. jan. 2011	rev 1.6
    	return value 0.0 if RH <= 0.0

    *)
END_FUNCTION

FUNCTION FC_DL_BldSdd : REAL (* HLK *)(* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=445 *)
    VAR_INPUT 
        T : REAL;
        ICE : BOOL;
    END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=445*)
    IF ICE THEN
    	FC_DL_BldSdd := 611.153 * EXP(22.4433 * T / (272.186 + T));
    ELSE
    	FC_DL_BldSdd := 611.213 * EXP(17.5043 * T / (241.2 + T));
    END_IF



    (* revision history

    hm 29 oct 2007		rev 1.0
    	original version

    hm	2. dec 2007		rev 1.1
    	changed FC_DL_OscCode for better performance
    *)
END_FUNCTION

FUNCTION FC_DL_BldDewRh : REAL (* HLK *)(* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=435 *)
    VAR_INPUT 
        VC : REAL;
        T : REAL;
    END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=435*)
    FC_DL_BldDewRh := LIMIT(0.0, VC / FC_DL_BldDewCon(1.0, T), 100.0);

    (* FC_DL_OscCode before rev 1.1
    FC_DL_BldDewRh := VC / FC_DL_BldDewCon(100,T) * 100;
    IF FC_DL_BldDewRh > 100 THEN FC_DL_BldDewRh := 100; END_IF
    *)

    (* revision history
    hm	29. apr 2007	rev 1.0
    	original version

    hm	2. 12. 2007	rev 1.1
    	new FC_DL_OscCode for better performance

    hm	13. mar. 2009	rev 1.2
    	real constants updated to new systax using dot

    *)
END_FUNCTION
