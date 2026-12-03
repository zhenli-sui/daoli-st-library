(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AxcFILEBLOCK1
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU FILE_BLOCK_1 ｜ License MIT
 *                         来源文件：OSCAT/OSCAT/OSCAT/oscat_network/POUs/FILE/FILE_BLOCK_1.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(2 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(* 依赖内联 (inlined): NW_BUF_LONG *)
TYPE
	NW_BUF_LONG  : ARRAY[0..NETWORK_BUFFER_LONG_SIZE] OF BYTE;
END_TYPE


TYPE FILE_SERVER_DATA :
STRUCT
	FILE_OPEN : BOOL;
	FILENAME : STRING;
	MODE : BYTE;
	OFFSET : UDINT;
	FILE_SIZE : UDINT;
	AUTO_CLOSE : TIME;
	ERROR : BYTE;
END_STRUCT
END_TYPE

TYPE NETWORK_BUFFER :
STRUCT
	SIZE : UINT;
	BUFFER : NW_BUF_LONG;
END_STRUCT
END_TYPE

FUNCTION_BLOCK FILE_BLOCK_1
VAR_IN_OUT
	MODE : BYTE;
	FILENAME : STRING;
	FSD : FILE_SERVER_DATA;
	PT : NETWORK_BUFFER;
END_VAR
VAR_INPUT
	POS : UDINT;
END_VAR
VAR_OUTPUT
	ERROR : BYTE;
	DATA : BYTE;
END_VAR
VAR
	step : INT;
	i : INT;
	data_start : UDINT;
	data_stop : UDINT;

	(*LOG_MSG : LOG_MSG;
	_debug_enable : BOOL := TRUE;*)
END_VAR

(*
version 1.0		23. sep. 2010
programmer 		ks
tested by			ks

FILE_BLOCK liefert das angeforderte BYTE einer Datei durch einlesen von möglichst grossen Datenblöcken
*)
CASE step OF
0:	IF MODE > 0 THEN
		ERROR := 0;
		IF FSD.FILE_OPEN AND (FSD.FILE_SIZE = 0 OR POS >= FSD.FILE_SIZE) THEN
			ERROR := 255;
			MODE := 0;
		ELSIF POS < data_start OR POS > data_stop OR NOT FSD.FILE_OPEN THEN (* Daten lesen notwendig *)
			FSD.FILENAME := FILENAME;
			FSD.MODE := 1; (* open + read *)
			FSD.OFFSET := POS;
			PT.SIZE := 65535; (* maximale anzahl lesen *);
			data_start := 0;
			data_stop := 0;
			step := 10;
		ELSE (* Daten sind im Buffer vorhanden *)
			i := UDINT_TO_INT(POS - data_start); (* index berechnen *)
			DATA := PT.BUFFER[i];
			MODE := 0;
			(* ---------------------- Debug-Message ----------------------------*)
			(*IF _debug_enable THEN
				LOG_CL.NEW_MSG := 'FB: Pos: ~1 Byte: ~2 >~3<';
				LOG_CL.PRINTF[1] := UDINT_TO_STRING(POS);
				LOG_CL.PRINTF[2] := BYTE_TO_STRING(DATA);
				LOG_CL.PRINTF[3] := CHR_TO_STRING(DATA);
				LOG_MSG();
			END_IF;*)
			(* -----------------------------------------------------------------*)
		END_IF;
	END_IF;

10:	IF FSD.MODE = 0 THEN (* Befehl beendet *)
		IF FSD.ERROR > 0 THEN
			ERROR := FSD.ERROR; (* Fehler ausgeben *)
			MODE := 0;
		ELSE
			data_start := POS;
			data_stop := POS + UINT_TO_UDINT(PT.SIZE) - 1;
		END_IF;
		step := 0;
	END_IF;
END_CASE;

(* revision history
ks	23. sep. 2010	rev 1.0
	original version
*)
END_FUNCTION_BLOCK
