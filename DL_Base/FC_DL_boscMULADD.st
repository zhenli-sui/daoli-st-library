(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscMULADD
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU MUL_ADD ｜ License MIT
 *                         来源文件：oscatBasic/MUL_ADD.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION MUL_ADD
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=61*)
    MUL_ADD := X * K + O;

    (* revision history
    hm	28. feb 2007
    	original version

    hm	11.nov 2007		rev 1.1
    	deleted preset values for K and O this makes no sense for a function

    *)

END_FUNCTION
