(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscSCALED
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU SCALE_D ｜ License MIT
 *                         来源文件：oscatBasic/SCALE_D.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION SCALE_D
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=293*)
    _I_HI := DWORD_TO_UDINT(I_HI);
    _I_LO := DWORD_TO_UDINT(I_LO);
    IF _I_HI = _I_LO THEN
    	SCALE_D := O_LO;
    ELSE
    	SCALE_D := (O_HI - O_LO) / UDINT_TO_REAL(_I_HI - _I_LO) * UDINT_TO_REAL(LIMIT(_I_LO, DWORD_TO_UDINT(X), _I_HI) - _I_LO) + O_LO;
    END_IF

    (* revision history
    hm	18. may. 2008	rev 1.0
    	original version

    hm	13. nov. 2008	rev 1.1
    	corrected formula for negative gradient

    hm	11. jan 2011	rev 1.2
    	avoid division by 0
    *)

END_FUNCTION
