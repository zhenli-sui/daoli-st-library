(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TrsHeaterPlan
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU HeaterPlan ｜ License Apache-2.0
 *                         来源文件：examples/control/11-state-space-estimation-and-predictive-control/73-mpc/src/Main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* One heater's part of a plan: three one-second predictions, T + (2·u − 10·(T − 20) − D)/50. The first second uses the
   previous command, which the heater is still receiving; the next two use UPct. The part is feasible when UPct lies in
   0–100 points and every predicted temperature in MinimumC–MaximumC. Its cost is the sum of the three squared temperature
   errors plus MoveWeight times the squared command change. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] TemperatureC       : LREAL ｜ 原文无注
// [IN   ] PreviousPct        : LREAL ｜ 原文无注
// [IN   ] UPct               : LREAL ｜ 原文无注
// [IN   ] SetpointC          : LREAL ｜ 原文无注
// [IN   ] LoadKw             : LREAL ｜ 原文无注
// [IN   ] MoveWeight         : LREAL ｜ 原文无注
// [IN   ] MinimumC           : LREAL ｜ 原文无注
// [IN   ] MaximumC           : LREAL ｜ 原文无注
// [OUT  ] Feasible           : BOOL := FALSE ｜ 原文无注
// [OUT  ] Cost               : LREAL := 0.0 ｜ 原文无注
// [OUT  ] FirstC             : LREAL := 0.0 ｜ 原文无注
// [OUT  ] SecondC            : LREAL := 0.0 ｜ 原文无注
// [OUT  ] EndC               : LREAL := 0.0 ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  HeaterPlan(TemperatureC := 1.0, PreviousPct := 1.0, UPct := 1.0, SetpointC := 1.0, LoadKw := 1.0, MoveWeight := 1.0);
//   输出 Feasible、Cost、FirstC、SecondC、EndC 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK HeaterPlan
VAR_INPUT
    TemperatureC : LREAL;
    PreviousPct : LREAL;
    UPct : LREAL;
    SetpointC : LREAL;
    LoadKw : LREAL;
    MoveWeight : LREAL;
    MinimumC : LREAL;
    MaximumC : LREAL;
END_VAR
VAR_OUTPUT
    Feasible : BOOL := FALSE;
    Cost : LREAL := 0.0;
    FirstC : LREAL := 0.0;
    SecondC : LREAL := 0.0;
    EndC : LREAL := 0.0;
END_VAR
FirstC := TemperatureC + (LREAL#2.0 * PreviousPct - LREAL#10.0 * (TemperatureC - LREAL#20.0) - LoadKw) / LREAL#50.0;
SecondC := FirstC + (LREAL#2.0 * UPct - LREAL#10.0 * (FirstC - LREAL#20.0) - LoadKw) / LREAL#50.0;
EndC := SecondC + (LREAL#2.0 * UPct - LREAL#10.0 * (SecondC - LREAL#20.0) - LoadKw) / LREAL#50.0;
Feasible := UPct >= LREAL#0.0 AND UPct <= LREAL#100.0 AND FirstC >= MinimumC AND FirstC <= MaximumC
    AND SecondC >= MinimumC AND SecondC <= MaximumC AND EndC >= MinimumC AND EndC <= MaximumC;
Cost := (FirstC - SetpointC) * (FirstC - SetpointC) + (SecondC - SetpointC) * (SecondC - SetpointC)
    + (EndC - SetpointC) * (EndC - SetpointC) + MoveWeight * (UPct - PreviousPct) * (UPct - PreviousPct);

END_FUNCTION_BLOCK
