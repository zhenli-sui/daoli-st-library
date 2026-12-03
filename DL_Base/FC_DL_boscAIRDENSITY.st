(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscAIRDENSITY
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU AIR_DENSITY ｜ License MIT
 *                         来源文件：oscatBuild/AIR_DENSITY.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION AIR_DENSITY
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=426*)
    AIR_DENSITY := cPN * (1.0 - RH * SDD(T, TRUE) * RX / P) / (RL * ( T - cT0));

    (* original code used for rev 1.0

    SDD := SDD(T,FALSE);
    RF := RL / (1- RH*SDD/P*RX);
    AIR_DENSITY := P / (RF * (T-TK));

    *)

    (* revision history

    hm	29.10.2007	rev 1.0
    	original version

    hm	4.12.2007		rev 1.1
    	changed code for better performance

    hm	18. oct. 2008	rev 1.2
    	using phys constants

    hm	13. mar. 2009	rev 1.3
    	real constants updated to new systax using dot

    *)

END_FUNCTION
