(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFILL
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU FILL ｜ License MIT
 *                         来源文件：oscatBasic/FILL.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FILL
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=155*)
    CHR_TO_STRING(C, sx);
    (* limit L to maximum 80 characters the length of a standard string *)
    L := LIMIT(0,L,STRING_LENGTH);
    (* create a string of characters to be connected to str *)
    FOR i := 1 TO 8 DO
    	RETVAL := CONCAT(RETVAL,RETVAL);
    	IF L.7 THEN RETVAL := CONCAT(RETVAL,sx); END_IF
    	L := SHL(L,1);
    END_FOR
    FILL:=TRUE;




    (* revision histroy
    hm	29. mar. 2008	rev 1.0
    	original release

    hm	17. dec. 2008	rev 1.1
    	changed function chr to chr_to_string

    *)

END_FUNCTION
