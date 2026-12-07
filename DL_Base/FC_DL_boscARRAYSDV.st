(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscARRAYSDV
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU ARRAY_SDV ｜ License MIT
 *                         来源文件：oscatBasic/ARRAY_SDV.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION ARRAY_SDV
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=79*)
    (* standard deviation is simply the square root of the variance *)

    ARRAY_SDV := SQRT(ARRAY_VAR(ADR(PT), SIZE));

    (* revision history
    hm 	1.4.2007		rev 1.0
    	function created

    hm	16. mar. 2008	rev 1.1
    	changed type of input SIZE to uint

    *)

END_FUNCTION
