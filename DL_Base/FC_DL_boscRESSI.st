(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscRESSI
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU RES_SI ｜ License MIT
 *                         来源文件：oscatBasic/RES_SI.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION RES_SI
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=323*)
    TX := T - TS;
    RES_SI := RS * ( 1.0 + A * TX + B * TX * TX);

    (* revision history
    hm	4. aug 2006	rev 1.0
    	original version

    hm	2. dec 2007	rev 1.1
    	changed code for better performance

    hm	11. mar. 2009	rev 1.2
    	changed real constants to use dot syntax

    *)

END_FUNCTION
