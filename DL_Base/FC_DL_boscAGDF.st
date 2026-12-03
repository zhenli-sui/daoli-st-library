(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscAGDF
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU AGDF ｜ License MIT
 *                         来源文件：oscatBasic/AGDF.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION AGDF
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=39*)
    AGDF := LN((1.0 + SIN(X)) / COS(X));

    (* comment
    the current implementation gives sufficient accuracy only up to X = 1.57 or an output > 10.
    is X closer to PI/2 then the function is more and more unreliable
    *)



    (* revision history
    hm	27. apr. 2008	rev 1.0
    	original version

    hm	10. mar. 2009	rev 1.1
    	real constants updated to new systax using dot

    *)

END_FUNCTION
