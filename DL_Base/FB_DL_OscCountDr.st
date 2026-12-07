(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscCountDr
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.COUNT_DR ｜ 原 POU COUNT_DR ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] SET                : BOOL ｜ 原文无注
// [IN   ] IN                 : DWORD ｜ 原文无注
// [IN   ] UP                 : BOOL ｜ 原文无注
// [IN   ] DN                 : BOOL ｜ 原文无注
// [IN   ] STEP               : DWORD := 1 ｜ 原文无注
// [IN   ] MX                 : DWORD := 16#FFFFFFFF ｜ 原文无注
// [IN   ] RST                : BOOL ｜ 原文无注
// [OUT  ] CNT                : DWORD ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/tkucic/brOscatLib（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_OscCountDr(SET := TRUE, IN := 16#01, UP := TRUE, DN := TRUE, STEP := 16#01, MX := 16#01);
//   输出 CNT 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_OscCountDr (* FF Edge triggered *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=237 *)
	VAR_INPUT
		SET : BOOL;
		IN : DWORD;
		UP : BOOL;
		DN : BOOL;
		STEP : DWORD := 1;
		MX : DWORD := 16#FFFFFFFF;
		RST : BOOL;
	END_VAR
	VAR_OUTPUT
		CNT : DWORD;
	END_VAR
	VAR
		last_up : BOOL;
		last_dn : BOOL;
		_MX : UDINT;
		_STEP : UDINT;
		_IN : UDINT;
		_CNT : UDINT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=237*)
    _MX := DWORD_TO_UDINT(MX);
    _STEP := DWORD_TO_UDINT(STEP);
    _IN := DWORD_TO_UDINT(IN);
    IF RST THEN
    	_CNT := 0;
    ELSIF SET THEN
    	_CNT := LIMIT(0,_IN,_MX);
    ELSIF UP AND NOT last_up THEN
    	IF _STEP > _MX - _CNT THEN
    		_CNT := _CNT - _MX + _STEP - 1;
    	ELSE
    		_CNT := _CNT + _STEP;
    	END_IF
    ELSIF DN AND NOT last_dn THEN
    	IF _STEP > _CNT THEN
    		_CNT := _CNT - _STEP + _MX + 1;
    	ELSE
    		_CNT := _CNT - _STEP;
    	END_IF
    END_IF
    last_up := UP;
    last_dn := DN;
    CNT := UDINT_TO_DWORD(_CNT);
    (* revision history
    hm	12. jun 2008	rev 1.0
    	original version

    hm	20. jan. 2011	rev 1.1
    	corrected init value of MX to 16#FFFFFFFF

    *)
END_FUNCTION_BLOCK
