(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscArraySort
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU _ARRAY_SORT ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（0 个：无）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscArraySort : BOOL (* Array *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=75 *)
	VAR_INPUT
		PT : REFERENCE TO ARRAY[1..32000] OF REAL;
		SIZE : UINT;
	END_VAR
	VAR
		stack_count : UINT; (* Laufvariable Stack*)
		stack : ARRAY[1..32] OF UINT; (* Stackgröße~ 1,6*Log(n)/log(2) *)
		links : UINT; (* Anfangselement des Arrays *)
		rechts : UINT; (* Endelement des Arrays *)
		pivot : REAL; (* temporärer Schwellwert für Tauschbedingung *)
		i : UINT; (* Laufvariable1 *)
		j : UINT; (* Laufvariable2 *)
		ende_innen : BOOL; (* Ende innere Schleife *)
		ende_aussen : BOOL; (* Ende äußere Schleife *)
		tmp : REAL; (* Hilfsvariable zum Tauschen von Werten *)
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=75*)
    (* Startwerte zur Arraygröße *)
    links := 1;					(* Anfangselement des Arrays *)
    rechts := (SIZE / 4);		(* Endelement des Arrays *)
    stack_count := 1;			(* Laufvariable stack *)

    WHILE NOT ende_aussen DO						(* äußere Schleife *)
    	IF links < rechts THEN
    		pivot := PT[(rechts+links / 2)];			(* Wert des mittleren Elements als pivot-Wert *)
    		i := links -1;
    		j := rechts +1;

    		(* innere Schleife, teile Feld *)
    		ende_innen := FALSE;
    		REPEAT

    			(* steigende Reihenfolge *)
    			REPEAT	i := i+1;	UNTIL (PT[i] >= pivot) OR NOT (i < rechts)	END_REPEAT
    			REPEAT	j := j-1;	UNTIL (PT[j] <= pivot) OR NOT (j > links)	END_REPEAT


    			(*sinkende Reihenfolge *)
    (*			REPEAT	i := i+1;	UNTIL (PT[i] <= pivot) OR NOT (i < rechts)	END_REPEAT	*)
    (*			REPEAT	j := j-1;	UNTIL (PT[j] >= pivot) OR NOT (j > links)	END_REPEAT	*)

    			IF i >= j THEN
    				ende_innen := TRUE;
    			ELSE
    				   tmp := PT[j];
    				PT[j] := PT[i];
    				PT[i] := tmp;
    			END_IF

    		UNTIL ende_innen END_REPEAT

    		(* Push stack *)
    		stack[stack_count] := rechts;		(* rechten Teil später sortieren *)
    		IF stack_count < 32 THEN
    			stack_count := stack_count +1;
    		ELSE
    			ende_aussen := TRUE;
    			FC_DL_OscArraySort := FALSE;					(* Fehler: stack zu klein *)
    		END_IF

    		(* linken Teil sortiern *)
    		rechts := MAX(links, i-1);

    	ELSE

    		IF stack_count = 1 THEN
    			ende_aussen := TRUE;
    		ELSE

    			links := rechts+1;

    			(* pop stack *)
    			stack_count := stack_count -1;		(* jetzt rechten Teil sortierne *)
    			rechts:= stack[stack_count];
    		END_IF

    	END_IF

    END_WHILE

    FC_DL_OscArraySort := TRUE;				(* Sortierung beendet *)


    (* algorithm used before rev 2.0

    SIZE := (SIZE / 4);
    size2 := UINT_TO_INT((SIZE / 2));
    FOR i := SIZE2  TO 1 BY -1 DO
    	j:=i;
        WHILE j <= SIZE2 DO
         	stop := j * 2 + 1;
            IF stop > UINT_TO_INT(SIZE) THEN stop := stop - 1;
            ELSIF PT[stop-1] > PT[stop] THEN stop := stop - 1;
    		END_IF
            IF PT[j] < PT[stop] THEN
             	temp := PT[j];
                PT[j] := PT[stop];
                PT[stop] := temp;
            END_IF
            j := stop;
        END_WHILE
    END_FOR

    *)

    (* heapsort
    FOR heapsize := UINT_TO_INT(SIZE) TO 1 BY -1 DO
    	popmax := PT[1];
    	PT[1] := PT[heapsize];
       	i := 1;
    	hs2 := (heapsize / 2);
    	WHILE i <= hs2 DO
           	stop := i * 2 + 1;  
            	IF stop > heapsize THEN stop := stop - 1;
            	ELSIF PT[stop-1] > PT[stop] THEN stop := stop - 1;
    	 	END_IF
            	IF PT[i] < PT[stop] THEN
                		temp := PT[i];
                		PT[i] := PT[stop];
                		PT[stop] := temp;
            	END_IF
            	i := stop;
        	END_WHILE
    	PT[heapsize] := popmax;
    END_FOR

    _ARRAY_SORT2 := TRUE;
    *)

    (* old algorithm bubble sort used before rev 1.2
    stop := (SIZE - SIZEOF(PT)) / SIZEOF(PT);
    FOR i := 0 TO stop - 1 DO
    	FOR m := i + 1 TO stop DO
    		IF PT[i] > PT[m] THEN
    			temp := PT[i];
    			PT[i] := PT[m];
    			PT[m] := temp;
    		END_IF
    	END_FOR
    END_FOR
    FC_DL_OscArraySort := TRUE;

    *)


    (* revision history

    hm 	6.1.2007 	rev 1.1
    	changed return value to true

    hm	22. sep 2007	rev 1.2
    	changed sorting algorithm to heap sort for performance reasons

    hm 	14. nov 2007	rev 1.3
    	changed calculation of stop to be more efficient

    hm	15 dec 2007	rev 1.4
    	added function return true

    hm	5. jan 2008		rev 1.5
    	improved performance

    hm	16. mar. 2008	rev 1.6
    	changed type of input SIZE to uint

    hm	28. mar. 2008	rev 1.7
    	changed input f to PT

    hm	19. jan. 2011	rev 2.0
    	new faster algorithm using qucksort (Alexander Drikitis)

    *)

END_FUNCTION
