(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TSSTDebounce
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/HeytalePazguato/tree-sitter-iec61131-3-st ｜ 原 POU Debounce ｜ License MIT
 *                         来源文件：examples/debouncer.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-TSST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(*
 * Debouncer FB — filters a noisy boolean input by requiring it to stay
 * stable for `debounce_time` before reporting the new state.
 *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] input              : BOOL ｜ 原文无注
// [IN   ] debounce_time      : TIME := T#20ms ｜ 原文无注
// [OUT  ] output             : BOOL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/HeytalePazguato/tree-sitter-iec61131-3-st（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  Debounce(input := TRUE, debounce_time := T#100ms);
//   输出 output 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION_BLOCK Debounce
VAR_INPUT
    input         : BOOL;
    debounce_time : TIME := T#20ms;
END_VAR

VAR_OUTPUT
    output : BOOL;
END_VAR

VAR
    timer        : TON;
    pending      : BOOL;
END_VAR

(* Detect change, start the timer, latch the new value when stable. *)
IF input <> output THEN
    pending := TRUE;
    timer(IN := TRUE, PT := debounce_time);
    IF timer.Q THEN
        output := input;
        pending := FALSE;
        timer(IN := FALSE);
    END_IF
ELSE
    pending := FALSE;
    timer(IN := FALSE);
END_IF

END_FUNCTION_BLOCK
