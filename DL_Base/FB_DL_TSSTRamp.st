(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TSSTRamp
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/HeytalePazguato/tree-sitter-iec61131-3-st ｜ 原 POU Ramp ｜ License MIT
 *                         来源文件：examples/ramp-generator.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-TSST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(*
 * Ramp generator — drives `output` from its current value toward
 * `target` with a fixed slope (units per second).
 *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] target             : REAL ｜ 原文无注
// [IN   ] cycle_time         : TIME := T#10ms ｜ 原文无注
// [IN   ] enable             : BOOL := TRUE ｜ 原文无注
// [OUT  ] output             : REAL ｜ 原文无注
// [OUT  ] done               : BOOL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/HeytalePazguato/tree-sitter-iec61131-3-st（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  Ramp(target := 1.0, cycle_time := T#100ms, enable := TRUE);
//   输出 output、done 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION_BLOCK Ramp
VAR_INPUT
    target     : REAL;
    slope      : REAL := 10.0;       (* units per second *)
    cycle_time : TIME := T#10ms;
    enable     : BOOL := TRUE;
END_VAR

VAR_OUTPUT
    output : REAL;
    done   : BOOL;
END_VAR

VAR
    delta_per_cycle : REAL;
    diff            : REAL;
END_VAR

IF NOT enable THEN
    done := FALSE;
    RETURN;
END_IF

delta_per_cycle := slope * TIME_TO_REAL(cycle_time) / 1000.0;
diff := target - output;

IF ABS(diff) <= delta_per_cycle THEN
    output := target;
    done := TRUE;
ELSIF diff > 0.0 THEN
    output := output + delta_per_cycle;
    done := FALSE;
ELSE
    output := output - delta_per_cycle;
    done := FALSE;
END_IF

END_FUNCTION_BLOCK
