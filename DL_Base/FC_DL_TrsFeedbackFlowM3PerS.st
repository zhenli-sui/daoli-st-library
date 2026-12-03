(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsFeedbackFlowM3PerS
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU FeedbackFlowM3PerS ｜ License Apache-2.0
 *                         来源文件：examples/control/11-state-space-estimation-and-predictive-control/72-lqg/src/Main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* State feedback around the operating point: q = 0.010 + v with v = N·(r − 0.25) − K1·x1 − K2·x2, where x are the level
   deviations in m, measured or estimated, K1 and K2 are in m²/s and r is tank 2's setpoint. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] Deviation1M        : LREAL ｜ 原文无注
// [IN   ] Deviation2M        : LREAL ｜ 原文无注
// [IN   ] SetpointM          : LREAL ｜ 原文无注
// [IN   ] K1                 : LREAL ｜ 原文无注
// [IN   ] K2                 : LREAL ｜ 原文无注
// [IN   ] N                  : LREAL ｜ 原文无注
// [RET  ] <return>           : LREAL
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FeedbackFlowM3PerS(Deviation1M := 1.0, Deviation2M := 1.0, SetpointM := 1.0, K1 := 1.0, K2 := 1.0, N := 1.0);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FeedbackFlowM3PerS : LREAL
VAR_INPUT
    Deviation1M : LREAL;
    Deviation2M : LREAL;
    SetpointM : LREAL;
    K1 : LREAL;
    K2 : LREAL;
    N : LREAL;
END_VAR
FeedbackFlowM3PerS := LREAL#0.010 + N * (SetpointM - LREAL#0.25) - K1 * Deviation1M - K2 * Deviation2M;

END_FUNCTION
