(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BldBlindScene
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBuild.BLIND_SCENE ｜ 原 POU BLIND_SCENE ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_BldBlindScene (* Jalousie *)(* http://www.oscat.de/images/OSCATBuilding/oscat_building100_en.pdf#page=87 *)
    VAR_INPUT 
        UP : BOOL;
        DN : BOOL;
        S_IN : BYTE;
        PI : BYTE;
        AI : BYTE;
        ENABLE : BOOL;
        SWRITE : BOOL;
        SCENE : BYTE;
    END_VAR
    VAR_OUTPUT 
        QU : BOOL;
        QD : BOOL;
        STATUS : BYTE;
        PO : BYTE;
        AO : BYTE;
    END_VAR
    VAR RETAIN
        sx : ARRAY[0..15, 0..2] OF BYTE;
    END_VAR
    VAR 
        x : BYTE;
    END_VAR
    (*http://www.oscat.de/images/OSCATBuilding/oscat_building100_en.pdf#page=87*)
    (* delete all bits except the lower 4 of SCENE *)
    x := SCENE AND 16#0F;

    IF ENABLE AND sx[x,2] > 0 AND UP AND DN THEN
    	PO := sx[x,0];
    	AO := sx[x,1];
    	STATUS := 160 + x;  (* STATUS number is 160 to 175 for the 16 scenes *)
    	QU := TRUE;
    	QD := TRUE;
    ELSE
    	QU := UP;
    	QD := DN;
    	STATUS := S_IN;
    	PO := PI;
    	AO := AI;
    END_IF

    (* write SCENE if necessary *)
    IF SWRITE THEN
    	STATUS := 176;		(* write SCENE *)
    	sx[x,0] := PI;
    	sx[x,1] := AI;
    	IF ENABLE THEN sx[x,2] := 1; ELSE sx[x,2] := 0; END_IF (* if sx[x,2] = 0 the SCENE is disabled *)
    END_IF


    (* revision history
    hm	24. oct 2007	rev 1.0
    	original release

    hm		29.1.2008	rev 1.1
    	replaced shr/shl with and for better performance
    *)


END_FUNCTION_BLOCK
