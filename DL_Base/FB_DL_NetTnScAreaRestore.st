(*==============================================================================
 * 组件名称 (Component)  : FB_DL_NetTnScAreaRestore
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU TN_SC_AREA_RESTORE ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：TN_SC_XY2_ERROR）、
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

FUNCTION_BLOCK FB_DL_NetTnScAreaRestore (* Telnet vision *)(* http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=184 *)
    VAR 
        in_Offset_1 : INT;
        in_Offset_2 : INT;
        in_Y : INT;
        in_X : INT;
        in_Y1 : INT;
        in_X1 : INT;
        in_Y2 : INT;
        in_X2 : INT;
    END_VAR
    VAR_IN_OUT 
        XUS_TN_SCREEN : us_TN_SCREEN;
    END_VAR
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=184*)
    IF XUS_TN_SCREEN.bya_BACKUP[0] > BYTE#00 THEN

    	(* Parameter auslesen *)
    	in_X1 := BYTE_TO_INT(XUS_TN_SCREEN.bya_BACKUP[1]);
    	in_Y1 := BYTE_TO_INT(XUS_TN_SCREEN.bya_BACKUP[2]);
    	in_X2 := BYTE_TO_INT(XUS_TN_SCREEN.bya_BACKUP[3]);
    	in_Y2 := BYTE_TO_INT(XUS_TN_SCREEN.bya_BACKUP[4]);

    	IF FC_DL_NetTnScXy2Error(in_X1,in_Y1,in_X2,in_Y2) THEN RETURN; END_IF
    	in_Offset_2 := 5;

    	(* CHAR und COLOR von BUFFER wiederherstellen *)
    	FOR in_Y := in_Y1 TO in_Y2 DO

    		XUS_TN_SCREEN.bya_Line_Update[in_Y] := TRUE; (* Zeile zum Updaten freigeben *)
    		in_Offset_1 := (in_Y * 80) + in_X1;

    		FOR in_X := in_X1 TO in_X2 DO

    			XUS_TN_SCREEN.bya_CHAR[in_Offset_1] := XUS_TN_SCREEN.bya_BACKUP[in_Offset_2];
    			in_Offset_2 := in_Offset_2 + INT#01;

    			XUS_TN_SCREEN.bya_COLOR[in_Offset_1] := XUS_TN_SCREEN.bya_BACKUP[in_Offset_2];
    			in_Offset_2 := in_Offset_2 + INT#01;
    			in_Offset_1 := in_Offset_1 + INT#01;

    		END_FOR
    	END_FOR

    	(* Daten als ungültig markieren *)
    	XUS_TN_SCREEN.bya_BACKUP[0] := BYTE#00;
    END_IF

    (* revision history
    ks	10. mai. 2010	rev 1.0
    	original version
    *)
END_FUNCTION_BLOCK
