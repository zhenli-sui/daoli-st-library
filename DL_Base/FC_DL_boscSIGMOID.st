(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscSIGMOID
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU SIGMOID ｜ License MIT
 *                         来源文件：oscatBasic/SIGMOID.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION SIGMOID
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=66*)
    IF X > 20.0 THEN
    	SIGMOID := 1.0;
    ELSIF X < -85.0 THEN
    	SIGMOID := 0.0;
    ELSE
    	SIGMOID := 1.0 / (1.0 + EXP(-X));
    END_IF


    (* revision history
    hm	10.12.2007		rev 1.0
    	original version

    hm	11. mar. 2008		rev 1.1
    	extended range of valid inputs to +inv / -inv

    hm 10. mar. 2009		rev 1.2
    	real constants updated to new systax using dot																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																											

    *)

END_FUNCTION
