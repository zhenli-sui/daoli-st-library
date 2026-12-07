(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OccFCompare
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/OpenCommissioning/OC_TwinCAT_Core ｜ 原 POU F_Compare ｜ License BSD-3-Clause
 *                         来源文件：Common/Utils/F_Compare.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Occ
 * 免责 (Notice)         : 版权归上游作者，按 BSD-3-Clause 条款使用
 *============================================================================*)
(*
	Compare fValueA and fValueB within the specified fTolerance window
*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fValueA            : REAL ｜ 原文无注
// [IN   ] fValueB            : REAL ｜ 原文无注
// [IN   ] fTolerance         : REAL := 1E-6 ｜ 原文无注
// [RET  ] <return>           : BOOL
// 依据 / source: 上游文档 https://github.com/OpenCommissioning/OC_TwinCAT_Core（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := F_Compare(fValueA := 1.0, fValueB := 1.0, fTolerance := 1.0);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION F_Compare : BOOL
VAR_INPUT
	fValueA 		: REAL;
	fValueB 		: REAL;
	fTolerance 		: REAL := 1E-6;	
END_VAR

VAR
	_fDifference 	: REAL;
END_VAR
_fDifference := ABS(fValueB - fValueA);
fTolerance := LIMIT(1E-6, ABS(fTolerance), 1E+6);
F_Compare := fTolerance > _fDifference;
		
	
END_FUNCTION
