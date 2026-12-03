(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscREPLACEALL
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU REPLACE_ALL ｜ License MIT
 *                         来源文件：oscatBasic/REPLACE_ALL.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION REPLACE_ALL
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=177*)
    RETVAL := STR;
    lx := LEN(SRC);
    lp := LEN(REP);
    pos := FINDP(RETVAL, SRC, 1);
    WHILE pos > 0 DO
    	RETVAL := REPLACE(RETVAL,REP,lx, pos);
    	pos := FINDP(RETVAL, SRC, pos + lp);
    END_WHILE
    REPLACE_ALL := TRUE;
    (* revision histroy
    hm	4. feb. 2008	rev 1.0
    	original release

    hm	29. mar. 2008	rev 1.1
    	changed STRING to STRING(STRING_LENGTH)
    *)

END_FUNCTION
