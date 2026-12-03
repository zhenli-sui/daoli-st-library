(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscInterlock
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.INTERLOCK ｜ 原 POU INTERLOCK ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_OscInterlock (* Automation *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=461 *)
	VAR_INPUT
		I1 : BOOL;
		I2 : BOOL;
		TL : TIME;
	END_VAR
	VAR_OUTPUT
		Q1 : BOOL;
		Q2 : BOOL;
	END_VAR
	VAR
		T1 : TOF;
		T2 : TOF;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=461*)
    (* the input FB_DL_OscSignal have a run FB_DL_OscDelay to lockout the other input *)
    T1(IN := I1, PT := TL);
    T2(IN := I2, PT := TL);

    Q1 := I1 AND NOT T2.Q;
    Q2 := I2 AND NOT T1.Q;


    (* revision history

    hm	28 sep 2007		rev 1.0
    	original version

    *)
END_FUNCTION_BLOCK
