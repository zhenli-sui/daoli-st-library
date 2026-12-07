(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcgCheckLRangeUnsigned
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/TcOpenGroup/TcOpen ｜ 原 POU CheckLRangeUnsigned ｜ License MIT
 *                         来源文件：src/TcoCore/src/XaeTcoCore/TcoCore/POUs/ImplicitChecks/CheckLRangeUnsigned.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Tcg
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// Implicitly generated code : DO NOT EDIT
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] value              : ULINT ｜ 原文无注
// [IN   ] lower              : ULINT ｜ 原文无注
// [IN   ] upper              : ULINT ｜ 原文无注
// [RET  ] <return>           : ULINT
// 依据 / source: 上游文档 https://github.com/TcOpenGroup/TcOpen（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := CheckLRangeUnsigned(value := 1, lower := 1, upper := 1);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION CheckLRangeUnsigned : ULINT
VAR_INPUT
	value, lower, upper: ULINT;
END_VAR
// Implicitly generated code : Only an Implementation suggestion

IF (value < lower) THEN
	CheckLRangeUnsigned := lower;
ELSIF(value > upper) THEN
	CheckLRangeUnsigned := upper;
ELSE
	CheckLRangeUnsigned := value;
END_IF

END_FUNCTION
