(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscCTRLIN
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU CTRL_IN ｜ License MIT
 *                         来源文件：oscatBasic/CTRL_IN.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION CTRL_IN
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=380*)
    (* calculate the process error DIFF *)
    CTRL_IN := DEAD_ZONE(SET_POINT - ACTUAL, NOISE);


    (* revision history
    hm 	2. jun. 2008 	rev 1.0
    	original version

    *)

END_FUNCTION
