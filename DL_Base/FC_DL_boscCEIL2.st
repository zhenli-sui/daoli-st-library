(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscCEIL2
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU CEIL2 ｜ License MIT
 *                         来源文件：oscatBasic/CEIL2.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION CEIL2
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=44*)
    CEIL2 := REAL_TO_DINT(X);
    IF DINT_TO_REAL(CEIL2) < X THEN
    	CEIL2 := CEIL2 + 1;
    END_IF


    (* revision history
    hm	21. mar. 2008	rev 1.0
    	original version

    hm	4. apr. 2008	rev 1.1
    	added type conversion to avoid warnings under codesys 3.0

    hm	30. jun. 2008	rev 1.2
    	added type conversion to avoid warnings under codesys 3.0

    hm	10. mar. 2009	rev 1.3
    	use correct statement real_to_DINT

    *)

END_FUNCTION
