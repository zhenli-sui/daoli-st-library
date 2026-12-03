(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscOFFSET
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU OFFSET ｜ License MIT
 *                         来源文件：oscatBasic/OFFSET.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION OFFSET
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=282*)
    IF D THEN OFFSET := DEFAULT; ELSE OFFSET := X; END_IF
    IF O1 THEN OFFSET := OFFSET + OFFSET_1; END_IF
    IF O2 THEN OFFSET := OFFSET + OFFSET_2; END_IF
    IF O3 THEN OFFSET := OFFSET + OFFSET_3; END_IF
    IF O4 THEN OFFSET := OFFSET + OFFSET_4; END_IF



    (* revision history
    hm	12. jan 2007
    	original version


    *)

END_FUNCTION
