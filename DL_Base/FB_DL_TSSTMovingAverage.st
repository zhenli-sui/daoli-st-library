(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TSSTMovingAverage
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/HeytalePazguato/tree-sitter-iec61131-3-st ｜ 原 POU MovingAverage ｜ License MIT
 *                         来源文件：examples/moving-average.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-TSST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(*
 * N-sample circular-buffer moving average. Demonstrates ARRAY indexing,
 * MOD arithmetic, and instance-level state preservation.
 *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] sample             : REAL ｜ 原文无注
// [IN   ] reset              : BOOL ｜ 原文无注
// [OUT  ] average            : REAL ｜ 原文无注
// [OUT  ] full               : BOOL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/HeytalePazguato/tree-sitter-iec61131-3-st（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  MovingAverage(sample := 1.0, reset := TRUE);
//   输出 average、full 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION_BLOCK MovingAverage
VAR_INPUT
    sample : REAL;
    reset  : BOOL;
END_VAR

VAR_OUTPUT
    average : REAL;
    full    : BOOL;
END_VAR

VAR CONSTANT
    WINDOW : INT := 16;
END_VAR

VAR
    buffer : ARRAY [0..15] OF REAL;
    head   : INT := 0;
    count  : INT := 0;
    sum    : REAL := 0.0;
    i      : INT;
END_VAR

IF reset THEN
    FOR i := 0 TO WINDOW - 1 DO
        buffer[i] := 0.0;
    END_FOR
    head := 0;
    count := 0;
    sum := 0.0;
    average := 0.0;
    full := FALSE;
    RETURN;
END_IF

(* Replace oldest sample, then advance the head pointer. *)
sum := sum - buffer[head] + sample;
buffer[head] := sample;
head := (head + 1) MOD WINDOW;

IF count < WINDOW THEN
    count := count + 1;
END_IF

average := sum / INT_TO_REAL(count);
full := count = WINDOW;

END_FUNCTION_BLOCK
