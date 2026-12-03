(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscDAYOFWEEK
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU DAY_OF_WEEK ｜ License MIT
 *                         来源文件：oscatBasic/DAY_OF_WEEK.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION DAY_OF_WEEK
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=117*)
    DAY_OF_WEEK := UDINT_TO_INT((DATE_TO_UDINT(IDATE) / 86400 + 3) MOD 7) + 1;


    (* revision history
    hm 	21.8.06 		rev 1.1
    	corrected a miscalculation

    hm	23.12.2007		rev 1.2
    	correction for step7

    hm	7. apr. 2008	rev 1.3
    	deleted unused step7 code

    hm	7. oct. 2008	rev 1.4
    	changed name of function from weekday to DAY_OF_WEEK

    *)

END_FUNCTION
