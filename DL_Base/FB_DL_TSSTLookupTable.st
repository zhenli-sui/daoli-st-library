(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TSSTLookupTable
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/HeytalePazguato/tree-sitter-iec61131-3-st ｜ 原 POU LookupTable ｜ License MIT
 *                         来源文件：examples/lookup-table.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-TSST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(*
 * Linear interpolation across a lookup table. Useful for sensor
 * linearization curves and gain schedulers.
 *)

TYPE
    LookupRow : STRUCT
        x : REAL;
        y : REAL;
    END_STRUCT;
END_TYPE
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] x                  : REAL ｜ 原文无注
// [IN   ] table              : ARRAY [0..15] OF LookupRow ｜ 原文无注
// [IN   ] table_size         : INT := 16 ｜ 原文无注
// [IN   ] extrapolate        : BOOL := FALSE ｜ 原文无注
// [OUT  ] y                  : REAL ｜ 原文无注
// [OUT  ] out_of_range       : BOOL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/HeytalePazguato/tree-sitter-iec61131-3-st（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  LookupTable(x := 1.0, table := aRef, table_size := 1, extrapolate := TRUE);
//   输出 y、out_of_range 于调用后读取（不作实参）；aRef/stTmp/'text' 为占位实参，按现场变量类型替换
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION_BLOCK LookupTable
VAR_INPUT
    x          : REAL;
    table      : ARRAY [0..15] OF LookupRow;
    table_size : INT := 16;
    extrapolate : BOOL := FALSE;
END_VAR

VAR_OUTPUT
    y          : REAL;
    out_of_range : BOOL;
END_VAR

VAR
    i          : INT;
    span       : REAL;
    fraction   : REAL;
END_VAR

out_of_range := FALSE;

(* Below the first point. *)
IF x <= table[0].x THEN
    IF extrapolate AND table_size >= 2 THEN
        span := table[1].x - table[0].x;
        IF span > 0.0 THEN
            fraction := (x - table[0].x) / span;
            y := table[0].y + fraction * (table[1].y - table[0].y);
        ELSE
            y := table[0].y;
        END_IF
    ELSE
        y := table[0].y;
        out_of_range := x < table[0].x;
    END_IF
    RETURN;
END_IF

(* Above the last point. *)
IF x >= table[table_size - 1].x THEN
    IF extrapolate AND table_size >= 2 THEN
        span := table[table_size - 1].x - table[table_size - 2].x;
        IF span > 0.0 THEN
            fraction := (x - table[table_size - 2].x) / span;
            y := table[table_size - 2].y + fraction * (table[table_size - 1].y - table[table_size - 2].y);
        ELSE
            y := table[table_size - 1].y;
        END_IF
    ELSE
        y := table[table_size - 1].y;
        out_of_range := x > table[table_size - 1].x;
    END_IF
    RETURN;
END_IF

(* Find bracketing pair and linearly interpolate. *)
FOR i := 0 TO table_size - 2 DO
    IF x >= table[i].x AND x <= table[i + 1].x THEN
        span := table[i + 1].x - table[i].x;
        IF span > 0.0 THEN
            fraction := (x - table[i].x) / span;
            y := table[i].y + fraction * (table[i + 1].y - table[i].y);
        ELSE
            y := table[i].y;
        END_IF
        RETURN;
    END_IF
END_FOR

END_FUNCTION_BLOCK
