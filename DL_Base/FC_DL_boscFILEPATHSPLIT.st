(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFILEPATHSPLIT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU FILE_PATH_SPLIT ｜ License MIT
 *                         来源文件：oscatNetw/FILE_PATH_SPLIT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FILE_PATH_SPLIT
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=153*)
    X.DRIVE := '';
    X.DIRECTORY := '';
    X.FILENAME := '';
    c := LEN(FILENAME);
    IF c = 0 THEN
    	FILE_PATH_SPLIT := FALSE;
    	RETURN;
    END_IF

    FOR b := 1 TO c DO
    	d := MID(FILENAME, 1, b);
    	IF d = ':' THEN
    		p1 := b;
    	ELSIF d = '/' OR d = '\' THEN
    		p2 := b;
    	END_IF
    END_FOR

    IF p1 = 2 THEN
    	X.DRIVE := LEFT(FILENAME,p1);
    END_IF

    IF p2 > 0 AND p2 > p1 THEN
    	X.DIRECTORY := MID(FILENAME,p2 - p1,p1+1); (* len , pos *)
    END_IF

    X.FILENAME := RIGHT(FILENAME,c - MAX (p1,p2));
    FILE_PATH_SPLIT := TRUE;

    (* revision history
    ks	01. jan. 2011	rev 1.0
    	original version
    *)

END_FUNCTION
