(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscDIRTODEG
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU DIR_TO_DEG ｜ License MIT
 *                         来源文件：oscatBasic/DIR_TO_DEG.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION DIR_TO_DEG
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=360*)
    IF L = 0 THEN ly := cLOCATION_DEFAULT; ELSE ly := MIN(L, cLOCATION_LMAX); END_IF
    FOR i := 0 TO 15 DO
    	IF cDIRS[ly, i] = DIR THEN EXIT; END_IF
    END_FOR
    DIR_TO_DEG := SHR(i * 45 + 1, 1);






    (* revision histroy
    hm	22. oct. 2008	rev 1.1
    	original release

    *)

END_FUNCTION
