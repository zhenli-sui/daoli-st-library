(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscERF
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU ERF ｜ License MIT
 *                         来源文件：oscatBasic/ERF.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION ERF
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=47*)
    x2 := X*X;
    ax2 := 0.147 * x2 + 1.0;
    ERF := SQRT(1.0 - EXP(-x2 * ((0.27323954473516 + ax2)/(ax2)))) * SGN(X);




    (* revision history
    hm	7. apr. 2008	rev 1.0
    	original version

    hm	30. jun. 2008	rev 1.1
    	added type conversions to avoid warnings under codesys 3.0

    hm	25. oct. 2008	rev 1.2
    	new code using new algorithm

    hm	10. mar. 2009	rev 1.3
    	real constants updated to new systax using dot
    *)

END_FUNCTION
