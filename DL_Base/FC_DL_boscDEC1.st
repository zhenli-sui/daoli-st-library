(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscDEC1
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU DEC1 ｜ License MIT
 *                         来源文件：oscatBasic/DEC1.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION DEC1
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=46*)
    IF X = 0 THEN
    	DEC1 := N - 1;
    ELSE
    	DEC1 := X - 1;
    END_IF


    (* this is a very elegant version but 50% slower
    X := (X - 1 + N) MOD N;
    *)


    (* revision history
    hm	13. oct. 2008	rev 1.0
    	original version

    hm	27. oct. 2008	rev 1.1
    	added statement to return value for compatibility reasons

    *)

END_FUNCTION
