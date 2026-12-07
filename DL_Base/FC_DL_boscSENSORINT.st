(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscSENSORINT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU SENSOR_INT ｜ License MIT
 *                         来源文件：oscatBasic/SENSOR_INT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION SENSOR_INT
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=324*)
    IF CURRENT <> 0.0 THEN
    	RG := VOLTAGE / CURRENT;
    	SENSOR_INT := RP * ( RG - RS) / ( RP + RS - RG);
    END_IF

    (* revisaion history

    hm 20.1.2007		rev 1.1
    	deleted input R0 which was not needed.

    hm	2. dec 2007	rev 1.2
    	corrected an error in formula and improoved speed

    hm	11. mar. 2009	rev 1.3
    	changed real constants to use dot syntax

    *)

END_FUNCTION
