(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscAOUT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU AOUT ｜ License MIT
 *                         来源文件：oscatBasic/AOUT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION AOUT
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=271*)
    (* if SIGN bit is defined *)
    IF SIGN < 32 THEN
    	sx := SIGN_R(IN);
    	in2 := ABS(IN);
    ELSE
    	in2 := IN;
    END_IF

    (* begrenze IN auf die zulässigen werte *)
    in2 := LIMIT(LOW, in2, HIGH);

    (* Berechne den Ausgangswert *)
    AOUT := REAL_TO_DWORD((in2 - LOW) / (HIGH - LOW) * UDINT_TO_REAL(SHL(ff,BYTE_TO_USINT(BITS)) -1));
    IF sx THEN AOUT := UDINT_TO_DWORD(SHL(ff,SIGN) OR DWORD_TO_UDINT(AOUT)); END_IF

    (*
    revision history

    hm 18.1.2007		rev 1.1
    	renamed Modul to AOUT.
    	changed Output to 32 Bit max.
    	corrected error with SIGN bit.

    hm	13.9.2007		rev 1.2
    	changed code to avoid warning under codesys 2.8.1

    hm	2. dec 2007		rev 1.3
    	changed code for better performance

    hm	23. feb 2008	rev 1.4
    	changed code for better performance
    *)

END_FUNCTION
