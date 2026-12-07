(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscRND
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU RND ｜ License MIT
 *                         来源文件：oscatBasic/RND.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION RND
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=64*)
    IF X = 0.0 THEN
    	RND := 0.0;
    ELSE
    	M := EXPN(10.0,N - CEIL(LOG(ABS(X))));
    	RND := DINT_TO_REAL(REAL_TO_DINT(X * M)) / M;
    END_IF


    (* revision history
    hm	11. mar 2008	rev 1.0
    	original version

    hm	26. oct. 2008	rev 1.1
    	code optimization

    hm	10. mar. 2009	rev 1.2
    	real constants updated to new systax using dot																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																											

    *)

END_FUNCTION
