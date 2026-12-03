(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscEXPN
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU EXPN ｜ License MIT
 *                         来源文件：oscatBasic/EXPN.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION EXPN
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=49*)
    sign := N.15;
    N := ABS(N);
    IF N.0 THEN EXPN := X; ELSE EXPN := 1.0; END_IF
    N := SHR(N,1);
    WHILE N > 0 DO
       X := X * X;
       IF N.0 THEN EXPN := EXPN * X; END_IF
       N := SHR(N,1);
    END_WHILE
    IF sign THEN EXPN := 1.0 / EXPN; END_IF



    (* revision history
    hm	4. dec 2007	rev 1.0
    	original version

    hm	22. oct. 2008	rev 1.1
    	optimized code

    hm	10. mar. 2009	rev 1.2
    	removed nested comments
    	real constants updated to new systax using dot

    *)

END_FUNCTION
