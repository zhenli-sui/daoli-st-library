(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscV3Ang
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU V3_ANG ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（2 个：V3_ABS, V3_DPRO）、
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

FUNCTION FC_DL_OscV3Dpro : REAL (* Vector math *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=109 *)
	VAR_INPUT
		A : VECTOR_3;
		B : VECTOR_3;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=109*)
    FC_DL_OscV3Dpro := A.X * B.X + A.Y * B.Y + A.Z * B.Z;


    (* revision history
    hm		11 dec 2007	rev 1.0
    	original version

    *)
END_FUNCTION

FUNCTION FC_DL_OscV3Ang : REAL (* Vector math *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=109 *)
	VAR_INPUT
		A : VECTOR_3;
		B : VECTOR_3;
	END_VAR
	VAR
		d : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=109*)
    d := FC_DL_OscV3Abs(A) * FC_DL_OscV3Abs(B);
    IF d > 0 THEN
    	FC_DL_OscV3Ang := ACOS(LIMIT(-1.0, FC_DL_OscV3Dpro(A, B) / d,1.0));
    END_IF

    (* revision history
    hm	11. dec. 2007	rev 1.0
    	original version

    hm	10. mar. 2009	rev 1.1
    	changed syntax of real constants to 0.0

    *)
END_FUNCTION
