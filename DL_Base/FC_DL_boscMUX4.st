(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscMUX4
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU MUX_4 ｜ License MIT
 *                         来源文件：oscatBasic/MUX_4.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION MUX_4
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=229*)
    IF A1 THEN
    	MUX_4 := SEL(A0, D2, D3);
    ELSE
    	MUX_4 := SEL(A0, D0, D1);
    END_IF


    (*
    revision history:
    hm 	5.10.2006		rev 1.1
    	rewritten to ST for better portability

    hm	16. oct. 2008	rev 1.2
    	improved performance

    *)

END_FUNCTION
