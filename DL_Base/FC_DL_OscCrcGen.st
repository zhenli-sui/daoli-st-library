(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscCrcGen
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU CRC_GEN ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（2 个：REFLECT, REVERSE）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscReflect : DWORD (* Gate logic *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=232 *)
	VAR_INPUT
		D : DWORD;
		L : INT;
	END_VAR
	VAR
		i : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=232*)
    FC_DL_OscReflect := 0;
    FOR i := 1 TO L DO
    	FC_DL_OscReflect := (FC_DL_OscReflect * 2) OR BOOL_TO_DWORD(D.0);
    	D := (D / 2);
    END_FOR
    FC_DL_OscReflect := FC_DL_OscReflect OR SHL(D, L);

    (* revision history
    hm	 16. jan 2011
    	new module

    *)
END_FUNCTION

FUNCTION FC_DL_OscReverse : BYTE (* Gate logic *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=232 *)
	VAR_INPUT
		IN : BYTE;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=232*)
    (* new FC_DL_OscCode donated by rebler wolfgang *)
    FC_DL_OscReverse := ROR(IN,1) AND 2#10001000 OR ROL(IN,1) AND 2#00010001 OR ROR(IN,3) AND 2#01000100 OR ROL(IN,3) AND 2#00100010;

    (* old FC_DL_OscCode
    FC_DL_OscReverse := (IN * 128) OR (IN / 128) OR (ROR(IN,3) AND 2#01000100) OR (ROL(IN,3) AND 2#00100010)
    	OR ((IN * 2) AND 2#00010000) OR ((IN / 2) AND 2#00001000);
    *)

    (* revision history
    hm		9.oct 2007		rev 1.0
    	original version

    hm		18. feb 2008	rev 1.1
    	improved performance

    RW    3. feb. 2021  	rev 1.2
    	improved performance
    *)
END_FUNCTION

FUNCTION FC_DL_OscCrcGen : DWORD (* Others *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=219 *)
	VAR_INPUT
		PT : REFERENCE TO ARRAY[0..32000] OF BYTE;
		SIZE : INT;
		PL : INT;
		PN : DWORD;
		INIT : DWORD;
		REV_IN : BOOL;
		REV_OUT : BOOL;
		XOR_OUT : DWORD;
	END_VAR
	VAR
		pos : INT;
		shift : INT;
		dx : BYTE;
		bits : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=219*)
    (* align polygon *)
    shift := 32 - PL;
    PN := SHL(PN, shift);

    (* load first 4 bytes into register minimum message SIZE is 4 bytes
    	for smaller messages FC_DL_OscFill with 0#s at the beginning*)
    FOR pos := 0 TO 3 DO
    	IF REV_IN THEN FC_DL_OscCrcGen := (FC_DL_OscCrcGen * 256) OR FC_DL_OscReverse(PT[pos]); ELSE FC_DL_OscCrcGen := (FC_DL_OscCrcGen * 256) OR PT[pos]; END_IF
    END_FOR
    pos := 4;

    (* xor with INIT value *)
    FC_DL_OscCrcGen := FC_DL_OscCrcGen XOR SHL(INIT, shift);

    (* calculate CRC for each byte *)
    WHILE pos < SIZE DO
    	IF REV_IN THEN dx := FC_DL_OscReverse(PT[pos]); ELSE dx := PT[pos]; END_IF
    	pos := pos + 1;
    	(* crc calculation for one byte *)
    	FOR bits := 0 TO 7 DO
    		IF FC_DL_OscCrcGen.31 THEN
    			FC_DL_OscCrcGen := ((FC_DL_OscCrcGen * 2) OR BOOL_TO_DWORD(dx.7)) XOR PN;
    		ELSE
    			FC_DL_OscCrcGen := (FC_DL_OscCrcGen * 2) OR BOOL_TO_DWORD(dx.7);
    		END_IF
    		dx := (dx * 2);
    	END_FOR
    END_WHILE

    (* all bytes are processed, need to finish the registers 32 bits *)
    FOR bits := 0 TO 31 DO
    	IF FC_DL_OscCrcGen.31 THEN
    		FC_DL_OscCrcGen := ((FC_DL_OscCrcGen * 2) ) XOR PN;
    	ELSE
    		FC_DL_OscCrcGen := (FC_DL_OscCrcGen * 2);
    	END_IF
    END_FOR

    (* final XOR *)
    FC_DL_OscCrcGen := SHR(FC_DL_OscCrcGen, shift) XOR XOR_OUT;

    (* FC_DL_OscReverse the crc_out put if necessary *)
    IF REV_OUT THEN FC_DL_OscCrcGen := FC_DL_OscReflect(FC_DL_OscCrcGen, PL); END_IF

    (* suggested optimization by deninis klopke
    die betreffs genannte Funktion kann folgendermaßen optimiert werden:
    In Zeilen 33 und 35 des Implementierungsteils kann jeweils der Teil „OR BOOL_TO_DWORD(dx.7)“ entfallen, da nach 8maligem Linksshift von „dx“ in Zeile 26 der Wert von dx = BYTE#0 ist. Eine weitere Veroderung mit diesem Wert hat keine Auswirkungen auf das Ergebnis mehr.
    *)

    (* typical crc polynoms

    CRC-4-ITU 			x4 + x + 1 					(ITU G.704, p. 12) 	0x3 or 0xC (0x9)
    CRC-5-ITU 			x5 + x4 + x2 + 1 			(ITU G.704, p. 9) 	0x15 or 0x15 (0x0B) Bluetooth
    CRC-5-USB 			x5 + x2 + 1 				(use: USB token packets) 	0x05 or 0x14 (0x9)
    CRC-6-ITU 			x6 + x + 1 					(ITU G.704, p. 3) 	0x03 or 0x30 (0x21)
    CRC-7 				x7 + x3 + 1 				(use: telecom systems, MMC) 	0x09 or 0x48 (0x11)
    CRC-8-ATM 			x8 + x2 + x + 1 				(use: ATM HEC) 	0x07 or 0xE0 (0xC1)
    CRC-8-CCITT 		x8 + x7 + x3 + x2 + 1 		(use: 1-Wire bus) 	0x8D or 0xB1 (0x63)
    CRC-8-Dallas/Maxim 	x8 + x5 + x4 + 1 			(use: 1-Wire bus) 	0x31 or 0x8C (0x19)
    CRC-8 				x8 + x7 + x6 + x4 + x2 + 1 	0xD5 or 0xAB (0x57)
    CRC-8-SAE J1850 	x8 + x4 + x3 + x2 + 1 		0x1D or 0xB8
    CRC-10 				x10 + x9 + x5 + x4 + x + 1 	0x233 or 0x331 (0x263)
    CRC-12 				x12 + x11 + x3 + x2 + x + 1 (use: telecom systems) 	0x80F or 0xF01 (0xE03)
    CRC-15-CAN 			x15 + x14 + x10 + x8 + x7 + x4 + x3 + 1 	0x4599 or 0x4CD1 (0x19A3)
    CRC-16-Fletcher 	Not a CRC; see Fletcher's checksum 	Used in Adler-32 A & B CRCs
    CRC-16-CCITT 	x16 + x12 + x5 + 1 (XMODEM,X.25, V.41, Bluetooth, PPP, IrDA; known as "CRC-CCITT") 	0x1021 or 0x8408 (0x0811)
    CRC-16-IBM 	x16 + x15 + x2 + 1 (USB, many others; also known as "CRC-16") 	0x8005 or 0xA001 (0x4003)
    CRC-24-Radix-64 	x24 + x23 + x18 + x17 + x14 + x11 + x10 + x7 + x6 + x5 + x4 + x3 + x + 1 	0x864CFB or 0xDF3261 (0xBE64C3)
    CRC-32-Adler 	Not a CRC; see Adler-32 	See Adler-32
    CRC-32-MPEG2 	x32 + x26 + x23 + x22 + x16 + x12 + x11 + x10 + x8 + x7 + x5 + x4 + x2 + x + 1 	0x04C11DB7 or 0xEDB88320 (0xDB710641) Also used in IEEE 802.3
    CRC-32-IEEE 802.3 	x32 + x26 + x23 + x22 + x16 + x12 + x11 + x10 + x8 + x7 + x5 + x4 + x2 + x + 1 (V.42) 	0x04C11DB7 or 0xEDB88320 (0xDB710641)
    CRC-32C (Castagnoli) 	x32 + x28 + x27 + x26 + x25 + x23 + x22 + x20 + x19 + x18 + x14 + x13 + x11 + x10 + x9 + x8 + x6 + 1 	0x1EDC6F41 or 0x82F63B78 (0x05EC76F1)
    CRC-64-ISO 	x64 + x4 + x3 + x + 1 (use: ISO 3309) 	0x000000000000001B or 0xD800000000000000 (0xB000000000000001)
    CRC-64-ECMA-182 	x64 + x62 + x57 + x55 + x54 + x53 + x52 + x47 + x46 + x45 + x40 + x39 + x38 + x37 + x35 + x33 + x32 + x31 + x29 + x27 + x24 + x23 + x22 + x21 + x19 + x17 + x13 + x12 + x10 + x9 + x7 + x4 + x + 1
    (as described in ECMA-182 p.63) 	0x42F0E1EBA9EA3693 or 0xC96C5795D7870F42 (0x92D8AF2BAF0E1E85)
    *)



    (* revision history

    hm	9.6.2007		rev 1.0		
    	original version 

    hm	11.9.2007		rev 1.1
    	deleted unused variable i

    hm	9. oct 2007 	rev 1.2
    	added INIT FC_DL_OscCode for crc and XOR_OUT
    	added refelct in and reflect_out (REV_IN und REV_OUT)

    hm	2. jan 2008	rev 1.3
    	small changes for performance improvements

    hm	16. mar. 2008	rev 1.4
    	changed type of input SIZE to uint

    hm	10. mar. 2009	rev 1.5
    	removed nested comments

    hm	16. jan. 2011	rev 2.0
    	new version

    dk 3. feb 2021		rev 2.1
    	improved FC_DL_OscCode by dennis koepke

    *)
END_FUNCTION
