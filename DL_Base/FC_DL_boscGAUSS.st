(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscGAUSS
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU GAUSS ｜ License MIT
 *                         来源文件：oscatBasic/GAUSS.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION GAUSS
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=52*)
    temp := X - U;
    si_inv := 1.0  / SI;
    GAUSS := EXP(temp * temp * si_inv * si_inv * - 0.5) * 0.39894228 * si_inv;



    (* revision hisdtory
    hm	6. apr. 2008	rev 1.0
    	original version

    hm	27. oct. 2008	rev 1.1
    	optimized performance	

    hm	10. mar. 2009	rev 1.2
    	real constants updated to new systax using dot

    *)

END_FUNCTION
