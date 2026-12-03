(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscSCALEB2
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU SCALE_B2 ｜ License MIT
 *                         来源文件：oscatBasic/SCALE_B2.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION SCALE_B2
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=290*)
    SCALE_B2 := 	(((IN1_MAX - IN1_MIN)* BYTE_TO_USINT(IN1) + (IN2_MAX - IN2_MIN)* BYTE_TO_USINT(IN2)) * 0.003921569 + IN1_MIN + IN2_MIN) * K + O;


    (* revision History
    hm 19.1.2007		rev 1.1
    	changed outputs to real to avoid overflow of integer
    	added offset for better cascading of scale functions
    	changed from FB to function

    hm	6. jan 2008		rev 1.2
    	improved performance

    hm	26. oct. 2008	rev 1.3
    	code optimization

    hm	3. nov. 2008	rev 1.4
    	used wrong factor in formula

    *)

END_FUNCTION
