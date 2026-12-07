(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscBITCOUNT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU BIT_COUNT ｜ License MIT
 *                         来源文件：oscatBasic/BIT_COUNT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION BIT_COUNT
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=210*)
    WHILE IN > 0 DO
    	IF IN.0 THEN BIT_COUNT := BIT_COUNT + 1; END_IF
    	IN := SHR(IN,1);
    END_WHILE



    (* revision history
    5.7.2007	rev 1.0		original version

    10.9.2007	rev 1.1		hm
    	changed algorithm for better performace
    	the execution time has reduced by a factor of 5
    	deleted unused variable temp
    *)

END_FUNCTION
