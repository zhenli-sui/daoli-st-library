(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscSCALEX8
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU SCALE_X8 ｜ License MIT
 *                         来源文件：oscatBasic/SCALE_X8.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION SCALE_X8
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=297*)
    SCALE_X8 := (SEL(IN1,IN1_MIN, IN1_MAX)+ SEL(IN2,IN2_MIN, IN2_MAX)+SEL(IN3,IN3_MIN, IN3_MAX)+ SEL(IN4,IN4_MIN, IN4_MAX)
    				+SEL(IN5,IN5_MIN, IN5_MAX)+ SEL(IN6,IN6_MIN, IN6_MAX)+SEL(IN7,IN7_MIN, IN7_MAX)+ SEL(IN8,IN8_MIN, IN8_MAX)) * K + O;



    (* revision history
    hm	19. jan. 2008	rev 1.0
    	original version

    hm	26. oct. 2008	rev 1.1
    	optimized code

    hm	24. jan. 2008	rev 1.2
    	corrected error in formula
    *)

END_FUNCTION
