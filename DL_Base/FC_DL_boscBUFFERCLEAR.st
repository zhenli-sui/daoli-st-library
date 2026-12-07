(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscBUFFERCLEAR
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU _BUFFER_CLEAR ｜ License MIT
 *                         来源文件：oscatBasic/_BUFFER_CLEAR.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION _BUFFER_CLEAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=477*)
    (* this routine uses 32 bit access to gain speed *)
    (* first access bytes till pointer is aligned for 32 bit access *)
    temp := ADR(PT);
    end := temp + SIZE;
    end32 := end - 3;
    WHILE (ADR(PT) < end) AND ((temp AND 16#00000003) > 0) DO
    	PT := 0;
    	PT ACCESS (ADR(PT) + 1);
    	temp := temp + 1;
    END_WHILE
    (* pointer is aligned, now copy 32 bits at a time *)
    ptw ACCESS ADR(PT);
    WHILE ADR(ptw) < end32 DO (* *)
    	ptw := 0;
    	ptw ACCESS (ADR(ptw) + 4);
    END_WHILE
    (* copy the remaining bytes in byte mode *)
    PT ACCESS ADR(ptw);
    WHILE ADR(PT) < end DO
    	PT := 0;
    	PT ACCESS (ADR(PT) + 1);
    END_WHILE

    _BUFFER_CLEAR := TRUE;

    (* revision History
    hm 	5. mar. 2008	rev 1.0
    	original version

    hm	16. mar. 2008	rev 1.1
    	added type conversion to avoid warnings under codesys 30
    	chaged type of input SIZE to uint
    	deleted unused variable i

    hm	31. oct. 2008	rev 1.2
    	corrected an error while routine would write outside of arrays

    *)

END_FUNCTION
