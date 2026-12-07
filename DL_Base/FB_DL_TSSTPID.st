(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TSSTPID
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/HeytalePazguato/tree-sitter-iec61131-3-st ｜ 原 POU PID ｜ License MIT
 *                         来源文件：examples/pid-controller.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-TSST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(*
 * PID controller as a FUNCTION_BLOCK.
 *
 * Output = Kp*e + Ki*∫e dt + Kd*(de/dt), with anti-windup clamp on the
 * integral term.
 *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] setpoint           : REAL ｜ 原文无注
// [IN   ] process_var        : REAL ｜ 原文无注
// [IN   ] Kp                 : REAL ｜ 原文无注
// [IN   ] Ki                 : REAL ｜ 原文无注
// [IN   ] Kd                 : REAL ｜ 原文无注
// [IN   ] cycle_time         : TIME ｜ 原文无注
// [IN   ] out_min            : REAL := -100.0 ｜ 原文无注
// [IN   ] out_max            : REAL :=  100.0 ｜ 原文无注
// [IN   ] enable             : BOOL := TRUE ｜ 原文无注
// [OUT  ] output             : REAL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/HeytalePazguato/tree-sitter-iec61131-3-st（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  PID(setpoint := 1.0, process_var := 1.0, Kp := 1.0, Ki := 1.0, Kd := 1.0, cycle_time := T#100ms);
//   输出 output 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION_BLOCK PID
VAR_INPUT
    setpoint     : REAL;
    process_var  : REAL;
    Kp, Ki, Kd   : REAL;
    cycle_time   : TIME;
    out_min      : REAL := -100.0;
    out_max      : REAL :=  100.0;
    enable       : BOOL := TRUE;
END_VAR

VAR_OUTPUT
    output       : REAL;
END_VAR

VAR
    error        : REAL;
    prev_error   : REAL;
    integral     : REAL;
    derivative   : REAL;
    dt           : REAL;
END_VAR

IF NOT enable THEN
    integral := 0.0;
    output := 0.0;
    RETURN;
END_IF

dt := TIME_TO_REAL(cycle_time) / 1000.0;
error := setpoint - process_var;

(* Trapezoidal integration with anti-windup. *)
integral := integral + 0.5 * (error + prev_error) * dt;
IF integral > out_max THEN
    integral := out_max;
ELSIF integral < out_min THEN
    integral := out_min;
END_IF

IF dt > 0.0 THEN
    derivative := (error - prev_error) / dt;
ELSE
    derivative := 0.0;
END_IF

output := Kp * error + Ki * integral + Kd * derivative;
IF output > out_max THEN
    output := out_max;
ELSIF output < out_min THEN
    output := out_min;
END_IF

prev_error := error;

END_FUNCTION_BLOCK
