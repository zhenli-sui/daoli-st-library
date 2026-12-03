(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscTOLOWER
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU TO_LOWER ｜ License MIT
 *                         来源文件：oscatBasic/TO_LOWER.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION TO_LOWER
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=179*)
    byteAsInt := BYTE_TO_USINT(IN);
    IF byteAsInt > 64 AND byteAsInt < 91 THEN
       TO_LOWER := IN OR 16#20;
    ELSIF (byteAsInt > 191 AND byteAsInt < 223) AND byteAsInt <> 215 AND cEXTENDED_ASCII THEN
       TO_LOWER := IN OR 16#20;
    ELSE
       TO_LOWER := IN;
    END_IF


    (* revision history
    hm	6. mar. 2008	rev 1.0
    	original version

    hm	19. oct. 2008	rev 1.1
    	changed setup constants

    ks	25. oct. 2008	rev 1.2
    	optimized code
    *)

END_FUNCTION
