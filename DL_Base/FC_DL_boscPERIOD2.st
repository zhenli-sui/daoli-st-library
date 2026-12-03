(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscPERIOD2
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU PERIOD2 ｜ License MIT
 *                         来源文件：oscatBasic/PERIOD2.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION PERIOD2
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=131*)
    PERIOD2 := 	(DX >= DP[0,0] AND DX <= DP[0,1]) OR
    			(DX >= DP[1,0] AND DX <= DP[1,1]) OR
    			(DX >= DP[2,0] AND DX <= DP[2,1]) OR
    			(DX >= DP[3,0] AND DX <= DP[3,1]);


    (* revision history

    hm		27. apr 2008	rev 1.0
    	original version


    *)

END_FUNCTION
