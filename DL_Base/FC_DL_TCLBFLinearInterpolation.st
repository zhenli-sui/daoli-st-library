(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TCLBFLinearInterpolation
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/RedRockControls/tcl_BaseClasses ｜ 原 POU F_LinearInterpolation ｜ License MIT
 *                         来源文件：tcl_BaseClasses/tcl_BaseClasses/tcl_BaseClasses/Functions/F_LinearInterpolation.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-TCLB
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] LowerBound         : LREAL ｜ 原文无注
// [IN   ] UpperBound         : LREAL ｜ 原文无注
// [IN   ] Interval           : LREAL ｜ Proportion between bounds (0.0 to 1.0)
// [RET  ] <return>           : LREAL
// 依据 / source: 上游文档 https://github.com/RedRockControls/tcl_BaseClasses（参数语义以该文档为准）
// 调用示例 / usage:  r := F_LinearInterpolation(LowerBound := 1.0, UpperBound := 1.0, Interval := 1.0);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION F_LinearInterpolation : LREAL
VAR_INPUT
    LowerBound : LREAL;
    UpperBound : LREAL;
    Interval   : LREAL; // Proportion between bounds (0.0 to 1.0)
END_VAR
VAR
END_VAR
IF Interval < 0.0 THEN
	F_LinearInterpolation := 0.0;
ELSIF Interval > 1.0 THEN
	F_LinearInterpolation := 1.0;
ELSE
    F_LinearInterpolation := LowerBound + Interval * (UpperBound - LowerBound);
END_IF

END_FUNCTION
