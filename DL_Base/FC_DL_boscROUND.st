(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscROUND
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU ROUND ｜ License MIT
 *                         来源文件：oscatBasic/ROUND.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION ROUND
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=65*)
    X := cDECADES[LIMIT(0,N,8)];
    ROUND := DINT_TO_REAL(REAL_TO_DINT(IN * X)) / X;



    (* revision history
    hm	1. sep 2006	rev 1.0
    	original version

    hm	2. dec 2007	rev 1.1
    	changed code for better performance

    hm	8. jan 2008	rev 1.2
    	further improvement IN performance

    hm 11. mar. 2008	rev 1.3
    	corrected an error with negative numbers
    	use real_to_dint instead of trunc

    hm	16. mar 2008	rev 1.4
    	added type conversion to avoid warning under codesys 3.0

    hm	25. oct. 2008	rev 1.5
    	new code using global constants decades
    *)

END_FUNCTION
