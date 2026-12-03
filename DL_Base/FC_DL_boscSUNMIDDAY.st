(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscSUNMIDDAY
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU SUN_MIDDAY ｜ License MIT
 *                         来源文件：oscatBasic/SUN_MIDDAY.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION SUN_MIDDAY
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=138*)
    T := INT_TO_REAL(DAY_OF_YEAR(UTC));
    OFFSET := -0.1752 * SIN(0.033430 * T + 0.5474) - 0.1340 * SIN(0.018234 * T - 0.1939);
    SUN_MIDDAY := HOUR_TO_TOD(12.0 - OFFSET - LON * 0.0666666666666);


    (* revision history

    hm	26. jan. 2011	rev 1.0
    	initial release

    *)

END_FUNCTION
