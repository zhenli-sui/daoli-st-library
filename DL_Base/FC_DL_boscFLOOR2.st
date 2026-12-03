(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFLOOR2
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU FLOOR2 ｜ License MIT
 *                         来源文件：oscatBasic/FLOOR2.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FLOOR2
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=51*)
    FLOOR2 := REAL_TO_DINT(X);
    IF DINT_TO_REAL(FLOOR2) > X THEN
    	FLOOR2 := FLOOR2 - 1;
    END_IF

    (* revision history
    hm	21. mar. 2008	rev 1.0
    	originlal version

    hm	4. apr. 2008	rev 1.1
    	added type conversion to avoid warnings under codesys 3.0
    *)

END_FUNCTION
