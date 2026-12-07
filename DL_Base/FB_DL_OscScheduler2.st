(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscScheduler2
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.SCHEDULER_2 ｜ 原 POU SCHEDULER_2 ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_OscScheduler2 (* Generators *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=198 *)
	VAR_INPUT
		E0 : BOOL;
		E1 : BOOL;
		E2 : BOOL;
		E3 : BOOL;
		C0 : UINT;
		C1 : UINT;
		C2 : UINT;
		C3 : UINT;
		O0 : UINT;
		O1 : UINT;
		O2 : UINT;
		O3 : UINT;
	END_VAR
	VAR_OUTPUT
		Q0 : BOOL;
		Q1 : BOOL;
		Q2 : BOOL;
		Q3 : BOOL;
	END_VAR
	VAR
		sx : UINT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=198*)
    Q0 := E0 AND (sx MOD C0 - O0 = 0);
    Q1 := E1 AND (sx MOD C1 - O1 = 0);
    Q2 := E2 AND (sx MOD C2 - O2 = 0);
    Q3 := E3 AND (sx MOD C3 - O3 = 0);

    (* increment cycle counter every cycle *)
    sx := sx + 1;


    (* revision history
    hm 29. sep. 2008		rev 1.0
    	original version


    *)
END_FUNCTION_BLOCK
