(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AxcNETVARX8
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU NET_VAR_X8 ｜ License MIT
 *                         来源文件：OSCAT/OSCAT/OSCAT/oscat_network/POUs/NET_VAR/NET_VAR_X8.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(1 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(* 依赖内联 (inlined): DW_TO_REAL, REAL_TO_DW, NETWORK_BUFFER, NW_BUF_LONG *)
TYPE
	NW_BUF_LONG  : ARRAY[0..NETWORK_BUFFER_LONG_SIZE] OF BYTE;
END_TYPE

FUNCTION DW_TO_REAL : REAL
VAR_INPUT
	X : DWORD;
END_VAR
VAR
	pt : POINTER TO REAL;
END_VAR

(*
version 1.0	18. apr. 2008
programmer 	hugo
tested by		tobias

this function converts a DWORD to REAL in a bitwise manner.
*)
pt := ADR(X);
DW_TO_REAL := pt^;

(* revision history
hm	18. apr. 2008
	original version

*)
END_FUNCTION

FUNCTION REAL_TO_DW : DWORD
VAR_INPUT
	X : REAL;
END_VAR
VAR
	pt : POINTER TO DWORD;
END_VAR

(*
version 1.0	18. apr. 2008
programmer 	hugo
tested by		tobias

this function converts a 32 Bit Real to a dword in a bitwise manner.
*)
pt := ADR(X);
REAL_TO_DW := pt^;

(* revision history
hm	18. apr. 2008
	original version

*)
END_FUNCTION

TYPE NETWORK_BUFFER :
STRUCT
	SIZE : UINT;
	BUFFER : NW_BUF_LONG;
END_STRUCT
END_TYPE


TYPE NET_VAR_DATA :
STRUCT
	CYCLE : UDINT;
	STATE : BYTE;
	INDEX : INT;
	ID_MAX : USINT;
	ERROR_ID : BYTE;
	BUF_SIZE : UINT;
	S_BUF : NETWORK_BUFFER;
	R_BUF : NETWORK_BUFFER;
END_STRUCT
END_TYPE

FUNCTION_BLOCK NET_VAR_X8
VAR_IN_OUT
	X : NET_VAR_DATA;
END_VAR
VAR_INPUT
	IN_REAL1 : REAL;
	IN_REAL2 : REAL;
	IN_DINT1 : DINT;
	IN_DINT2 : DINT;
	IN_UDINT1 : UDINT;
	IN_UDINT2 : UDINT;
	IN_DWORD1 : DWORD;
	IN_DWORD2 : DWORD;
END_VAR
VAR_OUTPUT
	OUT_REAL1 : REAL;
	OUT_REAL2: REAL;
	OUT_DINT1 : DINT;
	OUT_DINT2 : DINT;
	OUT_UDINT1 : UDINT;
	OUT_UDINT2 : UDINT;
	OUT_DWORD1 : DWORD;
	OUT_DWORD2 : DWORD;
	ID : BYTE;
END_VAR
VAR
	init : BOOL;
	i : INT;
	i2 : INT;
	index : INT;
	index2 : INT;
	ra : ARRAY[1..8] OF DWORD;
END_VAR

(*
version 1.0		15. may. 2011
programmer		ks
tested by			ks

NET_VAR_X8 überträgt bidirektional 2x REAL,2x DINT,2x UDINT,2x DWORD vom Master zum Client
*)
IF NOT init THEN
	init := TRUE;
	X.ID_MAX := X.ID_MAX + USINT#1;
	ID := USINT_TO_BYTE(X.ID_MAX);
END_IF;

IF X.STATE > BYTE#0 AND X.ERROR_ID = BYTE#0 THEN
	index := X.index; (* PCWORX Workaround *)
	IF INT_TO_UINT(index + 34) > X.BUF_SIZE THEN  (* ID (1) + TYPE (1) + 8 x DWORD (4) *)
		X.ERROR_ID := ID;
	ELSE
		IF X.STATE = BYTE#1 THEN (* Daten schreiben *)
			ra[1] := REAL_TO_DW(X:=IN_REAL1);
			ra[2] := REAL_TO_DW(X:=IN_REAL2);
			ra[3] := DINT_TO_DWORD(IN_DINT1);
			ra[4] := DINT_TO_DWORD(IN_DINT2);
			ra[5] := UDINT_TO_DWORD(IN_UDINT1);
			ra[6] := UDINT_TO_DWORD(IN_UDINT2);
			ra[7] := IN_DWORD1;
			ra[8] := IN_DWORD2;
			X.S_BUF.BUFFER[index] := ID; (* ID *)
			index := index + 1;
			X.S_BUF.BUFFER[index] := BYTE#21; (* TYPE X8 *)
			index := index + 1;
			FOR i2 := 1 TO 8 DO;
				FOR i := 1 TO 4 DO;
					X.S_BUF.BUFFER[index] := DWORD_TO_BYTE(ra[i2]);
					ra[i2] := ROR(ra[i2],8);
					index := index + 1;
				END_FOR;
			END_FOR;

		ELSIF X.STATE = BYTE#2 THEN (* Daten lesen *)
			index2 := index + 1; (* PCWORX Workaround *)
			IF X.R_BUF.BUFFER[index] <> ID OR X.R_BUF.BUFFER[index2] <> BYTE#21 THEN (* TYPE X8 *)
				X.ERROR_ID := ID;
			ELSE
				index := index + 2;
				FOR i2 := 1 TO 8 DO;
					ra[i2] := DWORD#0;
					FOR i := 1 TO 4 DO;
						ra[i2] := ra[i2] OR BYTE_TO_DWORD(X.R_BUF.BUFFER[index]);
						ra[i2] := ROR(ra[i2],8);
						index := index + 1;
					END_FOR;
				END_FOR;
				OUT_REAL1 := DW_TO_REAL(X:=ra[1]);
				OUT_REAL2 := DW_TO_REAL(X:=ra[2]);
				OUT_DINT1 := DWORD_TO_DINT(ra[3]);
				OUT_DINT2 := DWORD_TO_DINT(ra[4]);
				OUT_UDINT1 := DWORD_TO_UDINT(ra[5]);
				OUT_UDINT2 := DWORD_TO_UDINT(ra[6]);
				OUT_DWORD1 := ra[7];
				OUT_DWORD2 := ra[8];
			END_IF;
		END_IF;
		X.index := index;
	END_IF;
END_IF;

(* revision history
ks	15.may. 2011	rev 1.0
	original version

*)
END_FUNCTION_BLOCK
