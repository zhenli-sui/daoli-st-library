(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscARRAYINIT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU _ARRAY_INIT ｜ License MIT
 *                         来源文件：oscatBasic/_ARRAY_INIT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION _ARRAY_INIT
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=72*)
    stop := SHR(SIZE,2)-1;
    FOR i := 0 TO stop DO
    	PT[i] := INIT;
    END_FOR

    _ARRAY_INIT := TRUE;

    (* revision History

    hm 6.1.2007		rev 1.1
    	change type of function to bool
    	added  array_init := true to set output true.

    hm	14.11.2007	rev 1.2
    	changed stop calculation to be more efficient

    hm	16.3. 2008		rev 1.3
    	changed type of input SIZE to uint
    *)

END_FUNCTION
