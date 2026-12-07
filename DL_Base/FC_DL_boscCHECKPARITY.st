(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscCHECKPARITY
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU CHECK_PARITY ｜ License MIT
 *                         来源文件：oscatBasic/CHECK_PARITY.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION CHECK_PARITY
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=217*)
    CHECK_PARITY := NOT P;
    WHILE IN > 0 DO
    	CHECK_PARITY := CHECK_PARITY XOR IN.0 XOR IN.1 XOR IN.2 XOR IN.3;
    	IN := SHR(IN,4);
    END_WHILE

    (* code before rev 1.2
    WHILE IN > 0 DO
    	IF IN.0 THEN cnt := cnt + 1; END_IF
    	IN := SHR(IN,1);
    END_WHILE
    CHECK_PARITY := even(cnt) XOR P;
    *)


    (* revision history

    rev 1.0 HM  1.oct.2006

    rev 1.1 hm	10.sep.2007
    	changed algorithm to improove performance

    rev 1.2	hm	8 dec 2007
    	changed algorithm to improove performance

    rev 1.3 hm	18. feb 2008
    	changed algorithm to improove performance
    *)

END_FUNCTION
