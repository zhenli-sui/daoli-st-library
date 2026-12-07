(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscBUILDINGVERSION
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU BUILDING_VERSION ｜ License MIT
 *                         来源文件：oscatBuild/BUILDING_VERSION.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION BUILDING_VERSION
    (*http://www.oscat.de/images/OSCATBuilding/oscat_building100_en.pdf#page=11*)
    IF IN THEN
    	BUILDING_VERSION := DATE_TO_DWORD(D#2011-02-3);
    ELSE
    	BUILDING_VERSION := 100;
    END_IF

    (* revision history
    hm	6. oct 2006	rev 1.0
    	original version

    hm	16. dec 2007	rev 1.1
    	added possibility to return date and version depending on IN.

    *)

END_FUNCTION
