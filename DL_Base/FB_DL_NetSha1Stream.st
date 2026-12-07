(*==============================================================================
 * 组件名称 (Component)  : FB_DL_NetSha1Stream
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU SHA1_STREAM ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：DWORD_OF_BYTE）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscDwordOfByte : DWORD (* Gate logic *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=225 *)
	VAR_INPUT
		B3 : BYTE;
		B2 : BYTE;
		B1 : BYTE;
		B0 : BYTE;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=225*)
    FC_DL_OscDwordOfByte := SHL(SHL((BYTE_TO_DWORD(B3) * 256) OR BYTE_TO_DWORD(B2),8) OR BYTE_TO_DWORD(B1),8) OR BYTE_TO_DWORD(B0);


    (* revision history
    hm	24. jan 2007	rev 1.0
    	original version

    hm 2. jan 2008	rev 1.1
    	inproved performance

    hm	23. apr. 2008	rev 1.2
    	FC_DL_OscReverse order of inputs to be more logical

    hm	18. jul. 2009	rev 1.3
    	added type conversions for compatibility reasons
    *)
END_FUNCTION

FUNCTION_BLOCK FB_DL_NetSha1Stream (* Convert *)(* http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=84 *)
    VAR_IN_OUT 
        MODE : INT;
        BUF : ARRAY[0..63] OF BYTE;
        SHA1 : ARRAY[0..19] OF BYTE;
        SIZE : UDINT;
    END_VAR
    VAR_OUTPUT 
        POS : UDINT;
    END_VAR
    VAR 
        hash : ARRAY[0..4] OF DWORD;
        end : UDINT;
        block : UDINT;
        pad_1 : BOOL;
        w : ARRAY[0..79] OF DWORD;
        n : INT;
        n1 : INT;
        a : DWORD;
        b : DWORD;
        c : DWORD;
        d : DWORD;
        e : DWORD;
        f : DWORD;
        k : DWORD;
        x : DWORD;
        z : INT;
    END_VAR
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=84*)
    CASE MODE OF

    1:	(* Initialisierung der hash-Werte *)
    	hash[0] := DWORD#16#67452301;
    	hash[1] := DWORD#16#EFCDAB89;
    	hash[2] := DWORD#16#98BADCFE;
    	hash[3] := DWORD#16#10325476;
    	hash[4] := DWORD#16#C3D2E1F0;

    	(* Buffer initialisieren *)
    	FOR n := 16 TO 79 DO
       		w[n] := DWORD#0;
    	END_FOR

    	block := (SIZE / 64) + BOOL_TO_UDINT((UDINT_TO_BYTE(SIZE) AND 16#3F) > 55);	(* benötigte Blocks errechnen *)

    	pad_1 := FALSE;
    	POS := 0;
    	end := SIZE;
    	SIZE := MIN(64,end);
    	MODE := 2;

    2:	FOR n := UDINT_TO_INT(SIZE) TO 63 DO (* Fuell-Bytes anhängen *)
    		BUF[n] := 0;
    	END_FOR

    	IF SIZE < 64 AND NOT pad_1 THEN
    		BUF[SIZE] := 2#1000_0000;
    		pad_1 := TRUE;
    	END_IF

    	POS := POS + SIZE;
    	SIZE := MIN(64,end - POS);

    	n := 0;	(* Byte-Array in DWORD-Array umkopieren *)
    	FOR n1 := 0 TO 15 DO
    		w[n1] := FC_DL_OscDwordOfByte(BUF[n],BUF[n+1],BUF[n+2],BUF[n+3]);
    		n := n + 4;
    	END_FOR

    	IF block = 0 THEN (* am Ende des letzten Blocks die Datenlänge eintragen *)
    		w[15] := (UDINT_TO_DWORD(end) * 8); (* Anzahl Datenbits eintragen *)
    		MODE := 3;
    	ELSE
    		block := block - 1;
    	END_IF

    	FOR n := 16 TO 79 DO (* erweitern der 16 32-bit-Worte auf 80 32-bit-Worte *)
    		w[n] := ROL(w[n-3] XOR w[n-8] XOR w[n-14] XOR w[n-16],1);
    	END_FOR

    	a := hash[0];
    	b := hash[1];
    	c := hash[2];
    	d := hash[3];
    	e := hash[4];

    	FOR n := 0 TO 79 DO
    		IF n <= 19 THEN
    			f := (b AND c) OR (NOT(b) AND d);
    			k := DWORD#16#5A827999;
    		ELSIF n <= 39 THEN
    			f := b XOR c XOR d;
    			k := DWORD#16#6ED9EBA1;
    		ELSIF n <= 59 THEN
    			f := (b AND c) OR (b AND d) OR (c AND d);
    			k := DWORD#16#8F1BBCDC;
    		ELSE
    			f := b XOR c XOR d;
    			k := DWORD#16#CA62C1D6;
    		END_IF

    		x := ROL(a,5) + f + e + k + w[n];
    		e := d;
    		d := c;
    		c := ROL(b,30);
    		b := a;
    		a := x;
    	END_FOR

    	(* aktuelle hash-Werte zum letzten Wert addieren *)
    	hash[0] := hash[0] + a;
    	hash[1] := hash[1] + b;
    	hash[2] := hash[2] + c;
    	hash[3] := hash[3] + d;
    	hash[4] := hash[4] + e;

    END_CASE

    IF MODE = 3 THEN
    	z := 0;
    	FOR n := 0 TO 4 DO (* konvertiere DWORD auf BYTE-Array *)
    		FOR n1 := 0 TO 3 DO
    			hash[n] := ROL(hash[n],8);
    			SHA1[z] := DWORD_TO_BYTE(hash[n]);
    			z := z + 1;
    		END_FOR
    	END_FOR
    END_IF

    (* revision history

    ks	6. dec. 2009 rev 1.0
    	original version

    *)
END_FUNCTION_BLOCK
