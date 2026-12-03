(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscSDD
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU SDD ｜ License MIT
 *                         来源文件：oscatBuild/SDD.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION SDD
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=445*)
    IF ICE THEN
    	SDD := 611.153 * EXP(22.4433 * T / (272.186 + T));
    ELSE
    	SDD := 611.213 * EXP(17.5043 * T / (241.2 + T));
    END_IF



    (* revision history

    hm 29 oct 2007		rev 1.0
    	original version

    hm	2. dec 2007		rev 1.1
    	changed code for better performance
    *)

END_FUNCTION
