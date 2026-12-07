(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscBANDB
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU BAND_B ｜ License MIT
 *                         来源文件：oscatBasic/BAND_B.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION BAND_B
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=377*)
    IF BYTE_TO_SINT(X) < BYTE_TO_SINT(B) THEN
    	BAND_B := 0;
    ELSIF BYTE_TO_SINT(X) > (255 - BYTE_TO_SINT(B)) THEN
    	BAND_B := 255;
    ELSE
    	BAND_B := X;
    END_IF



    (* revision history
    hm	21. nov. 2008	rev 1.0
    	original version

    *)

END_FUNCTION
