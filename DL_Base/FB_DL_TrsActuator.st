(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TrsActuator
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU Actuator ｜ License Apache-2.0
 *                         来源文件：examples/vat_pasteurizer/src/equipment.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* The vat's equipment: a valve or a motor with its feedback, and a 4-20 mA transmitter. *)

(* A valve with an open limit switch, or a motor with its contactor's running feedback: it is
   driven while it is commanded and its interlock allows it. A feedback that does not follow the
   output within the supervision time is a fault, which keeps it off until it is reset. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] Command            : BOOL ｜ 原文无注
// [IN   ] Interlock          : BOOL := TRUE ｜ 原文无注
// [IN   ] Feedback           : BOOL ｜ 原文无注
// [IN   ] Reset              : BOOL ｜ 原文无注
// [IN   ] SupervisionTime    : TIME := T#3s ｜ 原文无注
// [OUT  ] Output             : BOOL ｜ 原文无注
// [OUT  ] Fault              : BOOL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  Actuator(Command := TRUE, Interlock := TRUE, Feedback := TRUE, Reset := TRUE, SupervisionTime := T#100ms);
//   输出 Output、Fault 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK Actuator
VAR_INPUT
    Command : BOOL;
    Interlock : BOOL := TRUE;
    Feedback : BOOL;
    Reset : BOOL;
    SupervisionTime : TIME := T#3s;
END_VAR
VAR_OUTPUT
    Output : BOOL;
    Fault : BOOL;
END_VAR
VAR
    Mismatch : TON;
END_VAR

IF Reset THEN
    Fault := FALSE;
END_IF;
Output := Command AND Interlock AND NOT Fault;
Mismatch(IN := Output <> Feedback, PT := SupervisionTime);
IF Mismatch.Q THEN
    Fault := TRUE;
    Output := FALSE;
END_IF;

END_FUNCTION_BLOCK
