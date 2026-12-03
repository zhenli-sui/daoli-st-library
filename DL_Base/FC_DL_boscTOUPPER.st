(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscTOUPPER
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU TO_UPPER ｜ License MIT
 *                         来源文件：oscatBasic/TO_UPPER.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION TO_UPPER
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=180*)
    byteAsInt := BYTE_TO_USINT(IN);
    IF byteAsInt > 96 AND byteAsInt < 123 THEN
       TO_UPPER := IN AND 16#DF;
    ELSIF byteAsInt > 223 AND byteAsInt <> 247 AND byteAsInt <> 255 AND cEXTENDED_ASCII THEN
       TO_UPPER := IN AND 16#DF;
    ELSE
       TO_UPPER := IN;
    END_IF




    (* revision history
    hm	6. mar. 2008	rev 1.0
    	original version

    hm	19. oct. 2008	rev 1.1
    	changed setup constants

    ks	25. oct. 2008	rev 1.2
    	optimized code

    hm 16. jan 2009	rev 1.3
    	corrected an error IN module

    *)

END_FUNCTION
