(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscSETDT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU SET_DT ｜ License MIT
 *                         来源文件：oscatBasic/SET_DT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION SET_DT
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=137*)
    SET_DT := UDINT_TO_DT(DATE_TO_UDINT(SET_DATE(YEAR, MONTH, DAY)) + INT_TO_UDINT(SECOND) + INT_TO_UDINT(MINUTE) * 60 + INT_TO_UDINT(HOUR) * 3600);


    (* revision history
    hm	4. aug. 2006		rev 1.0
    	original version

    hm		19 sep. 2007	rev 1.1
    	use function leap_year to calculate leap YEAR, more exceptions are handled

    hm		1. okt 2007		rev 1.2
    	added step7 compatibility
    	call function set_date

    hm		8. oct 2007		rev 1.3
    	deleted unused variables count and leap

    hm		1. 11 2007		rev 1.4
    	converted HOUR type integer to dword in calculation to avoid overrun on möller ecp4

    hm		16. mar 2008	rev 1.5
    	added type conversions to avoid warnings under codesys 3.0
    *)

END_FUNCTION
