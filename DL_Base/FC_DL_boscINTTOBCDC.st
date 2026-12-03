(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscINTTOBCDC
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU INT_TO_BCDC ｜ License MIT
 *                         来源文件：oscatBasic/INT_TO_BCDC.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION INT_TO_BCDC
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=227*)
    INT_TO_BCDC := SHL(INT_TO_BYTE(IN / INT#10),4) OR INT_TO_BYTE(IN MOD INT#10);

    (* revision history
    hm	13.12.2007
    	original version

    hm	30.6.2008	rev 1.1
    	changed name INT_TO_BCD to INT_TO_BCDC to avoid collision with util.lib
    	corrected error IN code

    *)

END_FUNCTION
