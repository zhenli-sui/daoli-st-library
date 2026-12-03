(*==============================================================================
 * 组件名称 (Component)  : FB_DL_NetTnScAddShadow
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU TN_SC_ADD_SHADOW ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（2 个：TN_SC_SHADOW_ATTR, TN_SC_XY2_ERROR）、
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

FUNCTION FC_DL_NetTnScShadowAttr : BYTE (* Telnet vision *)(* http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=191 *)
    VAR_INPUT 
        IBY_ATTR : BYTE;
    END_VAR
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=191*)
    (* Background Farbe auf Schwarz ändern      *)
    (* und dunkle Fordergrundfarben einschalten *)  
    FC_DL_NetTnScShadowAttr := ((IBY_ATTR AND BYTE#2#11110000) OR BYTE#2#00001000);

    (* revision history
    ks	10. mai. 2010	rev 1.0
    	original version
    *)
END_FUNCTION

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

FUNCTION_BLOCK FB_DL_NetTnScAddShadow (* Telnet vision *)(* http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=184 *)
    VAR 
        in_Offset : INT;
        in_X : INT;
        in_Y : INT;
    END_VAR
    VAR_INPUT 
        IIN_Y1 : INT;
        IIN_X1 : INT;
        IIN_Y2 : INT;
        IIN_X2 : INT;
        IIN_OPTION : INT;
    END_VAR
    VAR_IN_OUT 
        XUS_TN_SCREEN : us_TN_SCREEN;
    END_VAR
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=184*)
    IF FC_DL_NetTnScXy2Error(IIN_X1,IIN_Y1,IIN_X2,IIN_Y2) THEN RETURN; END_IF

    IF IIN_Y1 < 0 OR IIN_X1 < 0 OR IIN_Y2 < 0 OR IIN_X2 < 0 THEN RETURN; END_IF (* min werte prüfen *)
    IF IIN_Y1 > 23 OR IIN_X1 > 79 OR IIN_Y2 > 23 OR IIN_X2 > 79 THEN RETURN; END_IF (* max werte prüfen *)

    in_Offset := (IIN_Y1 * 80) + IIN_X2;

    IF IIN_OPTION = INT#00 THEN
    	(* Schatten durch Farbanpassung erzeugen *)
    	FOR in_Y := IIN_Y1 TO IIN_Y2 DO
    		XUS_TN_SCREEN.bya_COLOR[in_Offset] := FC_DL_NetTnScShadowAttr(XUS_TN_SCREEN.bya_COLOR[in_Offset]);
    		in_Offset := in_Offset + 80;
    		XUS_TN_SCREEN.bya_Line_Update[in_Y] := TRUE; (* Zeile für Update eintragen *)
    	END_FOR
    ELSE
    	(* Schatten durch Farbe Schwarz und Leerzeichen erzeugen *)
    	FOR in_Y := IIN_Y1 TO IIN_Y2 DO
    		XUS_TN_SCREEN.bya_COLOR[in_Offset] := BYTE#00;
    		XUS_TN_SCREEN.bya_CHAR[in_Offset] := BYTE#32;
    		in_Offset := in_Offset + 80;
    		XUS_TN_SCREEN.bya_Line_Update[in_Y] := TRUE; (* Zeile für Update eintragen *)
    	END_FOR
    END_IF

    in_Offset := (IIN_Y2 * 80) + IIN_X1;

    IF IIN_OPTION = INT#00 THEN
    	(* Schatten durch Farbanpassung erzeugen *)
    	FOR in_X  := IIN_X1 TO IIN_X2 DO
    		XUS_TN_SCREEN.bya_COLOR[in_Offset] := FC_DL_NetTnScShadowAttr(XUS_TN_SCREEN.bya_COLOR[in_Offset]);
    		in_Offset := in_Offset + 1;
    	END_FOR
    ELSE
    	(* Schatten durch Farbe Schwarz und Leerzeichen erzeugen *)
    	FOR in_X  := IIN_X1 TO IIN_X2 DO
    		XUS_TN_SCREEN.bya_COLOR[in_Offset] := BYTE#00;
    		XUS_TN_SCREEN.bya_CHAR[in_Offset] := BYTE#32;
    		in_Offset := in_Offset + 1;
    	END_FOR
    END_IF

    (* revision history
    ks	10. mai. 2010	rev 1.0
    	original version
    *)
END_FUNCTION_BLOCK
