(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscStore8
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.STORE_8 ｜ 原 POU STORE_8 ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] SET                : BOOL ｜ 原文无注
// [IN   ] D0                 : BOOL ｜ 原文无注
// [IN   ] D1                 : BOOL ｜ 原文无注
// [IN   ] D2                 : BOOL ｜ 原文无注
// [IN   ] D3                 : BOOL ｜ 原文无注
// [IN   ] D4                 : BOOL ｜ 原文无注
// [IN   ] D5                 : BOOL ｜ 原文无注
// [IN   ] D6                 : BOOL ｜ 原文无注
// [IN   ] D7                 : BOOL ｜ 原文无注
// [IN   ] CLR                : BOOL ｜ 原文无注
// [IN   ] RST                : BOOL ｜ 原文无注
// [OUT  ] Q0                 : BOOL ｜ 原文无注
// [OUT  ] Q1                 : BOOL ｜ 原文无注
// [OUT  ] Q2                 : BOOL ｜ 原文无注
// [OUT  ] Q3                 : BOOL ｜ 原文无注
// [OUT  ] Q4                 : BOOL ｜ 原文无注
// [OUT  ] Q5                 : BOOL ｜ 原文无注
// [OUT  ] Q6                 : BOOL ｜ 原文无注
// [OUT  ] Q7                 : BOOL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/tkucic/brOscatLib（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_OscStore8(SET := TRUE, D0 := TRUE, D1 := TRUE, D2 := TRUE, D3 := TRUE, D4 := TRUE);
//   输出 Q0、Q1、Q2、Q3、Q4、Q5、Q6、Q7 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_OscStore8 (* FF pulse triggered *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=253 *)
	VAR_INPUT
		SET : BOOL;
		D0 : BOOL;
		D1 : BOOL;
		D2 : BOOL;
		D3 : BOOL;
		D4 : BOOL;
		D5 : BOOL;
		D6 : BOOL;
		D7 : BOOL;
		CLR : BOOL;
		RST : BOOL;
	END_VAR
	VAR_OUTPUT
		Q0 : BOOL;
		Q1 : BOOL;
		Q2 : BOOL;
		Q3 : BOOL;
		Q4 : BOOL;
		Q5 : BOOL;
		Q6 : BOOL;
		Q7 : BOOL;
	END_VAR
	VAR
		edge_ : BOOL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=253*)
    IF RST OR SET THEN
    	Q0 := NOT RST;
    	Q1 := Q0;
    	Q2 := Q0;
    	Q3 := Q0;
    	Q4 := Q0;
    	Q5 := Q0;
    	Q6 := Q0;
    	Q7 := Q0;
    ELSE
    	IF D0 THEN Q0 := TRUE; END_IF
    	IF D1 THEN Q1 := TRUE; END_IF
    	IF D2 THEN Q2 := TRUE; END_IF
    	IF D3 THEN Q3 := TRUE; END_IF
    	IF D4 THEN Q4 := TRUE; END_IF
    	IF D5 THEN Q5 := TRUE; END_IF
    	IF D6 THEN Q6 := TRUE; END_IF
    	IF D7 THEN Q7 := TRUE; END_IF

    	IF CLR AND NOT edge_ THEN
    		IF Q0 THEN Q0 := FALSE;
    		ELSIF Q1 THEN Q1 := FALSE;
    		ELSIF Q2 THEN Q2 := FALSE;
    		ELSIF Q3 THEN Q3 := FALSE;
    		ELSIF Q4 THEN Q4 := FALSE;
    		ELSIF Q5 THEN Q5 := FALSE;
    		ELSIF Q6 THEN Q6 := FALSE;
    		ELSE Q7 := FALSE;
    		END_IF
    	END_IF
    	edge_ := CLR;
    END_IF


    (* revision history
    hm	25.12.2007	rev 1.0
    	original version

    hm	30. oct. 2008	rev 1.1
    	optimized performance

    hm	14. mar. 2009	rev 1.2
    	removed double assignments

    *)


END_FUNCTION_BLOCK
