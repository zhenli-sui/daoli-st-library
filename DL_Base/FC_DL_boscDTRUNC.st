(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscDTRUNC
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU D_TRUNC ｜ License MIT
 *                         来源文件：oscatBasic/D_TRUNC.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION D_TRUNC
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=46*)
    D_TRUNC := REAL_TO_DINT(X);
    IF X > 0.0 THEN
    	IF DINT_TO_REAL(D_TRUNC) > X THEN D_TRUNC := D_TRUNC - 1; END_IF
    ELSE
    	IF DINT_TO_REAL(D_TRUNC) < X THEN D_TRUNC := D_TRUNC + 1; END_IF
    END_IF


    (* for systems that support a dint truncation this routine can be replaced by trunc() *)


    (* revision history
    hm	21. mar. 2008	rev 1.0
    	original version

    hm	31. oct. 2008	rev 1.1
    	optimized performance

    hm	10. mar. 2009	rev 1.2
    	real constants updated to new systax using dot
    *)

END_FUNCTION
