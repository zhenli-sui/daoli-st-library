(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsLoopGainAtResonance
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU LoopGainAtResonance ｜ License Apache-2.0
 *                         来源文件：examples/control/07-classical-stability-and-frequency-design/89-mechanical-resonance/src/M
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)

(* The loop gain |C(jω)|·|G(jω)| at the resonance: the rigid axis 1 / (s(Js + B)) times the peak factor 1 / (2ζ). *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] ProportionalGain   : LREAL ｜ 原文无注
// [IN   ] IntegralGain       : LREAL ｜ 原文无注
// [IN   ] DerivativeGain     : LREAL ｜ 原文无注
// [IN   ] Inertia            : LREAL ｜ 原文无注
// [IN   ] Friction           : LREAL ｜ 原文无注
// [IN   ] ResonanceRadS      : LREAL ｜ 原文无注
// [IN   ] DampingRatio       : LREAL ｜ 原文无注
// [RET  ] <return>           : LREAL
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := LoopGainAtResonance(ProportionalGain := 1.0, IntegralGain := 1.0, DerivativeGain := 1.0, Inertia := 1.0, Friction := 1.0, ResonanceRadS := 1.0);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION LoopGainAtResonance : LREAL
VAR_INPUT
    ProportionalGain : LREAL;
    IntegralGain : LREAL;
    DerivativeGain : LREAL;
    Inertia : LREAL;
    Friction : LREAL;
    ResonanceRadS : LREAL;
    DampingRatio : LREAL;
END_VAR
LoopGainAtResonance := SQRT(ProportionalGain * ProportionalGain
        + (DerivativeGain * ResonanceRadS - IntegralGain / ResonanceRadS) * (DerivativeGain * ResonanceRadS - IntegralGain / ResonanceRadS))
    / (ResonanceRadS * SQRT(Friction * Friction + Inertia * Inertia * ResonanceRadS * ResonanceRadS))
    / (LREAL#2.0 * DampingRatio);

END_FUNCTION
