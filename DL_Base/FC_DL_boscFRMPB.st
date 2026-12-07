(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFRMPB
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU FRMP_B ｜ License MIT
 *                         来源文件：oscatBasic/FRMP_B.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FRMP_B
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=98*)
    IF TD < TR THEN
    	FRMP_B := USINT_TO_BYTE(MIN(UDINT_TO_USINT(SHL(TIME_TO_UDINT(TD), 8) / TIME_TO_UDINT(TR)), SEL(DIR, BYTE_TO_USINT(START), 255 - BYTE_TO_USINT(START))));
    	IF DIR THEN
    		FRMP_B := USINT_TO_BYTE(BYTE_TO_USINT(START) + BYTE_TO_USINT(FRMP_B));
    	ELSE
    		FRMP_B := USINT_TO_BYTE(BYTE_TO_USINT(START) - BYTE_TO_USINT(FRMP_B));
    	END_IF
    ELSE
    	FRMP_B := SEL(DIR, BYTE#0, BYTE#255);
    END_IF


    (* revision history

    17. feb. 2011	rev 1.0
    	new module

    *)

END_FUNCTION
