(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsLeadMagnitude
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU LeadMagnitude ｜ License Apache-2.0
 *                         来源文件：examples/control/07-classical-stability-and-frequency-design/49-loop-shaping/src/Main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* The lead/lag element at the frequency ω: |F(jω)| = √(1 + (ω·Tz)²)/√(1 + (ω·Tp)²) and
   ∠F = arctan(ω·Tz) − arctan(ω·Tp). *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] ZeroTimeS          : LREAL ｜ 原文无注
// [IN   ] PoleTimeS          : LREAL ｜ 原文无注
// [IN   ] OmegaRadS          : LREAL ｜ 原文无注
// [RET  ] <return>           : LREAL
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := LeadMagnitude(ZeroTimeS := 1.0, PoleTimeS := 1.0, OmegaRadS := 1.0);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION LeadMagnitude : LREAL
VAR_INPUT
    ZeroTimeS : LREAL;
    PoleTimeS : LREAL;
    OmegaRadS : LREAL;
END_VAR
LeadMagnitude := SQRT(LREAL#1.0 + (OmegaRadS * ZeroTimeS) ** LREAL#2.0) / SQRT(LREAL#1.0 + (OmegaRadS * PoleTimeS) ** LREAL#2.0);

END_FUNCTION
