(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscBCDCTOINT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU BCDC_TO_INT ｜ License MIT
 *                         来源文件：oscatBasic/BCDC_TO_INT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION BCDC_TO_INT
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=210*)
    BCDC_TO_INT := (BYTE_TO_INT(IN) AND 16#0F) + (SHR(BYTE_TO_INT(IN),4) * 10);

    (* revision history
    hm	13.12.2007	rev 1.0
    	original version

    hm	30.6.2008	rev 1.1
    	changed name BCD_TO_INT to BCDC_TO_INT to avoid collision with util.lib

    *)

END_FUNCTION
