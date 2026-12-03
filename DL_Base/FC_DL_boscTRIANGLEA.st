(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscTRIANGLEA
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU TRIANGLE_A ｜ License MIT
 *                         来源文件：oscatBasic/TRIANGLE_A.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION TRIANGLE_A
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=107*)
    IF A = 0.0 THEN
    	TRIANGLE_A := SQRT((S1+S2+S3) * (S1+S2-S3) * (S2+S3-S1) * (S3+S1-S2)) * 0.25;
    ELSE
    	TRIANGLE_A := S1 * S2 * SIN(RAD(A)) * 0.5;
    END_IF

    (* revision histroy
    hm	16. oct 2007	rev 1.0
    	original version

    hm	22. feb 2008	rev 1.1
    	improved performance

    hm	10. mar. 2009	rev 1.2
    	changed syntax of real constants to 0.0

    *)

END_FUNCTION
