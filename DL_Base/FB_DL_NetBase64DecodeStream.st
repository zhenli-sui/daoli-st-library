(*==============================================================================
 * 组件名称 (Component)  : FB_DL_NetBase64DecodeStream
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatNetw.BASE64_DECODE_STREAM ｜ 原 POU BASE64_DECODE_STREAM ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_NetBase64DecodeStream (* Convert *)(* http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=73 *)
    VAR_IN_OUT 
        BUF1 : ARRAY[0..63] OF BYTE;
        BUF2 : ARRAY[0..47] OF BYTE;
    END_VAR
    VAR_INPUT 
        SIZE1 : INT;
    END_VAR
    VAR_OUTPUT 
        SIZE2 : INT;
    END_VAR
    VAR 
        a : INT;
        b : WORD;
        o : INT;
        off : INT;
        i1 : INT;
        i2 : INT;
        c : INT;
    END_VAR
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=73*)
    IF SIZE1 <= 0 THEN SIZE2 := 0; RETURN; END_IF
    c := SIZE1 - 1;
    i2 := 0;
    a := 0;
    b := 0;
    FOR i1 := 0 TO c DO
    	o := BUF1[i1];
    	IF o = 61  (* = *) THEN	EXIT;
    	ELSIF o > 96 (* a-z *) THEN off := 71;
    	ELSIF o > 64 (* a-Z *) THEN off := 65;
    	ELSIF o > 47 (* 0-9 *) THEN off := -4;
    	ELSIF o = 43 (* + *) THEN off := -19;
    	ELSIF o = 47 (* / *) THEN off := -16;
    	END_IF
    	b := SHL(b,6) OR INT_TO_BYTE(o - off);
    	a := a + 6;
    	IF a >= 8 THEN
    		a := a - 8;
    		BUF2[i2] := WORD_TO_BYTE(SHR(b,a));
    		i2 := i2 + 1;
    		b := b AND NOT SHL(WORD#16#FFFF,a);
    	END_IF
    END_FOR
    SIZE2 := i2;

    (* revision history

    ks	6. dec. 2009 rev 1.0
    	original version

    *)
END_FUNCTION_BLOCK
