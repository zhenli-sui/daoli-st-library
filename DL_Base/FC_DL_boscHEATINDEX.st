(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscHEATINDEX
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU HEAT_INDEX ｜ License MIT
 *                         来源文件：oscatBuild/HEAT_INDEX.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION HEAT_INDEX
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=436*)
    IF RH < 20.0 OR T < 20.0 THEN
    	HEAT_INDEX := T;
    ELSE
    	RH2 := RH * RH;
    	T := C_TO_F(T);
    	T2 := T * T;
    	HEAT_INDEX := -42.379 + 2.04901523 * T - 6.83783E-3 * T2
    			+ RH * (10.1433127 - 0.22475541 * T + 1.22874E-3 * T2)
    			+ RH2 * (8.5282E-4 * T - 5.481717E-2 - 1.99E-6 * T2);
    	HEAT_INDEX := F_TO_C(HEAT_INDEX);
    END_IF

    (* revision history

    hm 27.2.2007		rev 1.1
    	deleted unused variables rh3 and T3

    hm	2.12.2007		rev 1.2
    	changed code for better performance

    hm	13. mar. 2009	rev 1.3
    	real constants updated to new systax using dot

    *)

END_FUNCTION
