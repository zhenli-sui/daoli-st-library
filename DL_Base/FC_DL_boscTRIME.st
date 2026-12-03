(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscTRIME
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU TRIME ｜ License MIT
 *                         来源文件：oscatBasic/TRIME.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION TRIME
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=181*)
    RETVAL := STR;
    (* beginning blanks need to be stripped off *)
    WHILE LEFT(RETVAL,1) = ' ' DO
    	RETVAL := DELETE(RETVAL,1,1);
    END_WHILE

    (* ending blanks need to be stripped off *)
    WHILE RIGHT(RETVAL,1) = ' ' DO
    	RETVAL := DELETE(RETVAL,1,LEN(RETVAL));
    END_WHILE
    TRIME := TRUE;

    (* revision histroy
    hm	28. mar. 2008	rev 1.0
    	original release

    *)

END_FUNCTION
