(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscHTMLENCODE
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU HTML_ENCODE ｜ License MIT
 *                         来源文件：oscatNetw/HTML_ENCODE.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION HTML_ENCODE
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=76*)
    pt_in  := ADR(IN);
    pt_out := ADR(HTML_ENCODE);

    (* scan the input string and convert unallowed characters *)
    pos_in := 1;
    stop := LEN(IN);
    FOR pos_out := 1 TO 250 DO
    	IF pos_in > stop THEN EXIT; END_IF
    	B := pt_in[pos_in];
    	CASE BYTE_TO_INT(B) OF
    		34: (* " detected *)
    			IF pos_out > STRING_LENGTH - 6 THEN EXIT; END_IF
    			pt_out[pos_out] := 38;
    			pos_out := pos_out + 1;
    			pt_out[pos_out] := 113;
    			pos_out := pos_out + 1;
    			pt_out[pos_out] := 117;
    			pos_out := pos_out + 1;
    			pt_out[pos_out] := 111;
    			pos_out := pos_out + 1;
    			pt_out[pos_out] := 116;
    			pos_out := pos_out + 1;
    			pt_out[pos_out] := 59;
    		38: (* & detected *)
    			IF pos_out > STRING_LENGTH - 5 THEN EXIT; END_IF
    			pt_out[pos_out] := 38;
    			pos_out := pos_out + 1;
    			pt_out[pos_out] := 97;
    			pos_out := pos_out + 1;
    			pt_out[pos_out] := 109;
    			pos_out := pos_out + 1;
    			pt_out[pos_out] := 112;
    			pos_out := pos_out + 1;
    			pt_out[pos_out] := 59;
    		60: (* < detected *)
    			IF pos_out > STRING_LENGTH - 4 THEN EXIT; END_IF
    			pt_out[pos_out] := 38;
    			pos_out := pos_out + 1;
    			pt_out[pos_out] := 108;
    			pos_out := pos_out + 1;
    			pt_out[pos_out] := 116;
    			pos_out := pos_out + 1;
    			pt_out[pos_out] := 59;
    		62: (* > detected *)
    			IF pos_out > STRING_LENGTH - 4 THEN EXIT; END_IF
    			pt_out[pos_out] := 38;
    			pos_out := pos_out + 1;
    			pt_out[pos_out] := 103;
    			pos_out := pos_out + 1;
    			pt_out[pos_out] := 116;
    			pos_out := pos_out + 1;
    			pt_out[pos_out] := 59;
    	ELSE
    		IF M AND B > 127 THEN
    			tmp := CHARNAME(B);
    			(* exit if output string has not enough space *)
    			IF pos_out + LEN(tmp) + 2 <= 250 THEN
    				pt_out[pos_out] := 38;
    				pos_out := pos_out + 1;
    				FOR i := 1 TO LEN(tmp) DO
    					pt_out[pos_out] := CODE(tmp, i);
    					pos_out := pos_out + 1;
    				END_FOR
    				pt_out[pos_out] := 59;
    			END_IF
    		ELSE
    			pt_out[pos_out] := B;
    		END_IF
    	END_CASE
    	(* increment IN by 1 *)
    	pos_in := pos_in + 1;
    END_FOR

    (* terminate the output string *)
    pt_out[pos_out] := 0;



    (* revision history
    hm		3. mai. 2008	rev 1.0
    	original version

    hm		10. mai. 2008	rev 1.1
    	stringlength 250
    *)

END_FUNCTION
