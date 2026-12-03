(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFRACT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU FRACT ｜ License MIT
 *                         来源文件：oscatBasic/FRACT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FRACT
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=51*)
    IF ABS(X) < 2.0E9 THEN
    	FRACT := X - DINT_TO_REAL(D_TRUNC(X));
    ELSE
    	FRACT := 0.0;
    END_IF

    (* revision history
    hm	4. aug 2006	rev 1.0
    	original version

    hm	11. mar 2008	rev 1.1
    	added dint_to_real for compatibility reasons
    	now returns 0 for number > 2e9
    	changed input to X

    hm	21. mar. 2008	rev 1.2
    	use D_trunc instead of TRUNC for compatibility reasons

    hm	10. mar. 2009	rev 1.3
    	real constants updated to new systax using dot

    *)

END_FUNCTION
