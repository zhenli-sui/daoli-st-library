(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BldAirDensity
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU AIR_DENSITY ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：SDD）、
 *                         全局常量（2 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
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

FUNCTION FC_DL_BldAirDensity : REAL (* HLK *)(* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=426 *)
    VAR_INPUT 
        T : REAL;
        P : REAL;
        RH : REAL;
    END_VAR
    VAR CONSTANT
        RL : REAL := 287.05;
        RX : REAL := 0.003773319;
    END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        cPN : REAL := 8.314472;
        cT0 : REAL := -273.15;
    END_VAR

    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=426*)
    FC_DL_BldAirDensity := cPN * (1.0 - RH * FC_DL_BldSdd(T, TRUE) * RX / P) / (RL * ( T - cT0));

    (* original FC_DL_OscCode used for rev 1.0

    FC_DL_BldSdd := FC_DL_BldSdd(T,FALSE);
    RF := RL / (1- RH*FC_DL_BldSdd/P*RX);
    FC_DL_BldAirDensity := P / (RF * (T-TK));

    *)

    (* revision history

    hm	29.10.2007	rev 1.0
    	original version

    hm	4.12.2007		rev 1.1
    	changed FC_DL_OscCode for better performance

    hm	18. oct. 2008	rev 1.2
    	using phys constants

    hm	13. mar. 2009	rev 1.3
    	real constants updated to new systax using dot

    *)


END_FUNCTION
