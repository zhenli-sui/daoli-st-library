(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BldBoiler
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBuild.BOILER ｜ 原 POU BOILER ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_BldBoiler (* HLK *)(* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=428 *)
    VAR_INPUT 
        T_UPPER : REAL;
        T_LOWER : REAL;
        PRESSURE : BOOL := TRUE;
        ENABLE : BOOL := TRUE;
        REQ_1 : BOOL;
        REQ_2 : BOOL;
        BOOST : BOOL;
        T_UPPER_MIN : REAL := 50;
        T_UPPER_MAX : REAL := 60;
        T_LOWER_ENABLE : BOOL;
        T_LOWER_MAX : REAL := 60;
        T_REQUEST_1 : REAL := 70;
        T_REQUEST_2 : REAL := 50;
        T_REQUEST_HYS : REAL := 5;
        T_PROTECT_HIGH : REAL := 80;
        T_PROTECT_LOW : REAL := 10;
    END_VAR
    VAR_OUTPUT 
        HEAT : BOOL;
        ERROR : BOOL;
        STATUS : BYTE;
    END_VAR
    VAR 
        edge_ : BOOL;
        boost_mode : BOOL;
        flag_0 : BOOL;
        flag_1 : BOOL;
        flag_2 : BOOL;
    END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=428*)
    (* read sensors and check for valid data *)
    IF T_UPPER > T_PROTECT_HIGH THEN
    	STATUS := 1;
    	HEAT := FALSE;
    	ERROR := TRUE;
    ELSIF T_UPPER < T_PROTECT_LOW THEN
    	STATUS := 2;
    	HEAT :=	TRUE;
    	ERROR := TRUE;
    ELSIF T_LOWER > T_PROTECT_HIGH AND T_LOWER_ENABLE THEN
    	STATUS := 3;
    	HEAT := FALSE;
    	ERROR := TRUE;
    ELSIF T_LOWER < T_PROTECT_LOW AND T_LOWER_ENABLE THEN
    	STATUS := 4;
    	HEAT := TRUE;
    	ERROR := TRUE;
    ELSIF NOT PRESSURE THEN
    	STATUS := 5;
    	HEAT := FALSE;
    	ERROR := TRUE;
    ELSIF REQ_1 OR REQ_2 OR ENABLE OR BOOST THEN
    	ERROR := FALSE;

    	(* determine if HEAT needs to be turned on *)
    	IF BOOST AND NOT edge_ AND T_UPPER < T_UPPER_MAX THEN
    		STATUS := 101;
    		HEAT := TRUE;
    		boost_mode := TRUE;
    	ELSIF ENABLE AND T_UPPER < T_UPPER_MIN THEN
    		STATUS := 102;
    		HEAT := TRUE;
    	ELSIF REQ_1 AND T_UPPER < T_REQUEST_1 THEN
    		STATUS := 103;
    		HEAT := TRUE;
    	ELSIF REQ_2 AND T_UPPER < T_REQUEST_2 THEN
    		STATUS := 104;
    		HEAT := TRUE;
    	END_IF

    	(* determine the shut off temperature *)
    	IF HEAT THEN
    		IF (ENABLE OR boost_mode) THEN
    			flag_0 := TRUE;
    			IF T_LOWER_ENABLE AND T_LOWER > T_LOWER_MAX THEN
    				flag_0 := boost_mode := FALSE;
    			ELSIF NOT T_LOWER_ENABLE AND T_UPPER > T_UPPER_MAX THEN
    				flag_0 := boost_mode := FALSE;
    			END_IF
    		ELSE
    			flag_0 := FALSE;
    		END_IF
    		flag_1 := (REQ_1 AND T_UPPER > T_REQUEST_1 + T_REQUEST_HYS) AND REQ_1;
    		flag_2 := (REQ_2 AND T_UPPER > T_REQUEST_2 + T_REQUEST_HYS) AND REQ_2;

    		(* shut off HEAT if no longer needed *)
    		HEAT := flag_0 OR flag_1 OR flag_2;
    		IF HEAT = FALSE THEN STATUS := 100; END_IF
    	END_IF
    ELSE
    	STATUS := 100;
    	HEAT := FALSE;
    	ERROR := FALSE;
    END_IF
    edge_ := BOOST;


    (* revision history
    hm	27. feb. 2007	rev 1.0
    	original version

    hm	16. oct. 2008	rev 1.1
    	improved performance

    hm	13. mar. 2009	rev 1.2
    	real constants updated to new systax using dot
    	replaced double assignments
    *)
END_FUNCTION_BLOCK
