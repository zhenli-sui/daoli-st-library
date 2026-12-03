(*==============================================================================
 * 组件名称 (Component)  : FB_DL_NetTnScLine
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU TN_SC_LINE ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：TN_SC_XY2_ERROR）、
 *                         全局常量（2 个）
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

FUNCTION_BLOCK FB_DL_NetTnScLine (* Telnet vision *)(* http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=188 *)
    VAR 
        by_Connect_Left_Char : BYTE;
        by_Connect_Right_Char : BYTE;
        by_Connect_Top_Char : BYTE;
        by_Connect_Bottom_Char : BYTE;
        by_Connect_Cruz_Char : BYTE;
        by_Vertikal_Line_Char : BYTE;
        by_Horzontal_Line_Char : BYTE;
        by_old_Char : BYTE;
        in_Offset_1 : INT;
        in_ROW_Index : INT;
        in_COL_Index : INT;
        by_Char : BYTE;
    END_VAR
    VAR_INPUT 
        IIN_X1 : INT;
        IIN_Y1 : INT;
        IIN_X2 : INT;
        IIN_Y2 : INT;
        IBY_ATTR : BYTE;
        IBY_BORDER : BYTE;
    END_VAR
    VAR_IN_OUT 
        XUS_TN_SCREEN : us_TN_SCREEN;
    END_VAR
    (* 上游 .var 全局常量内联 / inlined upstream constants *)
    VAR CONSTANT
        cC : REAL := 299792458;
        ce : REAL := 2.7182818284590451;
    END_VAR

    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=188*)
    IF FC_DL_NetTnScXy2Error(IIN_X1,IIN_Y1,IIN_X2,IIN_Y2) THEN RETURN; END_IF

    (* Bordertype bestimmen *)
    IF IBY_BORDER = BYTE#01 THEN (* Single Line *)
    	by_Connect_Top_Char := BYTE#16#C2;
    	by_Connect_Bottom_Char := BYTE#16#C1;
    	by_Connect_Left_Char := BYTE#16#C3;
    	by_Connect_Right_Char := BYTE#16#B4;
    	by_Horzontal_Line_Char := BYTE#16#C4;
    	by_Vertikal_Line_Char := BYTE#16#B3;
    	by_Connect_Cruz_Char := BYTE#16#C5;
    ELSIF IBY_BORDER = BYTE#02 THEN	(* Double Linie *)
    	by_Connect_Top_Char := BYTE#16#CB;
    	by_Connect_Bottom_Char := BYTE#16#CA;
    	by_Connect_Left_Char := BYTE#16#CC;
    	by_Connect_Right_Char := BYTE#16#B9;
    	by_Horzontal_Line_Char := BYTE#16#CD;
    	by_Vertikal_Line_Char := BYTE#16#BA;
    	by_Connect_Cruz_Char := BYTE#16#CE;
    ELSE (* Full Linie *)
    	by_Connect_Top_Char := IBY_BORDER;
    	by_Connect_Bottom_Char := IBY_BORDER;
    	by_Connect_Left_Char := IBY_BORDER;
    	by_Connect_Right_Char := IBY_BORDER;
    	by_Horzontal_Line_Char := IBY_BORDER;
    	by_Vertikal_Line_Char := IBY_BORDER;
    	by_Connect_Cruz_Char := IBY_BORDER;
    END_IF

    (* Vertikale Linie zeichnen *)
    IF IIN_X1 = IIN_X2 THEN
    	in_Offset_1 := (IIN_Y1 * 80) + IIN_X1;
    	FOR in_ROW_Index := IIN_Y1 TO IIN_Y2 DO
    		by_old_Char := XUS_TN_SCREEN.bya_CHAR[in_Offset_1]; (* bestehendes Zeichen auslesen *)
    		by_Char := by_Vertikal_Line_Char; (* Standardzeichen vorbelegen *)
    		IF by_old_Char = by_Horzontal_Line_Char THEN (* Schnittpunkt erkannt *)
    			IF in_ROW_Index = IIN_Y1 THEN (* Anfang der Linie behandeln *)
    				by_Char := by_Connect_Top_Char;
    			ELSIF in_ROW_Index = IIN_Y2 THEN (* Ende der Linie behandeln *)
    				by_Char := by_Connect_Bottom_Char;
    			ELSE (* Kreuzungspunkt behandeln *)
    				by_Char := by_Connect_Cruz_Char;
    			END_IF
    		END_IF
    		XUS_TN_SCREEN.bya_Line_Update[in_ROW_Index] := TRUE; (* Zeile zum Updaten freigeben *)
    		XUS_TN_SCREEN.bya_CHAR[in_Offset_1] := by_Char;
    		XUS_TN_SCREEN.bya_COLOR[in_Offset_1] := IBY_ATTR;
    		in_Offset_1 := in_Offset_1 + 80;
    	END_FOR

    ELSIF IIN_Y1 = IIN_Y2 THEN (* Horzontale Linie zeichnen *)
    	XUS_TN_SCREEN.bya_Line_Update[IIN_Y1] := TRUE; (* Zeile zum Updaten freigeben *)
    	in_Offset_1 := (IIN_Y1 * 80) + IIN_X1;
    	FOR in_COL_Index := IIN_X1 TO IIN_X2 DO
    		by_old_Char := XUS_TN_SCREEN.bya_CHAR[in_Offset_1]; (* bestehendes Zeichen auslesen *)
    		by_Char := by_Horzontal_Line_Char; (* Standardzeichen vorbelegen *)
    		IF by_old_Char = by_Vertikal_Line_Char THEN (* Schnittpunkt erkannt *)
    			IF in_COL_Index = IIN_X1 THEN (* Anfang der Linie behandeln *)
    				by_Char := by_Connect_Left_Char;
    			ELSIF in_COL_Index = IIN_X2 THEN (* Ende der Linie behandeln *)
    				by_Char := by_Connect_Right_Char;
    			ELSE (* Kreuzungspunkt behandeln *)
    				by_Char := by_Connect_Cruz_Char;
    			END_IF
    		END_IF
    		XUS_TN_SCREEN.bya_CHAR[in_Offset_1] := by_Char;
    		XUS_TN_SCREEN.bya_COLOR[in_Offset_1] := IBY_ATTR;
    		in_Offset_1 := in_Offset_1 + 1;
    	END_FOR
    END_IF

    (* revision history
    ks	10. mai. 2010	rev 1.0
    	original version
    *)
END_FUNCTION_BLOCK
