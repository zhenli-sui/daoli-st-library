(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscSQRTN
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU SQRTN ｜ License MIT
 *                         来源文件：oscatBasic/SQRTN.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION SQRTN
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=68*)
    IF N > 0 THEN
    	SQRTN := EXP(LN(X) / INT_TO_REAL(N));
    ELSE
    	SQRTN := 0.0;
    END_IF


    (* revision history
    hm		12 jan 2007	rev 1.0
    	original version

    hm		2. dec 2007	rev 1.1
    	changed code for better performance

    hm		11. mar 2008	rev 1.2
    	added result 0 for compatibility reasons

    hm 10. mar. 2009	rev 1.3
    	added type conversions for compatibility reasons																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																									

    *)

END_FUNCTION
