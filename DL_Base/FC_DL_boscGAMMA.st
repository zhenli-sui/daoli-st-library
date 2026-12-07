(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscGAMMA
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU GAMMA ｜ License MIT
 *                         来源文件：oscatBasic/GAMMA.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION GAMMA
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=52*)
    IF X > 0.0 THEN
    	GAMMA := SQRT(cPI2 / X) * EXPT(ce_INV * (X + 1.0 / (12.0 * X - 0.1 / X)), X);
    END_IF


    (* the stirling formula is not very accurate for small values of X
    IF X >=0 THEN GAMMA := SQRT(cPI2 * X) * EXPT(X / ce, X); END_IF
    *)





    (* revision history
    hm	10.12.2007	rev 1.0
    	original version

    hm	18. oct. 2008	rev 1.1
    	using math constants

    hm	26. oct. 2008	rev 1.2
    	using new formula with better accuracy

    hm	10. mar. 2009	rev 1.3
    	real constants updated to new systax using dot

    *)

END_FUNCTION
