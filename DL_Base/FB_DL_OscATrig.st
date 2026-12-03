(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscATrig
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.A_TRIG ｜ 原 POU A_TRIG ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] IN                 : REAL ｜ 原文无注
// [IN   ] RES                : REAL ｜ 原文无注
// [OUT  ] Q                  : BOOL ｜ 原文无注
// [OUT  ] D                  : REAL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/tkucic/brOscatLib（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_OscATrig(IN := 1.0, RES := 1.0);
//   输出 Q、D 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_OscATrig (* Generators *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=188 *)
	VAR_INPUT
		IN : REAL;
		RES : REAL;
	END_VAR
	VAR_OUTPUT
		Q : BOOL;
		D : REAL;
	END_VAR
	VAR
		last_in : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=188*)
    D := IN - last_in;
    Q := ABS(D) > RES;
    IF Q THEN last_in := IN; END_IF
    D := IN - last_in;


    (* revision history

    hm 	16. jul. 2008	rev 1.0
    	original version released

    hm	25. oct. 2008	rev 1.1
    	FC_DL_OscCode optimization
    	FB_DL_OscATrig now also works for RES = 0

    *)
END_FUNCTION_BLOCK
