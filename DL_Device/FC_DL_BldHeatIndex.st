(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BldHeatIndex
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU HEAT_INDEX ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（2 个：C_TO_F, F_TO_C）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscCToF : REAL (* Conversion *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=356 *)
	VAR_INPUT
		CELSIUS : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=356*)
    FC_DL_OscCToF := CELSIUS * 1.8 + 32.0;


    (* revision history

    hm	4. aug. 2006	rev 1.0
    	original version

    hm	11. mar. 2009	rev 1.1
    	real constants updated to new systax using dot

    *)
END_FUNCTION

FUNCTION FC_DL_OscFToC : REAL (* Conversion *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=361 *)
	VAR_INPUT
		FAHRENHEIT : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=361*)
    FC_DL_OscFToC := (FAHRENHEIT - 32.0) * 0.5555555555555;

    (* revision history
    hm	4. aug 2006	rev 1.0
    	original version

    hm	11. mar. 2009	rev 1.1
    	real constants updated to new systax using dot

    *)
END_FUNCTION

FUNCTION FC_DL_BldHeatIndex : REAL (* HLK *)(* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=436 *)
    VAR_INPUT 
        T : REAL;
        RH : REAL;
    END_VAR
    VAR 
        RH2 : REAL;
        T2 : REAL;
    END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=436*)
    IF RH < 20.0 OR T < 20.0 THEN
    	FC_DL_BldHeatIndex := T;
    ELSE
    	RH2 := RH * RH;
    	T := FC_DL_OscCToF(T);
    	T2 := T * T;
    	FC_DL_BldHeatIndex := -42.379 + 2.04901523 * T - 6.83783E-3 * T2
    			+ RH * (10.1433127 - 0.22475541 * T + 1.22874E-3 * T2)
    			+ RH2 * (8.5282E-4 * T - 5.481717E-2 - 1.99E-6 * T2);
    	FC_DL_BldHeatIndex := FC_DL_OscFToC(FC_DL_BldHeatIndex);
    END_IF

    (* revision history

    hm 27.2.2007		rev 1.1
    	deleted unused variables rh3 and T3

    hm	2.12.2007		rev 1.2
    	changed FC_DL_OscCode for better performance

    hm	13. mar. 2009	rev 1.3
    	real constants updated to new systax using dot

    *)
END_FUNCTION
