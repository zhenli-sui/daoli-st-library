(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscELLIPSEC
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU ELLIPSE_C ｜ License MIT
 *                         来源文件：oscatBasic/ELLIPSE_C.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION ELLIPSE_C
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=106*)
    ELLIPSE_C := cPI * (3.0 * (R1+R2) - SQRT((3.0 * R1 + R2) * (3.0 * R2 + R1)));

    (* revision histroy
    hm	16. oct 2007	rev 1.0
    	original version

    hm	18. oct. 2008	rev 1.1
    	using math constants

    hm	10. mar. 2009	rev 1.2
    	changed syntax of real constants to 0.0

    *)

END_FUNCTION
