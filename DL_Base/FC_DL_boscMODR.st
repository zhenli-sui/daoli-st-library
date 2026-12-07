(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscMODR
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU MODR ｜ License MIT
 *                         来源文件：oscatBasic/MODR.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION MODR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=60*)
    IF DIVI = 0.0 THEN
    	MODR := 0.0;
    ELSE
    	MODR := IN - DINT_TO_REAL(FLOOR2(IN / DIVI)) * DIVI;
    END_IF

    (* revision history

    hm	4. aug.2006		rev 1.0

    hm	28. jan.2007	rev 1.1
    	MODR(x,0) will deliver the result 0

    hm	21. mar 2008	rev 1.2
    	use D_trunc for compatibility reasons

    hm	4. apr. 2008	rev 1.3
    	added type conversion to avoid warnings under codesys 3.0

    hm	31. oct. 2008	rev 1.4
    	changed algorithm to the more common version using floor instead of TRUNC

    hm	10. mar. 2009	rev 1.5
    	real constants updated to new systax using dot

    *)

END_FUNCTION
