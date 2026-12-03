(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsHoldingCommand1Pct
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU HoldingCommand1Pct ｜ License Apache-2.0
 *                         来源文件：examples/control/10-multivariable-control/65-robust-mimo-selection/src/Main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)

(* The heater commands that hold deviations X1, X2 from 35 °C against loads D1, D2 in kW, for wall coupling Hc in kW/°C:
   2·v1 = (10 + Hc)·x1 − Hc·x2 + D1 and 2·v2 = −Hc·x1 + (10 + Hc)·x2 + D2 around 75 %. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] CouplingKwPerC     : LREAL ｜ 原文无注
// [IN   ] X1C                : LREAL ｜ 原文无注
// [IN   ] X2C                : LREAL ｜ 原文无注
// [IN   ] D1Kw               : LREAL ｜ 原文无注
// [RET  ] <return>           : LREAL
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := HoldingCommand1Pct(CouplingKwPerC := 1.0, X1C := 1.0, X2C := 1.0, D1Kw := 1.0);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION HoldingCommand1Pct : LREAL
VAR_INPUT
    CouplingKwPerC : LREAL;
    X1C : LREAL;
    X2C : LREAL;
    D1Kw : LREAL;
END_VAR
HoldingCommand1Pct := LREAL#75.0 + ((LREAL#10.0 + CouplingKwPerC) * X1C - CouplingKwPerC * X2C + D1Kw) / LREAL#2.0;

END_FUNCTION
