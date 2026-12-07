(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscTANH
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU TANH ｜ License MIT
 *                         来源文件：oscatBasic/TANH.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION TANH
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=69*)
    IF X > 20.0 THEN
    	TANH := 1.0;
    ELSIF X < -20.0 THEN
    	TANH := -1.0;
    ELSE
    	TANH := 1.0 - 2.0 / (EXP(2.0 * X) + 1.0);
    END_IF


    (* revision hisdtory
    hm		12.1.2007		rev 1.0
    	original version

    hm		1.12.2007		rev 1.1
    	changed code to improve performance

    hm		10. mar 2008	rev 1.2
    	corrected an error in formula
    	extended range of valid inputs to +/- INV

    hm 10. mar. 2009	rev 1.3
    	real constants updated to new systax using dot																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																											

    *)

END_FUNCTION
