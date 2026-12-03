(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscISSORTED
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU IS_SORTED ｜ License MIT
 *                         来源文件：oscatBasic/IS_SORTED.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION IS_SORTED
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=82*)
    stop := UINT_TO_INT(SHR(SIZE,2)-2);
    FOR i := 0 TO stop DO
    	IF PT[i] > PT[i+1] THEN
    		IS_SORTED := FALSE;
    		RETURN;
    	END_IF
    END_FOR

    IS_SORTED := TRUE;

    (* revision history

    hm 	29. mar. 2008 	rev 1.0
    	original version

    hm	4. apr. 2008	rev 1.1
    	added type conversion to avoid warnings under codesys 3.0
    *)

END_FUNCTION
