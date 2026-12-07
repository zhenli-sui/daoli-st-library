(*==============================================================================
 * 组件名称 (Component)  : FB_DL_APLCTREND
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/cangkui/AutoPLC ｜ 原 POU TREND ｜ License MIT
 *                         来源文件：data/rag_data/st/st_case_code/TREND.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-APLC
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK TREND
VAR_INPUT
    X : REAL;  // Input variable
END_VAR

VAR_OUTPUT
    Q : BOOL;  // Output variable
    TU : BOOL; // Output variable
    TD : BOOL; // Output variable
    D : REAL;  // Output variable
END_VAR

VAR
    last_X : REAL;  // Local variable
END_VAR
TU := X > last_X;
TD := X < last_X;
Q := TU OR TD;
D := X - LAST_X;

last_X := X;



(* revision history
hm	21. aug. 2009	rev 1.0
	original version

*)

END_FUNCTION_BLOCK
