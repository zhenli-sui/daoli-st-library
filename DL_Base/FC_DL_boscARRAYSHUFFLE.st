(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscARRAYSHUFFLE
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU _ARRAY_SHUFFLE ｜ License MIT
 *                         来源文件：oscatBasic/_ARRAY_SHUFFLE.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION _ARRAY_SHUFFLE
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=74*)
    stop := UINT_TO_INT(SHR(SIZE,2)-1);
    FOR i := 0 TO stop DO
            pos := RDM2(i+pos,0,stop);
            (* swap elements *)
            temp := PT[i];
            PT[i] := PT[pos];
            PT[pos] := temp;
    END_FOR

    _ARRAY_SHUFFLE := TRUE;


    (* revision History
    hm 	4. mar 2008	rev 1.0
    	original version

    hm	16. mar. 2008	rev 1.1
    	changed type of input SIZE to uint

    hm	30. mar. 2008	rev 1.2
    	changed last in rdm2 fromm pos to i + pos to allow for more randomness

    *)

END_FUNCTION
