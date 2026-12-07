(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscLEAPYEAR
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU LEAP_YEAR ｜ License MIT
 *                         来源文件：oscatBasic/LEAP_YEAR.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION LEAP_YEAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=127*)
    LEAP_YEAR := SHL(YR,14) = 0;

    (* this code was used prior to rev 1.1

    IF YR MOD 400 = 0 THEN LEAP_YEAR := TRUE;
    ELSIF YR MOD 100 = 0 THEN LEAP_YEAR := FALSE;
    ELSIF YR MOD 4 =0 THEN LEAP_YEAR := TRUE;
    ELSE LEAP_YEAR := FALSE;
    END_IF

    *)

    (* change history

    hm 	2.10.2006		rev 1.1
    	the function now works for any year from 1970 up to 2100

    hm	1. oct 2007		rev 1.2
    	chaged code for higher performance
    *)

END_FUNCTION
