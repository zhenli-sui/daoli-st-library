(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscTRIM
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU TRIM ｜ License MIT
 *                         来源文件：oscatBasic/TRIM.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION TRIM
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=181*)
    RETVAL := STR;
    REPEAT
    	pos := FIND(RETVAL,' ');
    	IF pos > 0 THEN RETVAL := REPLACE(RETVAL,'',1,pos); END_IF
    UNTIL pos = 0	END_REPEAT
    TRIM := TRUE;

    (* revision histroy
    hm	6.10.2006		rev 1.0
    	original release

    hm	20. mar. 2008	rev 1.1
    	avoid to call replace with pos = 0 because some systems will produce an error

    hm	29. mar. 2008	rev 1.2
    	changed STRING to STRING(STRING_LENGTH)
    *)

END_FUNCTION
