(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TrsClassicPasteurizer
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU ClassicPasteurizer ｜ License Apache-2.0
 *                         来源文件：examples/OSCAT/pasteurizer_quality_chain/non-oop/src/Main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* The classic HTST pasteurizer's flow diversion, one function block called once per 100 ms scan.
   The recipe sets the temperature and the hold: milk (1) 72.0 °C for 15 s, cream (2) 75.0 °C for
   20 s. The holding tube holds 50 l, so the product spends 50 l divided by the flow in it: the most
   flow that still gives the hold is 200 l/min for milk and 150 l/min for cream. The flow diversion
   valve sends the product forward only when the temperature at the tube's end has been at least the
   recipe's, and the flow at most its limit, for the whole hold time, so that every litre in the
   tube was held hot enough for long enough; otherwise it diverts the product back to the balance
   tank, at once. A divert while product flows is an alarm. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] RecipeId           : INT ｜ 原文无注
// [IN   ] ProductTemp        : REAL ｜ 原文无注
// [IN   ] FlowLpm            : REAL ｜ 原文无注
// [OUT  ] Forward            : BOOL ｜ 原文无注
// [OUT  ] Divert             : BOOL := TRUE ｜ 原文无注
// [OUT  ] Alarm              : BOOL ｜ 原文无注
// [OUT  ] RequiredTemperature : REAL ｜ 原文无注
// [OUT  ] MaxFlowLpm         : REAL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  ClassicPasteurizer(RecipeId := 1, ProductTemp := 1.0, FlowLpm := 1.0);
//   输出 Forward、Divert、Alarm、RequiredTemperature、MaxFlowLpm 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK ClassicPasteurizer
VAR_INPUT
    RecipeId : INT;
    ProductTemp : REAL;
    FlowLpm : REAL;
END_VAR
VAR_OUTPUT
    Forward : BOOL;
    Divert : BOOL := TRUE;
    Alarm : BOOL;
    RequiredTemperature : REAL;
    MaxFlowLpm : REAL;
END_VAR
VAR
    HoldTime : TIME;
    InSpec : TON;
END_VAR

IF RecipeId = INT#2 THEN
    RequiredTemperature := REAL#75.0;
    HoldTime := T#20s;
    MaxFlowLpm := REAL#150.0;
ELSE
    RequiredTemperature := REAL#72.0;
    HoldTime := T#15s;
    MaxFlowLpm := REAL#200.0;
END_IF;
InSpec(IN := ProductTemp >= RequiredTemperature AND FlowLpm <= MaxFlowLpm, PT := HoldTime);
Forward := InSpec.Q;
Divert := NOT Forward;
Alarm := Divert AND FlowLpm > REAL#0.0;

END_FUNCTION_BLOCK
