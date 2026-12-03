(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OccFBClockAdvanced
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/OpenCommissioning/OC_TwinCAT_Core ｜ 原 POU FB_ClockAdvanced ｜ License BSD-3-Clause
 *                         来源文件：Common/Components/FB_ClockAdvanced.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Occ
 * 免责 (Notice)         : 版权归上游作者，按 BSD-3-Clause 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] bEnable            : BOOL ｜ 原文无注
// [IN   ] tImpulsePTHigh     : TIME ｜ 原文无注
// [IN   ] tImpulsePTLow      : TIME ｜ 原文无注
// [IN   ] tDelay             : TIME ｜ 原文无注
// [IN   ] bInvert            : BOOL ｜ 原文无注
// [OUT  ] bQ                 : BOOL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/OpenCommissioning/OC_TwinCAT_Core（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_ClockAdvanced(bEnable := TRUE, tImpulsePTHigh := T#100ms, tImpulsePTLow := T#100ms, tDelay := T#100ms, bInvert := TRUE);
//   输出 bQ 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_ClockAdvanced
VAR_INPUT
	bEnable				: BOOL;
	tImpulsePTHigh		: TIME;
	tImpulsePTLow		: TIME;
	tDelay				: TIME;
	bInvert				: BOOL;
END_VAR

VAR_OUTPUT
	bQ					: BOOL;
END_VAR

VAR
	_fbTon1				: TON;
	_fbTon2				: TON;
	_fbTonDelay 		: TON;
	_bValue 			: BOOL;
END_VAR
_fbTonDelay.IN := bEnable;
_fbTonDelay.PT := tDelay;
_fbTonDelay();

IF NOT bEnable THEN
	bQ := FALSE;
	_fbTon1(IN := FALSE);
	_fbTon2(IN := FALSE);
	RETURN;
END_IF

IF _fbTonDelay.Q THEN
	IF bInvert THEN
		_fbTon1.PT := tImpulsePTHigh;
		_fbTon2.PT := tImpulsePTLow;
	ELSE
		_fbTon1.PT := tImpulsePTLow;
		_fbTon2.PT := tImpulsePTHigh;
	END_IF
	
	_fbTon1(IN := NOT _bValue);
	_fbTon2(IN := _bValue);
	
	IF _fbTon1.Q THEN
		_bValue := TRUE;
	END_IF
	
	IF _fbTon2.Q THEN
		_bValue := FALSE;
	END_IF	
	
	IF bInvert THEN
		bQ := NOT _bValue;
	ELSE
		bQ := _bValue;	
	END_IF	
END_IF
END_FUNCTION_BLOCK
