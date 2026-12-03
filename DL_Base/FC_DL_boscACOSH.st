(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscACOSH
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU ACOSH ｜ License MIT
 *                         来源文件：oscatBasic/ACOSH.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION ACOSH
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=39*)
    ACOSH := LN(SQRT(X * X - 1.0) + X);

    (* revision history
    hm		12 jan 2007	rev 1.0
    	original version

    hm		2. dec 2007	rev 1.1
    	changed code for better performance

    hm	16. mar. 2007		rev 1.2
    	changed sequence of calculations to improve performance

    hm	10. mar. 2009		rev 1.3
    	real constants updated to new systax using dot

    *)

END_FUNCTION
