(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscWCT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU WCT ｜ License MIT
 *                         来源文件：oscatBuild/WCT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION WCT
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=453*)
    IF V < 5.0 OR T > 10.0 THEN
    	WCT := T;
    ELSE
    	WCT := 13.12 + 0.6215 * T +(0.3965 * T - 11.37) * EXP(LN(V) * 0.16);
    END_IF


    (* revision history
    hm	7 feb 2007		rev 1.0
    	original version

    hm	7 dec 2007	rev 1.1
    	changed code for better performance

    hm	13. mar. 2009	rev 1.2
    	real constants updated to new systax using dot

    *)

END_FUNCTION
