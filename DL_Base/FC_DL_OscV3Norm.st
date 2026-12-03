(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscV3Norm
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU V3_NORM ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（2 个：V3_ABS, V3_SMUL）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
TYPE VECTOR_3 :
STRUCT
        X : REAL;
        Y : REAL;
        Z : REAL;
    END_STRUCT;
END_TYPE

FUNCTION FC_DL_OscV3Abs : REAL (* Vector math *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=108 *)
	VAR_INPUT
		A : VECTOR_3;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=108*)
    FC_DL_OscV3Abs := SQRT(A.X * A.X + A.Y * A.Y + A.Z * A.Z);


    (* revision history
    hm		11 dec 2007	rev 1.0
    	original version

    *)
END_FUNCTION

FUNCTION FC_DL_OscV3Smul : BOOL (* Vector math *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=111 *)
	VAR_INPUT
		A : VECTOR_3;
		M : REAL;
	END_VAR
	VAR_IN_OUT
		RETVAL : VECTOR_3; (*Return value of the function*)
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=111*)
    RETVAL.X := A.X * M;
    RETVAL.Y := A.Y * M;
    RETVAL.Z := A.Z * M;
    FC_DL_OscV3Smul:=TRUE;


    (* revision history
    hm		11 dec 2007	rev 1.0
    	original version

    *)
END_FUNCTION

FUNCTION FC_DL_OscV3Norm : BOOL (* Vector math *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=110 *)
	VAR_INPUT
		A : VECTOR_3;
	END_VAR
	VAR_IN_OUT
		RETVAL : VECTOR_3; (*Return value of the function*)
	END_VAR
	VAR
		la : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=110*)
    la := FC_DL_OscV3Abs(A);
    IF la > 0.0 THEN
    	FC_DL_OscV3Smul(A, 1.0 / la, RETVAL);
        FC_DL_OscV3Norm := TRUE;
    ELSE
        FC_DL_OscV3Norm := FALSE;
    END_IF
    
    
    (* revision history
    hm	11 dec 2007	rev 1.0
    	original version

    hm	10. mar. 2009	rev 1.1
    	changed syntax of real constants to 0.0

    *)
END_FUNCTION
