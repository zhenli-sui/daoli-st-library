(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscELEMENTCOUNT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU ELEMENT_COUNT ｜ License MIT
 *                         来源文件：oscatNetw/ELEMENT_COUNT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION ELEMENT_COUNT
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=34*)
    IF ELEMENT = '' THEN
    	ELEMENT_COUNT := 0;
    ELSE
    	pt := ADR(ELEMENT);
    	ELEMENT_COUNT := 1;
    	l := LEN(ELEMENT);
    	FOR pos := 1 TO l DO
    		IF pt[pos] = SEP THEN ELEMENT_COUNT := ELEMENT_COUNT + 1; END_IF
    	END_FOR
    END_IF

    (* revision histroy
    ks	5. apr. 2011	rev 1.0
    	original release

    *)

END_FUNCTION
