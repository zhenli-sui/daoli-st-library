(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscTRIM1
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU TRIM1 ｜ License MIT
 *                         来源文件：oscatBasic/TRIM1.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION TRIM1
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=181*)
    RETVAL := STR;
    REPEAT
    	pos := FIND(RETVAL,'  ');
    	IF pos > 0 THEN RETVAL := REPLACE(RETVAL,' ',2,pos); END_IF
    UNTIL pos = 0	END_REPEAT
    (* beginning and ending blanks need to be stripped off *)
    IF LEFT(RETVAL,1) = ' ' THEN RETVAL := DELETE(RETVAL,1,1); END_IF
    IF RIGHT(RETVAL,1) = ' ' THEN RETVAL := DELETE(RETVAL,1,LEN(RETVAL)); END_IF
    TRIM1 := TRUE;

    (* revision histroy
    hm	4. feb. 2008    rev 1.0
    	original release

    hm	20. mar. 2008	rev 1.1
    	avoid to call replace with pos = 0 because some systems will produce an error

    hm	29. mar. 2008	rev 1.2
    	changed STRING to STRING(STRING_LENGTH)
    *)

END_FUNCTION
