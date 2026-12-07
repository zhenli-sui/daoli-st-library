(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscURLTOSTRING
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU URL_TO_STRING ｜ License MIT
 *                         来源文件：oscatNetw/URL_TO_STRING.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION URL_TO_STRING
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=87*)
    (*

    http://hans:geheim@www.example.org:80/demo/example.cgi?land=de&stadt=aa#abschnitt1
    |         |         |                  |                                |   |                                    |                                    |
    |         |         |                 Host                         |   Pfad                            Query                           Anker
    |         |         Passwort                                  Port
    |        Benutzer
    Protokoll

    *)

    (* attach protocol *)
    IF IN.PROTOCOL <> '' THEN URL_TO_STRING := CONCAT(IN.PROTOCOL,'://'); END_IF

    (* attach user and password *)
    IF IN.USER <> '' THEN
    	URL_TO_STRING := CONCAT(URL_TO_STRING, IN.USER);
    	IF IN.PASSWORD <> '' THEN
    		URL_TO_STRING := CONCAT(URL_TO_STRING, ':');
    		URL_TO_STRING := CONCAT(URL_TO_STRING, IN.PASSWORD);
    	END_IF
    	URL_TO_STRING := CONCAT(URL_TO_STRING, '@');
    END_IF

    (* attach domain *)
    URL_TO_STRING := CONCAT(URL_TO_STRING, IN.DOMAIN);

    (* attach Port *)
    IF IN.PORT > 0 THEN
    	URL_TO_STRING := CONCAT(URL_TO_STRING, ':');
    	URL_TO_STRING := CONCAT(URL_TO_STRING, WORD_TO_STRING(IN.PORT));
    END_IF

    (* attach path *)
    URL_TO_STRING := CONCAT(URL_TO_STRING, IN.PATH);

    (* attach query *)
    IF IN.QUERY <> '' THEN
    	URL_TO_STRING := CONCAT(URL_TO_STRING, '?');
    	URL_TO_STRING := CONCAT(URL_TO_STRING, IN.QUERY);
    END_IF

    (* attach anchor *)
    IF IN.ANCHOR <> '' THEN
    	URL_TO_STRING := CONCAT(URL_TO_STRING, '#');
    	URL_TO_STRING := CONCAT(URL_TO_STRING, IN.ANCHOR);
    END_IF

    (* revision history
    hm	18. apr 2008	rev 1.0
    	original version

    ks	10. mai. 2008	rev 1.1
    	stringlength 250
    *)

END_FUNCTION
