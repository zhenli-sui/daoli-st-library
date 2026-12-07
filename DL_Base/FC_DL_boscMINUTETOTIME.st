(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscMINUTETOTIME
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU MINUTE_TO_TIME ｜ License MIT
 *                         来源文件：oscatBasic/MINUTE_TO_TIME.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION MINUTE_TO_TIME
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=129*)
    MINUTE_TO_TIME := DWORD_TO_TIME(REAL_TO_DWORD(IN * 60000.0));


    (* revision history
    hm	4. aug 2006	rev 1.0
    	original version

    hm	14. mar 2008	rev 1.1
    	rounded the input after the last digit

    hm	24. feb. 2009	rev 1.2
    	changed input to IN

    *)

END_FUNCTION
