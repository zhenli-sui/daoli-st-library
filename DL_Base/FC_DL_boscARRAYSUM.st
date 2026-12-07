(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscARRAYSUM
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU ARRAY_SUM ｜ License MIT
 *                         来源文件：oscatBasic/ARRAY_SUM.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION ARRAY_SUM
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=80*)
    stop := (SIZE -SIZEOF(PT)) / SIZEOF(PT);
    ARRAY_SUM := PT[0];
    FOR i := 1 TO stop DO
    	ARRAY_SUM := ARRAY_SUM + PT[i];
    END_FOR

    (* revision history
    hm 	2. oct. 2006	rev 1.0
    	function created

    hm	16. mar. 2008	rev 1.1
    	changed type of input SIZE to uint

    *)

END_FUNCTION
