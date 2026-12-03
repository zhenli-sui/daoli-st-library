(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscCATAN
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU CATAN ｜ License MIT
 *                         来源文件：oscatBasic/CATAN.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION CATAN
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=86*)
    r2 := X.re * X.re;
    den := 1.0 - r2 - X.im * X.im;
    RETVAL.re := 0.5 * ATAN(2.0 * X.re / den);
    num := X.im + 1.0;
    num := r2 + num * num;
    den := X.im - 1.0;
    den := r2 + den * den;
    RETVAL.im := 0.25 * (LN(num)-LN(den));
    CATAN:=TRUE;
    (* revision history
    hm	21. feb 2008	rev 1.0
    	original version


    *)

END_FUNCTION
