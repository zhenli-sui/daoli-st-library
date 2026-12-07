(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFPOLY
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU F_POLY ｜ License MIT
 *                         来源文件：oscatBasic/F_POLY.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION F_POLY
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=97*)
    F_POLY := ((((((( C[7] * X + C[6] ) * X + C[5] ) * X + C[4] ) * X + C[3] ) * X + C[2] ) * X + C[1] ) * X + C[0] ) ;


    (* revision history
    hm		20. may. 2008		rev 1.0
    	original version

    hm	18. mar. 2011	rev 1.1
    	improved performance
    *)

END_FUNCTION
