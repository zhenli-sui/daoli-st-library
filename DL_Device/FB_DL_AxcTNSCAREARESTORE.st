(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AxcTNSCAREARESTORE
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU TN_SC_AREA_RESTORE ｜ License MIT
 *                         来源文件：OSCAT/OSCAT/OSCAT/oscat_network/POUs/TELNET_VISION/TN_SC_AREA_RESTORE.TcPOU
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

FUNCTION_BLOCK TN_SC_AREA_RESTORE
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
	Xus_TN_SCREEN : us_TN_SCREEN;
END_VAR

(*
version 1.0		10. mai 2010
programmer		ks
tested by		ks

TN_SC_AREA_RESTORE stellt den zuvor gesicherten Bildschirmbereich wieder her
*)
IF Xus_TN_SCREEN.bya_BACKUP[0] > BYTE#00 THEN

	(* Parameter auslesen *)
	in_X1 := BYTE_TO_INT(Xus_TN_SCREEN.bya_BACKUP[1]);
	in_Y1 := BYTE_TO_INT(Xus_TN_SCREEN.bya_BACKUP[2]);
	in_X2 := BYTE_TO_INT(Xus_TN_SCREEN.bya_BACKUP[3]);
	in_Y2 := BYTE_TO_INT(Xus_TN_SCREEN.bya_BACKUP[4]);

	IF TN_SC_XY2_ERROR(in_X1,in_Y1,in_X2,in_Y2) THEN RETURN; END_IF;
	in_Offset_2 := 5;

	(* CHAR und COLOR von BUFFER wiederherstellen *)
	FOR in_Y := in_Y1 TO in_Y2 DO

		Xus_TN_SCREEN.bya_Line_Update[in_Y] := TRUE; (* Zeile zum Updaten freigeben *)
		in_Offset_1 := (in_Y * 80) + in_X1;

		FOR in_X := in_X1 TO in_X2 DO

			Xus_TN_SCREEN.bya_CHAR[in_Offset_1] := Xus_TN_SCREEN.bya_BACKUP[in_Offset_2];
			in_Offset_2 := in_Offset_2 + INT#01;

			Xus_TN_SCREEN.bya_COLOR[in_Offset_1] := Xus_TN_SCREEN.bya_BACKUP[in_Offset_2];
			in_Offset_2 := in_Offset_2 + INT#01;
			in_Offset_1 := in_Offset_1 + INT#01;

		END_FOR;
	END_FOR;

	(* Daten als ungültig markieren *)
	Xus_TN_SCREEN.bya_BACKUP[0] := BYTE#00;
END_IF;

(* revision history
ks	10. mai. 2010	rev 1.0
	original version
*)
END_FUNCTION_BLOCK
