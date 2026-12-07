(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscHTMLDECODE
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU HTML_DECODE ｜ License MIT
 *                         来源文件：oscatNetw/HTML_DECODE.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION HTML_DECODE
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=75*)
    HTML_DECODE := IN;

    (* docode characters encoded by character position *)
    pos := FIND(HTML_DECODE, '&');
    WHILE pos > 0 DO
    	tmp := MID(HTML_DECODE, 2, pos + 1);
    	IF tmp = '#x' OR tmp = '#X' THEN
    		(* hexadecimal representation found *)
    		tmp := MID(HTML_DECODE, 10, pos + 3);
    		end := FIND(tmp, ';');
    		code := CHR_TO_STRING(DWORD_TO_BYTE(HEX_TO_DWORD(LEFT(tmp, end - 1))));
    		HTML_DECODE := REPLACE(HTML_DECODE, code, end + 3, pos);
    	ELSIF LEFT(tmp,1) = '#' THEN
    		tmp := MID(HTML_DECODE, 10, pos + 2);
    		end := FIND(tmp, ';');
    		code := CHR_TO_STRING(INT_TO_BYTE(STRING_TO_INT(LEFT(tmp, end - 1))));
    		HTML_DECODE := REPLACE(HTML_DECODE, code, end + 2, pos);
    	ELSE
    		(* replace all named characters *)
    		tmp := MID(HTML_DECODE, 10, pos + 1);
    		end := FIND(tmp, ';');
    		code := CHR_TO_STRING(CHARCODE(LEFT(tmp, end - 1)));
    		HTML_DECODE := REPLACE(HTML_DECODE, code, end + 1, pos);
    	END_IF
    	(* search for next occurence of encoded characters *)
    	pos := FINDP(HTML_DECODE, '&', pos + 1);
    END_WHILE



    (* revision history
    hm	3. mai. 2008	rev 1.0
    	original version

    hm	16. jun. 2008	rev 1.1
    	changed nested call of replace for better compatibility

    hm	17. dec. 2008	rev 1.2
    	changed function CHR to CHR_TO_STRING

    hm	10. may. 2010	rev 1.3
    	stringlength 250

    *)

END_FUNCTION
