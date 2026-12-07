(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscSTRINGTOURL
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU STRING_TO_URL ｜ License MIT
 *                         来源文件：oscatNetw/STRING_TO_URL.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION STRING_TO_URL
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=86*)
    (*

    http://hans:geheim@www.example.org:80/demo/example.cgi?land=de&stadt=aa#abschnitt1
    |       |      |         |         |   |                   |               |
    |       |      |         Host      |   Pfad                Query           Anker
    |       |      Passwort            Port
    |       Benutzer
    Protokoll

    *)

    (* check if string is empty and return empty url *)
    IF STR = '' THEN RETURN; END_IF

    (* extract the protocol *)
    (* first we check if the optional protocol is specified ending with a :// *)
    pos := FIND(STR, '://');
    IF pos > 0 THEN
    	(* store protocol and restore the rest of url in temp *)
    	STRING_TO_URL.PROTOCOL := LEFT(STR, pos - 1);
    	x := RIGHT(STR, LEN(STR) - pos - 2);
    ELSE
    	x := STR;
    	STRING_TO_URL.PROTOCOL := DEFAULT_PROTOCOL;
    END_IF

    (* extract user and password if present ending with a @ *)
    pos := FINDB(STR1:=x,STR2:='@'); (* Find last @ *)

    IF pos > 0 THEN
    	(* extract user *)
    	pos2 := FIND(x,':')+1;
    	IF pos2 > 1 AND pos2 <= pos THEN
    		STRING_TO_URL.USER := LEFT(x,pos2 - 2);
    		STRING_TO_URL.PASSWORD := MID(x, pos - pos2, pos2);
    	ELSE
    		STRING_TO_URL.USER := LEFT(x, pos - 2);
    		STRING_TO_URL.PASSWORD := '';
    	END_IF
    	x := RIGHT(x, LEN(x) - pos);
    ELSE
    	STRING_TO_URL.USER := '';
    	STRING_TO_URL.PASSWORD := '';
    END_IF

    (* extract anchor *)
    pos := FIND(x, '#');
    IF pos > 0 THEN
    	STRING_TO_URL.ANCHOR := RIGHT(x, LEN(x) - pos);
    	x := LEFT(x, pos - 1);
    ELSE
    	STRING_TO_URL.ANCHOR := '';
    END_IF

    (* extract query  *)
    pos := FIND(x, '?');
    IF pos > 0 THEN
    	STRING_TO_URL.QUERY := RIGHT(x, LEN(x) - pos);
    	x := LEFT(x, pos - 1);
    ELSE
    	STRING_TO_URL.QUERY := '';
    END_IF

    (* extract path  *)
    pos := FIND(x, '/');
    IF pos > 0 THEN
    	STRING_TO_URL.PATH := RIGHT(x, LEN(x) - pos + 1);
    	x := LEFT(x, pos - 1);
    ELSE
    	STRING_TO_URL.PATH := DEFAULT_PATH;
    END_IF

    (* extract port and leave domain *)
    pos := FIND(x, ':');
    IF pos > 0 THEN
    	STRING_TO_URL.PORT := STRING_TO_WORD(RIGHT(x, LEN(x) - pos));
    	STRING_TO_URL.DOMAIN := LEFT(x, pos - 1);
    ELSE
    	STRING_TO_URL.PORT := 0;
    	STRING_TO_URL.DOMAIN := x;
    END_IF

    (* revision history
    hm		18. apr 2008	rev 1.0
    	original version

    ks		20. dec. 2010	rev 1.1
    	stringlength 250 , var x

    ks		27. oct. 2012	rev 1.2
    	var_temp zu var geändert

    ks		04. mar. 2016	rev 1.3
    	@ zeichen wird nun von rechts nach links gesucht
    	ermöglicht username und password mit @ zeichen
    *)

END_FUNCTION
