(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscCtrlIn
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU CTRL_IN ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：DEAD_ZONE）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscDeadZone : REAL (* Control *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=394 *)
	VAR_INPUT
		X : REAL;
		L : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=394*)
    IF ABS(X) > L THEN
    	FC_DL_OscDeadZone := X;
    ELSE
    	FC_DL_OscDeadZone := 0.0;
    END_IF

    (* revision history
    hm	12. feb. 2007	rev 1.0
    	original version

    hm	14. jun. 2008	rev 1.1
    	improved performance

    hm	11. mar. 2009	rev 1.2
    	real constants updated to new systax using dot

    *)
END_FUNCTION

FUNCTION FC_DL_OscCtrlIn : REAL (* Control *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=380 *)
	VAR_INPUT
		SET_POINT : REAL;
		ACTUAL : REAL;
		NOISE : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=380*)
    (* calculate the process error DIFF *)
    FC_DL_OscCtrlIn := FC_DL_OscDeadZone(SET_POINT - ACTUAL, NOISE);


    (* revision history
    hm 	2. jun. 2008 	rev 1.0
    	original version

    *)
END_FUNCTION
