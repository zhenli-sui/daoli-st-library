(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFACT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU FACT ｜ License MIT
 *                         来源文件：oscatBasic/FACT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FACT
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=49*)
    IF X >= 0 AND X <= 12 THEN
    	FACT := cFACTS[X];
    ELSE
    	FACT := -1;
    END_IF


    (* working code without array
    IF X > 12 OR X < 0 THEN
    	FACT := -1;
    ELSIF X < 7 THEN
    	FACT := 1;
    	FOR i := 2 TO X DO
    		FACT := FACT * i;
    	END_FOR
    ELSE
    	FACT := 5040;
    	FOR i := 8 TO X DO
    		FACT := FACT * i;
    	END_FOR
    END_IF
    *)

    (* revision history
    hm 4.3.2007		rev 1.1
    	changed a critical error where while loop was indefinite.

    hm	10.12.2007	rev 1.2
    	start value for i has changed to 2 for better performance

    hm	10. mar 2008	rev 1.3
    	changed output of FACT to dint to allow bigger values

    hm	27. oct. 2008	rev 1.4
    	optimized code

    hm	26. mar. 2011	rev 1.5
    	using array cfacts
    *)

END_FUNCTION
