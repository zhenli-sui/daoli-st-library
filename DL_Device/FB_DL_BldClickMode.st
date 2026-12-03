(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BldClickMode
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBuild.CLICK_MODE ｜ 原 POU CLICK_MODE ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_BldClickMode (* Electrical *)(* http://www.oscat.de/images/OSCATBuilding/oscat_building100_en.pdf#page=49 *)
    VAR_INPUT 
        IN : BOOL;
    END_VAR
    VAR_OUTPUT 
        SINGLE : BOOL;
        DOUBLE : BOOL;
        LONG : BOOL;
        TP_LONG : BOOL;
    END_VAR
    VAR_INPUT 
        T_LONG : TIME := TIME#500ms;
    END_VAR
    VAR 
        Timer : TP;
        cnt : INT;
        last : BOOL;
    END_VAR
    (*http://www.oscat.de/images/OSCATBuilding/oscat_building100_en.pdf#page=49*)
    (* when input goes high start the Timer to decode pulses *)
    Timer(IN := IN, PT := T_LONG);
    SINGLE := FALSE;
    DOUBLE := FALSE;

    IF Timer.Q THEN
    	(* decode pulses while the Timer is active *)
    	IF NOT IN AND last THEN	cnt := cnt + 1; END_IF
    ELSE
    	CASE cnt OF
    		1 : SINGLE := TRUE;
    		2 : DOUBLE := TRUE;
    	END_CASE
    	cnt := 0;
    END_IF
    last := IN;
    TP_LONG := NOT Timer.Q AND (NOT LONG) AND IN;
    LONG := NOT Timer.Q AND IN;




    (* revision history

    hm	13. nov. 2008	rev 1.0
    	original release

    *)
END_FUNCTION_BLOCK
