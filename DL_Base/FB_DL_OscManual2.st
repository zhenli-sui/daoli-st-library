(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscManual2
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.MANUAL_2 ｜ 原 POU MANUAL_2 ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] IN                 : BOOL ｜ 原文无注
// [IN   ] ENA                : BOOL ｜ 原文无注
// [IN   ] ON                 : BOOL ｜ 原文无注
// [IN   ] OFF                : BOOL ｜ 原文无注
// [IN   ] MAN                : BOOL ｜ 原文无注
// [OUT  ] Q                  : BOOL ｜ 原文无注
// [OUT  ] STATUS             : BYTE ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/tkucic/brOscatLib（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_OscManual2(IN := TRUE, ENA := TRUE, ON := TRUE, OFF := TRUE, MAN := TRUE);
//   输出 Q、STATUS 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_OscManual2 (* Automation *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=464 *)
	VAR_INPUT
		IN : BOOL;
		ENA : BOOL;
		ON : BOOL;
		OFF : BOOL;
		MAN : BOOL;
	END_VAR
	VAR_OUTPUT
		Q : BOOL;
		STATUS : BYTE;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=464*)
    IF ENA THEN
    	IF NOT ON AND NOT OFF THEN
    		Q := IN;
    		STATUS := 100;
    	ELSIF ON AND NOT OFF THEN
    		Q := TRUE;
    		STATUS := 101;
    	ELSIF NOT ON AND OFF THEN
    		Q := FALSE;
    		STATUS := 102;
    	ELSE
    		Q := MAN;
    		STATUS := 103;
    	END_IF
    ELSE
    	Q := FALSE;
    	STATUS := 104;
    END_IF



    (* revision history
    hm	22. sep. 2008		rev 1.0
    	original version

    *)
END_FUNCTION_BLOCK
