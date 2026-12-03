(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscCOUNTSUBSTRING
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU COUNT_SUBSTRING ｜ License MIT
 *                         来源文件：oscatBasic/COUNT_SUBSTRING.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION COUNT_SUBSTRING
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=150*)
    COUNT_SUBSTRING := 0;
    size := LEN(SEARCH);
    REPEAT
       pos := FIND(STR,SEARCH);
       IF pos > 0 THEN
          STR := REPLACE(STR, '', size,pos);
          COUNT_SUBSTRING := COUNT_SUBSTRING + 1;
       END_IF
    UNTIL pos = 0
    END_REPEAT


    (* revision history
    ks	20. jan. 2011	rev 1.0
    	original version

    *)

END_FUNCTION
