(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscReverse
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.REVERSE ｜ 原 POU REVERSE ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscReverse : BYTE (* Gate logic *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=232 *)
	VAR_INPUT
		IN : BYTE;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=232*)
    (* new FC_DL_OscCode donated by rebler wolfgang *)
    FC_DL_OscReverse := ROR(IN,1) AND 2#10001000 OR ROL(IN,1) AND 2#00010001 OR ROR(IN,3) AND 2#01000100 OR ROL(IN,3) AND 2#00100010;

    (* old FC_DL_OscCode
    FC_DL_OscReverse := SHL(IN,7) OR SHR(IN,7) OR (ROR(IN,3) AND 2#01000100) OR (ROL(IN,3) AND 2#00100010)
    	OR (SHL(IN,1) AND 2#00010000) OR (SHR(IN,1) AND 2#00001000);
    *)

    (* revision history
    hm		9.oct 2007		rev 1.0
    	original version

    hm		18. feb 2008	rev 1.1
    	improved performance

    RW    3. feb. 2021  	rev 1.2
    	improved performance
    *)
END_FUNCTION
