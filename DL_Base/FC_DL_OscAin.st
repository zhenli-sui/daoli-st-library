(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscAin
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.AIN ｜ 原 POU AIN ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscAin : REAL (* FB_DL_OscSignal processing *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=269 *)
	VAR_INPUT
		IN : DWORD;
		BITS : BYTE;
		SIGN : BYTE := 255;
		LOW : REAL;
		HIGH : REAL := 10;
	END_VAR
	VAR CONSTANT
		ff : DWORD := 16#FFFFFFFF;
	END_VAR
	VAR
		temp1 : DWORD;
		temp2 : DWORD;
		sx : BOOL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=269*)
    (* extract the SIGN bit *)
    IF SIGN < 32 THEN
    	temp1 := SHR(IN,SIGN);
    	sx := temp1.0;
    ELSE
    	sx := FALSE;
    END_IF
    temp1 := SHR(ff, 32-BYTE_TO_USINT(BITS));
    temp2 := IN AND temp1;
    FC_DL_OscAin := (HIGH - LOW) * DWORD_TO_REAL(temp2) / DWORD_TO_REAL(temp1) + LOW;
    IF sx THEN FC_DL_OscAin := -FC_DL_OscAin; END_IF

    (* revision history
    hm 18.8.2006	rev 1.1
    	fixed an error with LOW value negative and HIGH value 0.

    hm 19.1.2007	rev 1.2
    	fixed an error with SIGN bit.

    hm	13.9.2007	rev 1.3
    	changed FC_DL_OscCode to avoid warning under codesys 2.8.1

    hm	2. dec 2007	rev 1.4
    	changed FC_DL_OscCode for better performance

    hm	16. mar 2008	rev 1.5
    	added type conversions to avoid warnings under codesys 30
    *)
END_FUNCTION
