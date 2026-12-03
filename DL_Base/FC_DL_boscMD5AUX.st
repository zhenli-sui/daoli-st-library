(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscMD5AUX
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU MD5_AUX ｜ License MIT
 *                         来源文件：oscatNetw/MD5_AUX.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION MD5_AUX
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=79*)
    CASE N OF
    	1: w := (B AND C) OR (NOT(B) AND D);
    	2: w := (B AND D) OR (C AND NOT D);
    	3: w := (B XOR C XOR D);
    	4: w := (C XOR (B OR  NOT(D)));
    END_CASE

    MD5_AUX := B + ROL(A + w + X + T,U);

    (* revision history

    ks	6. dec. 2009 rev 1.0
    	original version

    *)

END_FUNCTION
