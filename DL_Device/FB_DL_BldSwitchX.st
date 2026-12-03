(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BldSwitchX
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBuild.SWITCH_X ｜ 原 POU SWITCH_X ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_BldSwitchX (* Electrical *)(* http://www.oscat.de/images/OSCATBuilding/oscat_building100_en.pdf#page=59 *)
    VAR_INPUT 
        IN1 : BOOL;
        IN2 : BOOL;
        IN3 : BOOL;
        IN4 : BOOL;
        IN5 : BOOL;
        IN6 : BOOL;
    END_VAR
    VAR_OUTPUT 
        Q1 : BOOL;
        Q2 : BOOL;
        Q3 : BOOL;
        Q4 : BOOL;
        Q5 : BOOL;
        Q6 : BOOL;
        Q31 : BOOL;
        Q41 : BOOL;
        Q51 : BOOL;
        Q61 : BOOL;
        Q32 : BOOL;
        Q42 : BOOL;
        Q52 : BOOL;
        Q62 : BOOL;
    END_VAR
    VAR_INPUT 
        T_DEBOUNCE : TIME := TIME#50ms;
    END_VAR
    VAR 
        init : BOOL;
        T1 : TOF;
        T2 : TOF;
        T3 : TOF;
        T4 : TOF;
        T5 : TOF;
        T6 : TOF;
        tx : TIME;
        x1 : BOOL;
        x2 : BOOL;
        E1 : BOOL;
        E2 : BOOL;
    END_VAR
    (*http://www.oscat.de/images/OSCATBuilding/oscat_building100_en.pdf#page=59*)
    (* initialize on startup *)
    IF NOT init THEN
    	init := TRUE;
    	IF T_DEBOUNCE < t#50ms THEN tx := t#50ms; ELSE tx := T_DEBOUNCE; END_IF
    	T1(PT := tx);
    	T2(PT := tx);
    	T3(PT := tx);
    	T4(PT := tx);
    	T5(PT := tx);
    	T6(PT := tx);
    ELSE
    	Q1 := FALSE;
    	Q2 := FALSE;
    	Q3 := FALSE;
    	Q4 := FALSE;
    	Q5 := FALSE;
    	Q6 := FALSE;
    	Q31 := FALSE;
    	Q41 := FALSE;
    	Q51 := FALSE;
    	Q61 := FALSE;
    	Q32 := FALSE;
    	Q42 := FALSE;
    	Q52 := FALSE;
    	Q62 := FALSE;
    END_IF

    (* read inputs and FB_DL_BldDebounce *)
    	T1(IN := IN1);
    	T2(IN := IN2);
    	T3(IN := IN3);
    	T4(IN := IN4);
    	T5(IN := IN5);
    	T6(IN := IN6);

    (* detect edge of IN1 and IN2 *)
    IF T1.Q AND NOT E1 THEN x1 := TRUE; END_IF
    IF T2.Q AND NOT E2 THEN x2 := TRUE; END_IF

    IF T1.Q THEN
    	IF T3.q THEN
    		Q31 := TRUE;
    		x1 := FALSE;
    	ELSIF T4.q THEN
    		Q41 := TRUE;
    		x1 := FALSE;
    	ELSIF T5.q THEN
    		Q51 := TRUE;
    		x1 := FALSE;
    	ELSIF T6.q THEN
    		Q61 := TRUE;
    		x1 := FALSE;
    	END_IF
    ELSIF T2.Q THEN
    	IF T3.q THEN
    		Q32 := TRUE;
    		x2 := FALSE;
    	ELSIF T4.q THEN
    		Q42 := TRUE;
    		x2 := FALSE;
    	ELSIF T5.q THEN
    		Q52 := TRUE;
    		x2 := FALSE;
    	ELSIF T6.q THEN
    		Q62 := TRUE;
    		x2 := FALSE;
    	END_IF
    (* IN1 was active alone *)
    ELSIF NOT T1.Q AND E1 AND x1 THEN
    	Q1 := TRUE;
    	x1 := FALSE;
    ELSIF NOT T2.Q AND E2 AND x2 THEN
    	Q2 := TRUE;
    	x2 := FALSE;
    ELSIF T3.Q THEN
    	Q3 := TRUE;
    ELSIF T4.Q THEN
    	Q4 := TRUE;
    ELSIF T5.Q THEN
    	Q5 := TRUE;
    ELSIF T6.Q THEN
    	Q6 := TRUE;
    END_IF

    (* save state of IN1 and IN2 *)
    E1 := T1.Q;
    E2 := T2.Q;

END_FUNCTION_BLOCK
