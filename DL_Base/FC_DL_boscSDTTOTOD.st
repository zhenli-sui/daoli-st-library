(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscSDTTOTOD
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU SDT_TO_TOD ｜ License MIT
 *                         来源文件：oscatBasic/SDT_TO_TOD.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION SDT_TO_TOD
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=135*)
    SDT_TO_TOD := UDINT_TO_TOD(INT_TO_UDINT(DTI.HOUR) * 3600000 + INT_TO_UDINT(DTI.MINUTE) * 60000 + INT_TO_UDINT(DTI.SECOND) * 1000 + INT_TO_UDINT(DTI.MS));



    (* revision history

    hm 18. oct. 2008	rev 1.0
    	original version

    hm	16. nov. 2008	rev 1.1
    	added typecasts to avoid warnings
    *)

END_FUNCTION
