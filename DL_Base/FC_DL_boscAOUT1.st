(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscAOUT1
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU AOUT1 ｜ License MIT
 *                         来源文件：oscatBasic/AOUT1.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION AOUT1
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=272*)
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
    AOUT1 := SHL(REAL_TO_DWORD((in2 - LOW) / (HIGH - LOW) * UDINT_TO_REAL(SHL(ff,BIT_N - BIT_0 + 1) -1)),BIT_0);
    IF sx THEN AOUT1 := UDINT_TO_DWORD(SHL(ff,SIGN) OR DWORD_TO_UDINT(AOUT1)); END_IF


    (* revision history
    hm	23. feb 2008	rev 1.0
    	original version

    *)

END_FUNCTION
