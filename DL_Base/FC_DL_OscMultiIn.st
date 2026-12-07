(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscMultiIn
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU MULTI_IN ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：MID3）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscMid3 : REAL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=59 *)
	VAR_INPUT
		IN1 : REAL;
		IN2 : REAL;
		IN3 : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=59*)
    IF IN1 > IN2 THEN FC_DL_OscMid3 := IN1; IN1 := IN2; IN2 := FC_DL_OscMid3; END_IF
    IF IN2 > IN3 THEN IN2 := IN3; END_IF
    FC_DL_OscMid3 := SEL(IN1 > IN2, IN2, IN1);


    (*
    hm	1.1.2007	rev 1.1
    	rewrote the function for better performance

    hm	18. mar. 2011	rev 1.2
    	improve performance
    *)
END_FUNCTION

FUNCTION FC_DL_OscMultiIn : REAL (* Sensor *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=317 *)
	VAR_INPUT
		IN_1 : REAL;
		IN_2 : REAL;
		IN_3 : REAL;
		DEFAULT : REAL;
		IN_MIN : REAL;
		IN_MAX : REAL;
		MODE : USINT;
	END_VAR
	VAR
		count : INT;
		F1 : BOOL;
		F2 : BOOL;
		F3 : BOOL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=317*)
    F1 :=  IN_1 > IN_MIN AND IN_1 < IN_MAX;
    F2 :=  IN_2 > IN_MIN AND IN_2 < IN_MAX;
    F3 :=  IN_3 > IN_MIN AND IN_3 < IN_MAX;

    CASE MODE OF
    0:	count := 0;
    	IF F1 THEN
    		count := count + 1;
    		FC_DL_OscMultiIn := IN_1;
    	ELSE
    		FC_DL_OscMultiIn := 0.0;
    	END_IF
    	IF F2 THEN
    		count := count + 1;
    		FC_DL_OscMultiIn := FC_DL_OscMultiIn + IN_2;
    	END_IF
    	IF F3 THEN
    		count := count + 1;
    		FC_DL_OscMultiIn := FC_DL_OscMultiIn + IN_3;
    	END_IF
    	FC_DL_OscMultiIn := SEL(count = 0, FC_DL_OscMultiIn / INT_TO_REAL(count), DEFAULT);

    1:	FC_DL_OscMultiIn := SEL(F1, DEFAULT, IN_1);

    2:	FC_DL_OscMultiIn := SEL(F2, DEFAULT, IN_2);

    3:	FC_DL_OscMultiIn := SEL(F3, DEFAULT, IN_3);

    4:	FC_DL_OscMultiIn := DEFAULT;

    5:	FC_DL_OscMultiIn := SEL(F1, IN_MAX, IN_1);
    	IF F2 AND IN_2 < FC_DL_OscMultiIn THEN FC_DL_OscMultiIn := IN_2; END_IF
    	IF F3 AND IN_3 < FC_DL_OscMultiIn THEN FC_DL_OscMultiIn := IN_3; END_IF
    	IF FC_DL_OscMultiIn = IN_MAX THEN FC_DL_OscMultiIn := DEFAULT; END_IF

    6:	FC_DL_OscMultiIn := SEL(F1, IN_MIN, IN_1);
    	IF F2 AND IN_2 > FC_DL_OscMultiIn THEN FC_DL_OscMultiIn := IN_2; END_IF
    	IF F3 AND IN_3 > FC_DL_OscMultiIn THEN FC_DL_OscMultiIn := IN_3; END_IF
    	IF FC_DL_OscMultiIn = IN_MIN THEN FC_DL_OscMultiIn := DEFAULT; END_IF

    7:	IF F1 AND F2 AND F3 THEN FC_DL_OscMultiIn := FC_DL_OscMid3(IN_1, IN_2, IN_3);
    	ELSIF F1 AND F2 THEN FC_DL_OscMultiIn := MIN(IN_1, IN_2);
    	ELSIF F1 AND F3 THEN FC_DL_OscMultiIn := MIN(IN_1, IN_3);
    	ELSIF F2 AND F3 THEN FC_DL_OscMultiIn := MIN(IN_2, IN_3);
    	ELSIF F1 THEN FC_DL_OscMultiIn := IN_1;
    	ELSIF F2 THEN FC_DL_OscMultiIn := IN_2;
    	ELSIF F3 THEN FC_DL_OscMultiIn := IN_3;
    	ELSE FC_DL_OscMultiIn := DEFAULT;
    	END_IF

    END_CASE

    (*
    hm 1.1.2007		rev 1.1
    	changed midr to FC_DL_OscMid3 function

    hm	14. 10. 2008	rev 1.2
    	corrected an error for IN_3 overrange detection
    	improved performance

    hm	11. mar. 2009	rev 1.3
    	changed real constants to use dot syntax

    hm	18. jul. 2009	rev 1.4
    	improved performance
    *)
END_FUNCTION
