(*==============================================================================
 * 组件名称 (Component)  : FB_DL_NetTnScBox
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU TN_SC_BOX ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（2 个：TN_SC_XY2_ERROR, TN_SC_FILL）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
TYPE us_TN_SCREEN :
STRUCT
        bya_CHAR : ARRAY[0..1919] OF BYTE;
        bya_COLOR : ARRAY[0..1919] OF BYTE;
        bya_BACKUP : ARRAY[0..1919] OF BYTE;
        bya_Line_Update : ARRAY[0..23] OF BOOL;
        by_Input_Exten_Code : BYTE;
        by_Input_ASCII_Code : BYTE;
        bo_Input_ASCII_IsNum : BOOL;
        in_Page_Number : INT; (* aktive Seiten-Nr. *)
        in_Cursor_X : INT; (* Cursor X-Position *)
        in_Cursor_Y : INT; (* Cursor Y-Position *)
        in_EOS_Offset : INT; (* End of String Offset *)
        by_Clear_Screen_Attr : BYTE; (* Clear-Screen Attr *)
        bo_Clear_Screen : BOOL; (* Clear-Screen auslösen *)
        bo_Modal_Dialog : BOOL; (* Modaler Dialog ist aktiv *)
        bo_Menue_Bar_Dialog : BOOL; (* Menue Dialog ist aktiv *)
    END_STRUCT;
END_TYPE

FUNCTION FC_DL_NetTnScXy2Error : BOOL (* Telnet vision *)(* http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=196 *)
    VAR_INPUT 
        X1 : INT;
        Y1 : INT;
        X2 : INT;
        Y2 : INT;
    END_VAR
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=196*)
    (* min und max werte prüfen *)
    FC_DL_NetTnScXy2Error := Y1 < 0 OR X1 < 0 OR Y2 < 0 OR X2 < 0 OR Y1 > 23 OR X1 > 79 OR Y2 > 23 OR X2 > 79;

    (* revision history
    ks	10. mai. 2010	rev 1.0
    	original version
    *)
END_FUNCTION

FUNCTION_BLOCK FB_DL_NetTnScFill (* Telnet vision *)(* http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=187 *)
    VAR 
        in_X : INT;
        in_Y : INT;
        in_Offset : INT;
    END_VAR
    VAR_INPUT 
        IIN_Y1 : INT;
        IIN_X1 : INT;
        IIN_Y2 : INT;
        IIN_X2 : INT;
        IBY_CHAR : BYTE;
        IBY_ATTR : BYTE;
    END_VAR
    VAR_IN_OUT 
        XUS_TN_SCREEN : us_TN_SCREEN;
    END_VAR
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=187*)
    IF FC_DL_NetTnScXy2Error(IIN_X1,IIN_Y1,IIN_X2,IIN_Y2) THEN RETURN; END_IF

    FOR in_Y := IIN_Y1 TO IIN_Y2 DO
    	XUS_TN_SCREEN.bya_Line_Update[in_Y] := TRUE; (* Zeile zum Updaten freigeben *)
    	in_Offset := (in_Y * 80) + IIN_X1;
    	FOR in_X := IIN_X1 TO IIN_X2 DO
    		XUS_TN_SCREEN.bya_CHAR[in_Offset]  := IBY_CHAR; (* Zeichen eintragen *)
    		XUS_TN_SCREEN.bya_COLOR[in_Offset] := IBY_ATTR; (* Farbe eintragen *)
    		in_Offset := in_Offset + 1;
    	END_FOR
    END_FOR

    (* revision history
    ks	10. mai. 2010	rev 1.0
    	original version
    *)
