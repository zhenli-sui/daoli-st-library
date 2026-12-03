(*==============================================================================
 * 组件名称 (Component)  : FB_DL_APLCCONTROLSET2
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/cangkui/AutoPLC ｜ 原 POU CONTROL_SET2 ｜ License MIT
 *                         来源文件：data/rag_data/st/st_case_code/CONTROL_SET2.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-APLC
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] KS                 : REAL ｜ 原文无注
// [IN   ] TU                 : REAL ｜ 原文无注
// [IN   ] TG                 : REAL ｜ 原文无注
// [IN   ] PI                 : BOOL ｜ 原文无注
// [IN   ] PID                : BOOL ｜ 原文无注
// [IN   ] P_K                : REAL := 1.0 ｜ 原文无注
// [IN   ] PI_K               : REAL := 0.9 ｜ 原文无注
// [IN   ] PI_TN              : REAL := 3.33 ｜ 原文无注
// [IN   ] PID_K              : REAL := 1.2 ｜ 原文无注
// [IN   ] PID_TN             : REAL := 2.0 ｜ 原文无注
// [IN   ] PID_TV             : REAL := 0.5 ｜ 原文无注
// [OUT  ] KP                 : REAL ｜ 原文无注
// [OUT  ] TN                 : REAL ｜ 原文无注
// [OUT  ] TV                 : REAL ｜ 原文无注
// [OUT  ] KI                 : REAL ｜ 原文无注
// [OUT  ] KD                 : REAL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/cangkui/AutoPLC（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  CONTROL_SET2(KS := 1.0, TU := 1.0, TG := 1.0, PI := TRUE, PID := TRUE, P_K := 1.0);
//   输出 KP、TN、TV、KI、KD 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK CONTROL_SET2
VAR_INPUT
    KS : REAL;
    TU : REAL;
    TG : REAL;
    PI : BOOL;
    PID : BOOL;
    P_K : REAL := 1.0;
    PI_K : REAL := 0.9;
    PI_TN : REAL := 3.33;
    PID_K : REAL := 1.2;
    PID_TN : REAL := 2.0;
    PID_TV : REAL := 0.5;
END_VAR

VAR_OUTPUT
    KP : REAL;
    TN : REAL;
    TV : REAL;
    KI : REAL;
    KD : REAL;
END_VAR

VAR
    TX : REAL;
END_VAR
IF TU > 0.0 AND KS > 0.0 THEN TX := TG / TU / KS; END_IF;
IF pi AND PID THEN
	KP := 0.0;
	TN := 0.0;
	TV := 0.0;
ELSIF PID THEN
	KP := PID_K * TX;
	TN := PID_TN * TU;
	TV := PID_TV * TU;
ELSIF PI THEN
	KP := PI_K * TX;
	TN := PI_TN * TU;
ELSE
	KP := P_K * TX;
END_IF;

(* KI and KD are calculated *)
IF TN > 0.0 THEN KI := KP / TN; ELSE KI := 0.0; END_IF;
KD := KP * TV;

(* revision history
hm	4. nov 2007	rev 1.0
	original version

hm	11. mar. 2009	rev 1.1
	real constants updated to new systax using dot																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																																											

*)

END_FUNCTION_BLOCK
