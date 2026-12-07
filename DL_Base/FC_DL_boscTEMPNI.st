(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscTEMPNI
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU TEMP_NI ｜ License MIT
 *                         来源文件：oscatBasic/TEMP_NI.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION TEMP_NI
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=325*)
    TEMP_NI := (SQRT(0.30085225 - 2.66E-3 * (R0 - RES)) - 0.5485) * 751.8796992;


    (* revision history

    hm 24.1.2007		rev 1.1
    	deleted unused variable A, B, C

    hm 10.9.2007		rev 1.2
    	changed accuracy to 0.02 degrees to improove performace

    hm 17. 12 2007	rev 1.3
    	improovements for better performance and higher accuracy

    hm	6. jan 2008	rev 1.4
    	further performance improvement

    hm	10. mar. 2009	rev 1.5
    	removed nested comments

    *)

END_FUNCTION
