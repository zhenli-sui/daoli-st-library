(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TrsChillerLoopModel
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU ChillerLoopModel ｜ License Apache-2.0
 *                         来源文件：examples/OSCAT/chiller_temperature_pid/oop/src/Main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] ValvePercent       : REAL ｜ 原文无注
// [OUT  ] ReturnTemperature  : REAL := REAL#12.0 ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  ChillerLoopModel(ValvePercent := 1.0);
//   输出 ReturnTemperature 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK ChillerLoopModel
(* A simulated chilled-water loop, not a plant: called once per 100 ms scan, the return water
   settles in a first-order lag of 20 s towards 14 °C with the valve shut and towards 4 °C with it
   fully open. *)
VAR_INPUT
    ValvePercent : REAL;
END_VAR
VAR_OUTPUT
    ReturnTemperature : REAL := REAL#12.0;
END_VAR
VAR
    Settled : REAL;
END_VAR
Settled := REAL#14.0 - REAL#10.0 * LIMIT(REAL#0.0, ValvePercent, REAL#100.0) / REAL#100.0;
ReturnTemperature := ReturnTemperature + (Settled - ReturnTemperature) * REAL#0.1 / REAL#20.0;

END_FUNCTION_BLOCK
