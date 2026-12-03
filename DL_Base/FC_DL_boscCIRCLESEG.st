(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscCIRCLESEG
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU CIRCLE_SEG ｜ License MIT
 *                         来源文件：oscatBasic/CIRCLE_SEG.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION CIRCLE_SEG
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=105*)
    IF RX > 0.0 THEN
    	CIRCLE_SEG := 2.0 * ACOS(1.0 - LIMIT(0.0, HX / RX, 2.0));
    	CIRCLE_SEG := (CIRCLE_SEG - SIN(CIRCLE_SEG)) *RX * RX / 2.0;
    END_IF


    (* revision histroy
    hm	10. mar 2010	rev 1.0
    	original version

    *)

END_FUNCTION
