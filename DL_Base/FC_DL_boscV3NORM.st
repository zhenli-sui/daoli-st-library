(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscV3NORM
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU V3_NORM ｜ License MIT
 *                         来源文件：oscatBasic/V3_NORM.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION V3_NORM
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=110*)
    la := V3_ABS(A);
    IF la > 0.0 THEN
    	V3_SMUL(A, 1.0 / la, RETVAL);
        V3_NORM := TRUE;
    ELSE
        V3_NORM := FALSE;
    END_IF
    
    
    (* revision history
    hm	11 dec 2007	rev 1.0
    	original version

    hm	10. mar. 2009	rev 1.1
    	changed syntax of real constants to 0.0

    *)

END_FUNCTION
