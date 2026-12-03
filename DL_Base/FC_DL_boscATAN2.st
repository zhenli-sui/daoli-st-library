(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscATAN2
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU ATAN2 ｜ License MIT
 *                         来源文件：oscatBasic/ATAN2.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION ATAN2
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=40*)
    IF X > 0.0 THEN
    	ATAN2 := ATAN(Y/X);
    ELSIF X < 0.0 THEN
    	IF Y >=0.0 THEN
    		ATAN2 := ATAN(Y/X) + cPI;
    	ELSE
    		ATAN2 := ATAN(Y/X) - cPI;
    	END_IF
    ELSIF Y > 0.0 THEN
    	ATAN2 := cPI05;
    ELSIF Y < 0.0 THEN
    	ATAN2 := -cPI05;
    ELSE
    	ATAN2 := 0.0;
    END_IF


    (* revision history
    hm	20.  apr. 2008	rev 1.0
    	original version

    hm	18. oct. 2008	rev 1.1
    	changed to use math constants

    hm	10. mar. 2009	rev 1.2
    	real constants updated to new systax using dot

    *)

END_FUNCTION
