(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscCATANH
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU CATANH ｜ License MIT
 *                         来源文件：oscatBasic/CATANH.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION CATANH
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=86*)
    i2 := X.im * X.im;
    num := 1.0 + X.re;
    num := i2 + num * num;
    den := 1.0 - X.re;
    den := i2 + den * den;
    RETVAL.re := 0.25 * (LN(num) - LN(den));
    den := 1 - X.re * X.re - i2;
    RETVAL.im := 0.5 * ATAN(2.0 * X.im / den);
    CATANH:=TRUE;
    (* revision history
    hm	21. feb 2008	rev 1.0
    	original version


    *)

END_FUNCTION
