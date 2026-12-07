(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TSSTTempMonitor
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/HeytalePazguato/tree-sitter-iec61131-3-st ｜ 原 POU TempMonitor ｜ License MIT
 *                         来源文件：examples/temperature-monitor.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-TSST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(*
 * Temperature monitor — reads a sensor, scales raw counts to engineering
 * units, applies hysteresis, and triggers high/low alarms.
 *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] raw_counts         : INT ｜ 原文无注
// [IN   ] raw_min            : INT  := 0 ｜ 原文无注
// [IN   ] raw_max            : INT  := 0 ｜ 原文无注
// [IN   ] eu_min             : REAL := 0.0 ｜ 原文无注
// [IN   ] eu_max             : REAL := 0.0 ｜ 原文无注
// [IN   ] high_setpoint      : REAL ｜ 原文无注
// [IN   ] low_setpoint       : REAL ｜ 原文无注
// [IN   ] hysteresis         : REAL := 1.0 ｜ 原文无注
// [OUT  ] temperature        : REAL ｜ 原文无注
// [OUT  ] high_alarm         : BOOL ｜ 原文无注
// [OUT  ] low_alarm          : BOOL ｜ 原文无注
// [OUT  ] in_range           : BOOL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/HeytalePazguato/tree-sitter-iec61131-3-st（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  TempMonitor(raw_counts := 1, raw_min := 1, raw_max := 1, eu_min := 1.0, eu_max := 1.0, high_setpoint := 1.0);
//   输出 temperature、high_alarm、low_alarm、in_range 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION_BLOCK TempMonitor
VAR_INPUT
    raw_counts        : INT;
    raw_min, raw_max  : INT  := 0;
    eu_min,  eu_max   : REAL := 0.0;
    high_setpoint     : REAL;
    low_setpoint      : REAL;
    hysteresis        : REAL := 1.0;
END_VAR

VAR_OUTPUT
    temperature : REAL;
    high_alarm  : BOOL;
    low_alarm   : BOOL;
    in_range    : BOOL;
END_VAR

VAR
    span_raw : REAL;
    span_eu  : REAL;
END_VAR

(* Linear scaling. *)
span_raw := REAL_TO_LREAL(raw_max - raw_min);
span_eu  := eu_max - eu_min;
IF span_raw > 0.0 THEN
    temperature := eu_min + (REAL_TO_LREAL(raw_counts - raw_min) / span_raw) * span_eu;
ELSE
    temperature := eu_min;
END_IF

(* High alarm with hysteresis: trips at high_setpoint, clears at high_setpoint - hysteresis. *)
IF high_alarm THEN
    IF temperature < (high_setpoint - hysteresis) THEN
        high_alarm := FALSE;
    END_IF
ELSE
    IF temperature >= high_setpoint THEN
        high_alarm := TRUE;
    END_IF
END_IF

(* Low alarm with hysteresis. *)
IF low_alarm THEN
    IF temperature > (low_setpoint + hysteresis) THEN
        low_alarm := FALSE;
    END_IF
ELSE
    IF temperature <= low_setpoint THEN
        low_alarm := TRUE;
    END_IF
END_IF

in_range := NOT high_alarm AND NOT low_alarm;

END_FUNCTION_BLOCK
