(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BldTankVol1
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU TANK_VOL1 ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：CIRCLE_SEG）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscCircleSeg : REAL (* Geometry *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=105 *)
	VAR_INPUT
		RX : REAL;
		HX : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=105*)
    IF RX > 0.0 THEN
    	FC_DL_OscCircleSeg := 2.0 * ACOS(1.0 - LIMIT(0.0, HX / RX, 2.0));
    	FC_DL_OscCircleSeg := (FC_DL_OscCircleSeg - SIN(FC_DL_OscCircleSeg)) *RX * RX / 2.0;
    END_IF


    (* revision histroy
    hm	10. mar 2010	rev 1.0
    	original version

    *)
END_FUNCTION

FUNCTION FC_DL_BldTankVol1 : REAL (* HLK *)(* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=448 *)
    VAR_INPUT 
        TR : REAL;
        TL : REAL;
        H : REAL;
    END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=448*)
    FC_DL_BldTankVol1 := FC_DL_OscCircleSeg(TR, H) * TL;


    (* revision histroy
    hm	10. mar 2010	rev 1.0
    	original version

    *)
END_FUNCTION
