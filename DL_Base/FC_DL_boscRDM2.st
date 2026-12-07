(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscRDM2
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU RDM2 ｜ License MIT
 *                         来源文件：oscatBasic/RDM2.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION RDM2
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=62*)
    RDM2 := DINT_TO_INT(TRUNC(RDM(FRACT(LAST * cPI)) * (HIGH - LOW + 1)) + LOW);

    (* revision history
    hm		29. feb 2008		rev 1.0
    	original version

    hm		18. oct. 2008		rev 1.1
    	using math constants

    *)

END_FUNCTION
