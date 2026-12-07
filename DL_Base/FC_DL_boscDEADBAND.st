(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscDEADBAND
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU DEAD_BAND ｜ License MIT
 *                         来源文件：oscatBasic/DEAD_BAND.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION DEAD_BAND
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=387*)
    IF X > L THEN
    	DEAD_BAND := X - L;
    ELSIF X < -L THEN
    	DEAD_BAND := X + L;
    ELSE
    	DEAD_BAND := 0.0;
    END_IF


    (* revision history
    hm	2. nov. 2007	rev 1.0
    	original version

    hm	14. jun. 2008	rev 1.1
    	improved performance

    hm	18. jan. 2011	rev 1.2
    	assign 0 before return
    *)

END_FUNCTION
