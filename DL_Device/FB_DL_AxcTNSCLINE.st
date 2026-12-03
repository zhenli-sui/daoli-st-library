(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AxcTNSCLINE
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU TN_SC_LINE ｜ License MIT
 *                         来源文件：OSCAT/OSCAT/OSCAT/oscat_network/POUs/TELNET_VISION/TN_SC_LINE.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(1 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(* 依赖内联 (inlined): TN_SC_XY2_ERROR *)
FUNCTION TN_SC_XY2_ERROR : BOOL
VAR_INPUT
	X1 : INT;
	Y1 : INT;
	X2 : INT;
	Y2 : INT;
END_VAR

(*
version 1.0		10. mai 2010
programmer		ks
tested by		ks

TN_SC_XY2_ERROR prüft ob die angegenene Koordinaten die einen rechteckigen Bereich angeben gültig sind 
*)
(* min und max werte prüfen *)
TN_SC_XY2_ERROR := Y1 < 0 OR X1 < 0 OR Y2 < 0 OR X2 < 0 OR Y1 > 23 OR X1 > 79 OR Y2 > 23 OR X2 > 79;

(* revision history
ks	10. mai. 2010	rev 1.0
	original version
*)
END_FUNCTION


TYPE us_TN_SCREEN :
STRUCT
	bya_CHAR: ARRAY [0..1919] OF BYTE;
	bya_COLOR: ARRAY [0..1919] OF BYTE;
	bya_BACKUP: ARRAY [0..1919] OF BYTE;
	bya_Line_Update: ARRAY [0..23] OF BOOL;
	by_Input_Exten_Code: BYTE;
	by_Input_ASCII_Code: BYTE;
	bo_Input_ASCII_IsNum: BOOL;
	in_Page_Number: INT; (* aktive Seiten-Nr. *)
	in_Cursor_X: INT; (* Cursor X-Position *)
	in_Cursor_Y: INT; (* Cursor Y-Position *)
	in_EOS_Offset: INT; (* End of String Offset *)
	by_Clear_Screen_Attr: BYTE; (* Clear-Screen Attr *)
	bo_Clear_Screen: BOOL; (* Clear-Screen auslösen *)
	bo_Modal_Dialog: BOOL; (* Modaler Dialog ist aktiv *)
	bo_Menue_Bar_Dialog: BOOL; (* Menue Dialog ist aktiv *)
END_STRUCT
END_TYPE

FUNCTION_BLOCK TN_SC_LINE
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
	Iin_X1 : INT;
	Iin_Y1 : INT;
	Iin_X2 : INT;
	Iin_Y2 : INT;
	Iby_ATTR : BYTE;
	Iby_BORDER : BYTE;
END_VAR
VAR_IN_OUT
	Xus_TN_SCREEN : us_TN_SCREEN;
END_VAR

(*
version 1.0		10. mai 2010
programmer		ks
tested by		ks

TN_SC_LINE zeichnet horizontale und vertikale Linien
*)
IF TN_SC_XY2_ERROR(Iin_X1,Iin_Y1,Iin_X2,Iin_Y2) THEN RETURN; END_IF;

(* Bordertype bestimmen *)
IF Iby_Border = BYTE#01 THEN (* Single Line *)
	by_Connect_Top_Char := BYTE#16#C2;
	by_Connect_Bottom_Char := BYTE#16#C1;
	by_Connect_Left_Char := BYTE#16#C3;
	by_Connect_Right_Char := BYTE#16#B4;
	by_Horzontal_Line_Char := BYTE#16#C4;
	by_Vertikal_Line_Char := BYTE#16#B3;
	by_Connect_Cruz_Char := BYTE#16#C5;
ELSIF Iby_Border = BYTE#02 THEN	(* Double Linie *)
	by_Connect_Top_Char := BYTE#16#CB;
	by_Connect_Bottom_Char := BYTE#16#CA;
	by_Connect_Left_Char := BYTE#16#CC;
	by_Connect_Right_Char := BYTE#16#B9;
	by_Horzontal_Line_Char := BYTE#16#CD;
	by_Vertikal_Line_Char := BYTE#16#BA;
	by_Connect_Cruz_Char := BYTE#16#CE;
ELSE (* Full Linie *)
	by_Connect_Top_Char := Iby_Border;
	by_Connect_Bottom_Char := Iby_Border;
	by_Connect_Left_Char := Iby_Border;
	by_Connect_Right_Char := Iby_Border;
	by_Horzontal_Line_Char := Iby_Border;
	by_Vertikal_Line_Char := Iby_Border;
	by_Connect_Cruz_Char := Iby_Border;
END_IF;

(* Vertikale Linie zeichnen *)
IF Iin_X1 = Iin_X2 THEN
	in_Offset_1 := (Iin_Y1 * 80) + Iin_X1;
	FOR in_ROW_Index := Iin_Y1 TO Iin_Y2 DO
		by_old_Char := Xus_TN_SCREEN.bya_CHAR[in_Offset_1]; (* bestehendes Zeichen auslesen *)
		by_Char := by_Vertikal_Line_Char; (* Standardzeichen vorbelegen *)
		IF by_old_Char = by_Horzontal_Line_Char THEN (* Schnittpunkt erkannt *)
			IF in_ROW_Index = Iin_Y1 THEN (* Anfang der Linie behandeln *)
				by_Char := by_Connect_Top_Char;
			ELSIF in_ROW_Index = Iin_Y2 THEN (* Ende der Linie behandeln *)
				by_Char := by_Connect_Bottom_Char;
			ELSE (* Kreuzungspunkt behandeln *)
				by_Char := by_Connect_Cruz_Char;
			END_IF;
		END_IF;
		Xus_TN_SCREEN.bya_Line_Update[in_ROW_Index] := TRUE; (* Zeile zum Updaten freigeben *)
		Xus_TN_SCREEN.bya_CHAR[in_Offset_1] := by_Char;
		Xus_TN_SCREEN.bya_COLOR[in_Offset_1] := Iby_Attr;
		in_Offset_1 := in_Offset_1 + 80;
	END_FOR;

ELSIF Iin_Y1 = Iin_Y2 THEN (* Horzontale Linie zeichnen *)
	Xus_TN_SCREEN.bya_Line_Update[Iin_Y1] := TRUE; (* Zeile zum Updaten freigeben *)
	in_Offset_1 := (Iin_Y1 * 80) + Iin_X1;
	FOR in_COL_Index := Iin_X1 TO Iin_X2 DO
		by_old_Char := Xus_TN_SCREEN.bya_CHAR[in_Offset_1]; (* bestehendes Zeichen auslesen *)
		by_Char := by_Horzontal_Line_Char; (* Standardzeichen vorbelegen *)
		IF by_old_Char = by_Vertikal_Line_Char THEN (* Schnittpunkt erkannt *)
			IF in_COL_Index = Iin_X1 THEN (* Anfang der Linie behandeln *)
				by_Char := by_Connect_Left_Char;
			ELSIF in_COL_Index = Iin_X2 THEN (* Ende der Linie behandeln *)
				by_Char := by_Connect_Right_Char;
			ELSE (* Kreuzungspunkt behandeln *)
				by_Char := by_Connect_Cruz_Char;
			END_IF;
		END_IF;
		Xus_TN_SCREEN.bya_CHAR[in_Offset_1] := by_Char;
		Xus_TN_SCREEN.bya_COLOR[in_Offset_1] := Iby_Attr;
		in_Offset_1 := in_Offset_1 + 1;
	END_FOR;
END_IF;

(* revision history
ks	10. mai. 2010	rev 1.0
	original version
*)
END_FUNCTION_BLOCK