END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_DL_NetTnScBox (* Telnet vision *)(* http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=186 *)
    VAR 
        FB_TN_SC_FILL : FB_DL_NetTnScFill;
        by_BorderChar_L_T : BYTE;
        by_BorderChar_T : BYTE;
        by_BorderChar_B : BYTE;
        by_BorderChar_R_T : BYTE;
        by_BorderChar_L : BYTE;
        by_BorderChar_R : BYTE;
        by_BorderChar_L_B : BYTE;
        by_BorderChar_R_B : BYTE;
        in_Y : INT;
        in_X : INT;
        in_Border_Offset : INT;
        in_Offset_1 : INT;
        in_Offset_2 : INT;
    END_VAR
    VAR_INPUT 
        IIN_Y1 : INT;
        IIN_X1 : INT;
        IIN_Y2 : INT;
        IIN_X2 : INT;
        IBY_FILL : BYTE;
        IBY_ATTR : BYTE;
        IIN_BORDER : INT;
    END_VAR
    VAR_IN_OUT 
        XUS_TN_SCREEN : us_TN_SCREEN;
    END_VAR
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=186*)
    IF FC_DL_NetTnScXy2Error(IIN_X1,IIN_Y1,IIN_X2,IIN_Y2) THEN RETURN; END_IF

    (* Bordertype bestimmen *)
    CASE IIN_BORDER OF
    0:
    	in_Border_Offset := 0;
    1:
    	by_BorderChar_L_T := BYTE#218; (* links oben *)
    	by_BorderChar_T := BYTE#196; (* oben *)
    	by_BorderChar_R_T := BYTE#191; (* rechts oben *)
    	by_BorderChar_L := BYTE#179; (* links *)
    	by_BorderChar_R := BYTE#179; (* rechts *)
    	by_BorderChar_B := BYTE#196; (* unten *)
    	by_BorderChar_L_B := BYTE#217; (* links unten *)
    	by_BorderChar_R_B := BYTE#192; (* rechts unten *)
    	in_Border_Offset := 1;
     2:
    	by_BorderChar_L_T := BYTE#201;
    	by_BorderChar_T := BYTE#205;
    	by_BorderChar_R_T := BYTE#187;
    	by_BorderChar_L := BYTE#186;
    	by_BorderChar_R := BYTE#186;
    	by_BorderChar_B := BYTE#205;
    	by_BorderChar_L_B := BYTE#188;
    	by_BorderChar_R_B := BYTE#200;
    	in_Border_Offset := 1;
    ELSE
    	by_BorderChar_L_T := BYTE#32;
    	by_BorderChar_T := BYTE#32;
    	by_BorderChar_R_T := BYTE#32;
    	by_BorderChar_L := BYTE#32;
    	by_BorderChar_R := BYTE#32;
    	by_BorderChar_B := BYTE#32;
    	by_BorderChar_L_B := BYTE#32;
    	by_BorderChar_R_B := BYTE#32;
    	in_Border_Offset := 1;

    END_CASE

    IF IBY_FILL > BYTE#0 THEN (* FC_DL_OscFill Zeichen vorhanden ? -> Box zeichnen *)

    	(* FC_DL_OscFill-Function um eine Zeichenreihe kleiner zeichnen *)
    	FB_TN_SC_FILL(	IIN_Y1 := IIN_Y1 + in_Border_Offset,
    					IIN_X1 := IIN_X1 + in_Border_Offset,
    					IIN_Y2 := IIN_Y2 - in_Border_Offset,
    					IIN_X2 := IIN_X2 - in_Border_Offset,
    					Iby_CHAR := IBY_FILL,
    					IBY_ATTR := IBY_ATTR,
    					XUS_TN_SCREEN := XUS_TN_SCREEN);
    END_IF

    IF IIN_BORDER = 0 THEN RETURN; END_IF

    (* linken und rechten Rand ausgeben *)

    in_Offset_1 := (IIN_Y1 * 80) + IIN_X1;
    in_Offset_2 := (IIN_Y1 * 80) + IIN_X2;

    FOR in_Y := IIN_Y1 TO IIN_Y2 DO

    	(* Zeile zum Updaten freigeben *)
    	XUS_TN_SCREEN.bya_Line_Update[in_Y] := TRUE;

    	XUS_TN_SCREEN.bya_CHAR[in_Offset_1] := by_BorderChar_L;
    	XUS_TN_SCREEN.bya_COLOR[in_Offset_1] := IBY_ATTR;

    	XUS_TN_SCREEN.bya_CHAR[in_Offset_2] := by_BorderChar_R;
    	XUS_TN_SCREEN.bya_COLOR[in_Offset_2] := IBY_ATTR;

    	in_Offset_1 := in_Offset_1 + 80;
    	in_Offset_2 := in_Offset_2 + 80;

    END_FOR

    (* unteren und oberen Rand ausgeben *)
    in_Offset_1 := (IIN_Y1 * 80) + IIN_X1;
    in_Offset_2 := (IIN_Y2 * 80) + IIN_X1;

    FOR in_X := IIN_X1 TO IIN_X2 DO

    	XUS_TN_SCREEN.bya_CHAR[in_Offset_1] := by_BorderChar_T;
    	XUS_TN_SCREEN.bya_COLOR[in_Offset_1] := IBY_ATTR;

    	XUS_TN_SCREEN.bya_CHAR[in_Offset_2] := by_BorderChar_B;
    	XUS_TN_SCREEN.bya_COLOR[in_Offset_2] := IBY_ATTR;

    	in_Offset_1 := in_Offset_1 + INT#1;
    	in_Offset_2 := in_Offset_2 + INT#1;

    END_FOR

    (* linke obere Ecke ausgeben *)
    in_Offset_1 := (IIN_Y1 * 80) + IIN_X1;
    XUS_TN_SCREEN.bya_CHAR[in_Offset_1] := by_BorderChar_L_T;
    XUS_TN_SCREEN.bya_COLOR[in_Offset_1] := IBY_ATTR;

    (* rechte obere Ecke ausgeben *)
    in_Offset_1 := (IIN_Y1 * 80) + IIN_X2;
    XUS_TN_SCREEN.bya_CHAR[in_Offset_1] := by_BorderChar_R_T;
    XUS_TN_SCREEN.bya_COLOR[in_Offset_1] := IBY_ATTR;

    (* linke untere Ecke ausgeben *)
    in_Offset_1 := (IIN_Y2 * 80) + IIN_X1;
    XUS_TN_SCREEN.bya_CHAR[in_Offset_1] := by_BorderChar_R_B;
    XUS_TN_SCREEN.bya_COLOR[in_Offset_1] := IBY_ATTR;

    (* rechte untere Ecke ausgeben *)
    in_Offset_1 := (IIN_Y2 * 80) + IIN_X2;
    XUS_TN_SCREEN.bya_CHAR[in_Offset_1] := by_BorderChar_L_B;
    XUS_TN_SCREEN.bya_COLOR[in_Offset_1] := IBY_ATTR;

    (* revision history
    ks	10. mai. 2010	rev 1.0
    	original version
    *)
END_FUNCTION_BLOCK
