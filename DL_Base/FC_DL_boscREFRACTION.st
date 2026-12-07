(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscREFRACTION
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU REFRACTION ｜ License MIT
 *                         来源文件：oscatBasic/REFRACTION.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION REFRACTION
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=132*)
    ELEV := LIMIT(-1.9, ELEV, 80.0);
    REFRACTION := 0.0174532925199433 / TAN(0.0174532925199433 * (ELEV + 10.3 / (ELEV + 5.11)));


    (* revision histroy
    hm	14. jul. 2008	rev 1.0
    	original release

    hm	7. mar. 2009	rev 1.1
    	using new formula

    *)

END_FUNCTION
