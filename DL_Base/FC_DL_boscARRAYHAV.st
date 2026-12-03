(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscARRAYHAV
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU ARRAY_HAV ｜ License MIT
 *                         来源文件：oscatBasic/ARRAY_HAV.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION ARRAY_HAV
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=77*)
    stop := SHR(SIZE,2)-1;
    FOR i := 0 TO stop DO
    	IF PT[i] <> 0.0 THEN
    		ARRAY_HAV := ARRAY_HAV + 1.0 / PT[i];
    	ELSE
    		ARRAY_HAV := 0.0;
    		RETURN;
    	END_IF
    END_FOR
    ARRAY_HAV := UINT_TO_REAL(stop + 1) / ARRAY_HAV;


    (* revision history
    hm	2. apr 2008	rev 1.0
    	original version

    hm	10. mar. 2009	rev 1.1
    	real constants updated to new systax using dot

    *)

END_FUNCTION
