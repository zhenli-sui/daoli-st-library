(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscARRAYAVG
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU ARRAY_AVG ｜ License MIT
 *                         来源文件：oscatBasic/ARRAY_AVG.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION ARRAY_AVG
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=76*)
    stop := SHR(SIZE,2)-1;
    ARRAY_AVG := PT[0];
    FOR i := 1 TO stop DO
    	ARRAY_AVG := ARRAY_AVG + PT[i];
    END_FOR
    ARRAY_AVG := ARRAY_AVG / UINT_TO_REAL(stop + 1);


    (* revision history
    hm	2. oct 2007		rev 1.0
    	original version

    hm	12. dec 2007	rev 1.1
    	chaged code for better performance

    hm	16. mar. 2008	rev 1.2
    	changed input SIZE to uint

    hm	10. mar. 2009	rev 1.3
    	added type conversion for compatibility reasons
    *)

END_FUNCTION
