(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscMIN3
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU MIN3 ｜ License MIT
 *                         来源文件：oscatBasic/MIN3.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION MIN3
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=60*)
    MIN3 := MIN(MIN(IN1,IN2),IN3);


    (* revision history
    hm	1.1.2007	rev 1.0
    	original release

    hm	18. mar. 2011	rev 1.1
    	improve performance

    *)

END_FUNCTION
