(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscEVEN
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU EVEN ｜ License MIT
 *                         来源文件：oscatBasic/EVEN.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION EVEN
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=48*)
    EVEN := NOT IN.0;

    (* revision history
    hm	1. oct 2006	rev 1.0
    	ORIGINAL VERSION

    hm	01.12.2007	rev 1.1
    	changed code for improved performance

    hm	21. mar. 2008	rev 1.2
    	changed type of input IN from INT to DINT
    *)

END_FUNCTION
