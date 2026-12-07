(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AxcIRTRANSSERVER1
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU IRTRANS_SERVER_1 ｜ License MIT
 *                         来源文件：OSCAT/OSCAT/OSCAT/oscat_network/POUs/DRIVER/IRTRANS_SERVER_1.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(2 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(* 依赖内联 (inlined): IP_FIFO_DATA, NW_BUF_SHORT *)
TYPE IP_FIFO_DATA :
STRUCT
	X : ARRAY [1..128] OF BYTE; 	(* IP_ID FIFO Speicher          *)
	Y : ARRAY [1..128] OF BYTE; 	(* IP_ID Zähler                 *)
	ID : BYTE;					(* höchste vergabene id         *)
	MAX_ID : BYTE;				(* maximal Anmeldungen pro ID   *)
	INIT : BOOL;					(* Initialisierung durchgeführt *)
	EMPTY : BOOL;				(* FIFO leer                    *)
	FULL : BOOL;					(* FIFO voll                    *)
	TOP : INT;					(* maximale anzahl in FIFO      *)
	NW : INT;					(* Schreibzeiger                *)
	NR : INT;						(* Lesezeiger                   *)
END_STRUCT
END_TYPE

TYPE
	NW_BUF_SHORT : ARRAY[0..NETWORK_BUFFER_SHORT_SIZE] OF BYTE;
END_TYPE


TYPE IP_C :
STRUCT
	C_MODE : BYTE;						(*W Mode: TCP/UCP AKTIV/PASSIV                               *)
	C_PORT : WORD;						(*W Portnummer                                               *)
	C_IP : DWORD;						(*W IP-Adresse gepackt wwxxyyzz = www.xxx.yyy.zzz            *)
	C_STATE : BYTE;						(*R Verbindungsstatus ON/OFF + Flanke ON/OFF                 *)
	C_ENABLE : BOOL;					(*W Freigabe für Connect                                     *)
	R_OBSERVE : BOOL;					(*W Empfang ueberwachen                                      *)
	TIME_RESET : BOOL;					(*W Alle Timer ruecksetzen                                   *)
	ERROR : DWORD;					(*R vvwwxxyy (vv = CON_ERROR, ww = SEN_ERROR, xx = REC_ERROR *)
	FIFO : IP_FIFO_DATA;					(*I IP FIFO Struktur                                         *)
	MAILBOX : ARRAY [1..16] OF BYTE;	(*I Mailbox: Datenbereich für Bausteindatenaustausch         *)
END_STRUCT
END_TYPE

TYPE NETWORK_BUFFER_SHORT :
STRUCT
	SIZE : UINT;
	BUFFER : NW_BUF_SHORT;
END_STRUCT
END_TYPE

FUNCTION_BLOCK IRTRANS_SERVER_1
VAR_IN_OUT
	IP_C : IP_C; (* IP_Control Verwaltungsstruktur *)
	S_BUF : NETWORK_BUFFER_SHORT;
	R_BUF : NETWORK_BUFFER_SHORT;
END_VAR
VAR_INPUT
	UDP_TCP : BOOL;
END_VAR
VAR_OUTPUT
	S_ENABLE : BOOL;
	R_ENABLE : BOOL;
	ERROR : DWORD;
END_VAR
VAR
	t : TON;
END_VAR

(*
version 1.1		17. may. 2011
programmer 		ks
tested by			ks
*)
IF NOT IP_C.C_ENABLE THEN
	(* IP Datenverkehr einrichten *)
	IP_C.C_PORT := WORD#0; (* Portnummer eintragen *)
	IP_C.C_IP := DWORD#00; (* IP eintragen *)
	IP_C.C_MODE := SEL(UDP_TCP,5,4); (* 4 = Mode: TCP+PASSIV+PORT / 5 = Mode: UDP+PASSIV+PORT*)
	IP_C.C_ENABLE := TRUE; (* Verbindungsaufbau freigeben *)
	IP_C.R_OBSERVE := FALSE; (* Datenempfang ueberwachen *)
	IP_C.TIME_RESET := TRUE; (* Zeitueberwachung rücksetzen *)
	S_BUF.SIZE := UINT#0; (* Sendedaten rücksetzen *)
	R_BUF.SIZE := UINT#0; (* Empfangsdaten rücksetzen *)
END_IF;

R_ENABLE := IP_C.C_STATE > 127;
S_ENABLE := R_ENABLE AND (IP_C.MAILBOX[1] > 0 OR IP_C.C_MODE <> 5);
ERROR := IP_C.ERROR;

t(IN:= IP_C.ERROR > 0, PT:=T#5s);
IF t.Q THEN
	IP_C.TIME_RESET := TRUE; (* Error Reset *)
END_IF;

(* revision history
ks	6. dec 2009		rev 1.0
	original version

ks	17. may 2011		rev 1.1
	neue Fehlerausgabe und Empfangsbuffer rücksetzen
*)
END_FUNCTION_BLOCK
