(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Osc2MD5STREAM
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU MD5_STREAM ｜ License OSCAT-Custom
 *                         来源文件：NETWORK/MD5_STREAM.st
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 0 个（已改名）；依赖件：-
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
FUNCTION_BLOCK FB_DL_Osc2MD5STREAM

(*Group:Default*)

VAR_IN_OUT
	MODE :	INT;
	BUF :	oscat_aB0_63;
	MD5 :	oscat_aB0_15;
	SIZE :	UDINT;
END_VAR

VAR_OUTPUT
	POS :	UDINT;
END_VAR

VAR
	hash :	oscat_aDW0_3;
	a :	DWORD;
	b :	DWORD;
	c :	DWORD;
	d :	DWORD;
	end :	UDINT;
	block :	UDINT;
	x :	oscat_aDW0_15;
	pad_1 :	BOOL;
	n :	INT;
	n1 :	INT;
	n2 :	INT;
	n3 :	INT;
	n4 :	INT;
END_VAR

(*@KEY@: WORKSHEET
NAME: FB_DL_Osc2MD5STREAM
IEC_LANGUAGE: ST
*)

CASE MODE OF

1:	(* Initialisierung der Hash-Werte *)
	hash[0] := DWORD#16#67452301;
	hash[1] := DWORD#16#EFCDAB89;
	hash[2] := DWORD#16#98BADCFE;
	hash[3] := DWORD#16#10325476;

	block := DWORD_TO_UDINT(SHR_DWORD(UDINT_TO_DWORD(SIZE),6)) + BOOL_TO_UDINT((UDINT_TO_BYTE(SIZE) AND BYTE#16#3F) > BYTE#55);	(* bentigte Blocks errechnen *)
	pad_1 := FALSE;
	POS := UDINT#0;
	End := SIZE;
	SIZE := MIN(UDINT#64,end);
	MODE := 2;

2:	(* Fuell-Bytes anhngen *)
	FOR n := UDINT_TO_INT(SIZE) TO 63 DO
		BUF[n] := BYTE#0;
	END_FOR;

	IF SIZE < UDINT#64 AND NOT pad_1 THEN
		BUF[SIZE] := BYTE#2#1000_0000;
		pad_1 := TRUE;
	END_IF;

	POS := POS + SIZE;
	SIZE := MIN(UDINT#64,End - POS);

	n := 0;	(* Byte-Array in DWORD-Array umkopieren *)
	FOR n4 := 0 TO 15 DO
		n1 := n + 1;
		n2 := n + 2;
		n3 := n + 3;
		x[n4] := DWORD_OF_BYTE(BUF[n3],BUF[n2],BUF[n1],BUF[n]); (* Little Endian Format *)
		n := n + 4;
	END_FOR;

	IF block = UDINT#0 THEN (* am Ende des letzten Blocks die Datenlnge eintragen *)
		x[14] := SHL_DWORD(UDINT_TO_DWORD(End),3); (* Anzahl Datenbits im Little-Endian Format eintragen *)
		MODE := 3;
	ELSE
		block := block - UDINT#1;
	END_IF;

	a := hash[0];
	b := hash[1];
	c := hash[2];
	d := hash[3];

	a := MD5_AUX(1, a, b, c, d, X[00], 07, DWORD#16#D76AA478); (* 01 *)
	d := MD5_AUX(1, d, a, b, c, X[01], 12, DWORD#16#E8C7B756); (* 02 *)
	c := MD5_AUX(1, c, d, a, b, X[02], 17, DWORD#16#242070DB); (* 03 *)
	b := MD5_AUX(1, b, c, d, a, X[03], 22, DWORD#16#C1BDCEEE); (* 04 *)
	a := MD5_AUX(1, a, b, c, d, X[04], 07, DWORD#16#F57C0FAF); (* 05 *)
	d := MD5_AUX(1, d, a, b, c, X[05], 12, DWORD#16#4787C62A); (* 06 *)
	c := MD5_AUX(1, c, d, a, b, X[06], 17, DWORD#16#A8304613); (* 07 *)
	b := MD5_AUX(1, b, c, d, a, X[07], 22, DWORD#16#FD469501); (* 08 *)
	a := MD5_AUX(1, a, b, c, d, X[08], 07, DWORD#16#698098D8); (* 09 *)
	d := MD5_AUX(1, d, a, b, c, X[09], 12, DWORD#16#8B44F7AF); (* 10 *)
	c := MD5_AUX(1, c, d, a, b, X[10], 17, DWORD#16#FFFF5BB1); (* 11 *)
	b := MD5_AUX(1, b, c, d, a, X[11], 22, DWORD#16#895CD7BE); (* 12 *)
	a := MD5_AUX(1, a, b, c, d, X[12], 07, DWORD#16#6B901122); (* 13 *)
	d := MD5_AUX(1, d, a, b, c, X[13], 12, DWORD#16#FD987193); (* 14 *)
	c := MD5_AUX(1, c, d, a, b, X[14], 17, DWORD#16#A679438E); (* 15 *)
	b := MD5_AUX(1, b, c, d, a, X[15], 22, DWORD#16#49B40821); (* 16 *)

	a := MD5_AUX(2, a, b, c, d, X[01], 05, DWORD#16#F61E2562); (* 17 *)
	d := MD5_AUX(2, d, a, b, c, X[06], 09, DWORD#16#C040B340); (* 18 *)
	c := MD5_AUX(2, c, d, a, b, X[11], 14, DWORD#16#265E5A51); (* 19 *)
	b := MD5_AUX(2, b, c, d, a, X[00], 20, DWORD#16#E9B6C7AA); (* 20 *)
	a := MD5_AUX(2, a, b, c, d, X[05], 05, DWORD#16#D62F105D); (* 21 *)
	d := MD5_AUX(2, d, a, b, c, X[10], 09, DWORD#16#02441453); (* 22 *)
	c := MD5_AUX(2, c, d, a, b, X[15], 14, DWORD#16#D8A1E681); (* 23 *)
	b := MD5_AUX(2, b, c, d, a, X[04], 20, DWORD#16#E7D3FBC8); (* 24 *)
	a := MD5_AUX(2, a, b, c, d, X[09], 05, DWORD#16#21E1CDE6); (* 25 *)
	d := MD5_AUX(2, d, a, b, c, X[14], 09, DWORD#16#C33707D6); (* 26 *)
	c := MD5_AUX(2, c, d, a, b, X[03], 14, DWORD#16#F4D50D87); (* 27 *)
	b := MD5_AUX(2, b, c, d, a, X[08], 20, DWORD#16#455A14ED); (* 28 *)
	a := MD5_AUX(2, a, b, c, d, X[13], 05, DWORD#16#A9E3E905); (* 29 *)
	d := MD5_AUX(2, d, a, b, c, X[02], 09, DWORD#16#FCEFA3F8); (* 30 *)
	c := MD5_AUX(2, c, d, a, b, X[07], 14, DWORD#16#676F02D9); (* 31 *)
	b := MD5_AUX(2, b, c, d, a, X[12], 20, DWORD#16#8D2A4C8A); (* 32 *)

	a := MD5_AUX(3, a, b, c, d, X[05], 04, DWORD#16#FFFA3942); (* 33 *)
	d := MD5_AUX(3, d, a, b, c, X[08], 11, DWORD#16#8771F681); (* 34 *)
	c := MD5_AUX(3, c, d, a, b, X[11], 16, DWORD#16#6D9D6122); (* 35 *)
	b := MD5_AUX(3, b, c, d, a, X[14], 23, DWORD#16#FDE5380C); (* 36 *)
	a := MD5_AUX(3, a, b, c, d, X[01], 04, DWORD#16#A4BEEA44); (* 37 *)
	d := MD5_AUX(3, d, a, b, c, X[04], 11, DWORD#16#4BDECFA9); (* 38 *)
	c := MD5_AUX(3, c, d, a, b, X[07], 16, DWORD#16#F6BB4B60); (* 39 *)
	b := MD5_AUX(3, b, c, d, a, X[10], 23, DWORD#16#BEBFBC70); (* 40 *)
	a := MD5_AUX(3, a, b, c, d, X[13], 04, DWORD#16#289B7EC6); (* 41 *)
	d := MD5_AUX(3, d, a, b, c, X[00], 11, DWORD#16#EAA127FA); (* 42 *)
	c := MD5_AUX(3, c, d, a, b, X[03], 16, DWORD#16#D4EF3085); (* 43 *)
	b := MD5_AUX(3, b, c, d, a, X[06], 23, DWORD#16#04881D05); (* 44 *)
	a := MD5_AUX(3, a, b, c, d, X[09], 04, DWORD#16#D9D4D039); (* 45 *)
	d := MD5_AUX(3, d, a, b, c, X[12], 11, DWORD#16#E6DB99E5); (* 46 *)
	c := MD5_AUX(3, c, d, a, b, X[15], 16, DWORD#16#1FA27CF8); (* 47 *)
	b := MD5_AUX(3, b, c, d, a, X[02], 23, DWORD#16#C4AC5665); (* 48 *)

	a := MD5_AUX(4, a, b, c, d, X[00], 06, DWORD#16#F4292244); (* 49 *)
	d := MD5_AUX(4, d, a, b, c, X[07], 10, DWORD#16#432AFF97); (* 50 *)
	c := MD5_AUX(4, c, d, a, b, X[14], 15, DWORD#16#AB9423A7); (* 51 *)
	b := MD5_AUX(4, b, c, d, a, X[05], 21, DWORD#16#FC93A039); (* 52 *)
	a := MD5_AUX(4, a, b, c, d, X[12], 06, DWORD#16#655B59C3); (* 53 *)
	d := MD5_AUX(4, d, a, b, c, X[03], 10, DWORD#16#8F0CCC92); (* 54 *)
	c := MD5_AUX(4, c, d, a, b, X[10], 15, DWORD#16#FFEFF47D); (* 55 *)
	b := MD5_AUX(4, b, c, d, a, X[01], 21, DWORD#16#85845DD1); (* 56 *)
	a := MD5_AUX(4, a, b, c, d, X[08], 06, DWORD#16#6FA87E4F); (* 57 *)
	d := MD5_AUX(4, d, a, b, c, X[15], 10, DWORD#16#FE2CE6E0); (* 58 *)
	c := MD5_AUX(4, c, d, a, b, X[06], 15, DWORD#16#A3014314); (* 59 *)
	b := MD5_AUX(4, b, c, d, a, X[13], 21, DWORD#16#4E0811A1); (* 60 *)
	a := MD5_AUX(4, a, b, c, d, X[04], 06, DWORD#16#F7537E82); (* 61 *)
	d := MD5_AUX(4, d, a, b, c, X[11], 10, DWORD#16#BD3AF235); (* 62 *)
	c := MD5_AUX(4, c, d, a, b, X[02], 15, DWORD#16#2AD7D2BB); (* 63 *)
	b := MD5_AUX(4, b, c, d, a, X[09], 21, DWORD#16#EB86D391); (* 64 *)

	hash[0] := UDINT_TO_DWORD(DWORD_TO_UDINT(hash[0]) + DWORD_TO_UDINT(a));
	hash[1] := UDINT_TO_DWORD(DWORD_TO_UDINT(hash[1]) + DWORD_TO_UDINT(b));
	hash[2] := UDINT_TO_DWORD(DWORD_TO_UDINT(hash[2]) + DWORD_TO_UDINT(c));
	hash[3] := UDINT_TO_DWORD(DWORD_TO_UDINT(hash[3]) + DWORD_TO_UDINT(d));

END_CASE;

IF MODE = 3 THEN
	n2 := 0;
	FOR n := 0 TO 3 DO (* von Little-Endian auf Big-Endian format konvertieren und DWORD auf BYTE-Array *)
		FOR n1 := 0 TO 3 DO
			MD5[n2] := DWORD_TO_BYTE(hash[n]);
			hash[n] := ROR_DWORD(hash[n],8);
			n2 := n2 + 1;
		END_FOR;
	END_FOR;
END_IF;

(* revision history

hm	6. dec. 2009 rev 1.0
	original version

*)

(*@KEY@: END_WORKSHEET *)
END_FUNCTION_BLOCK
