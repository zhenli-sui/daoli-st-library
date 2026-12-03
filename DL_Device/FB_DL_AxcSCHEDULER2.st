(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AxcSCHEDULER2
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU SCHEDULER_2 ｜ License MIT
 *                         来源文件：OSCAT/OSCAT/OSCAT/oscat_basic/POUs/Logic/generators/SCHEDULER_2.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] E0                 : BOOL ｜ 原文无注
// [IN   ] E1                 : BOOL ｜ 原文无注
// [IN   ] E2                 : BOOL ｜ 原文无注
// [IN   ] E3                 : BOOL ｜ 原文无注
// [IN   ] C0                 : UINT ｜ 原文无注
// [IN   ] C1                 : UINT ｜ 原文无注
// [IN   ] C2                 : UINT ｜ 原文无注
// [IN   ] C3                 : UINT ｜ 原文无注
// [IN   ] O0                 : UINT ｜ 原文无注
// [IN   ] O1                 : UINT ｜ 原文无注
// [IN   ] O2                 : UINT ｜ 原文无注
// [IN   ] O3                 : UINT ｜ 原文无注
// [OUT  ] Q0                 : BOOL ｜ 原文无注
// [OUT  ] Q1                 : BOOL ｜ 原文无注
// [OUT  ] Q2                 : BOOL ｜ 原文无注
// [OUT  ] Q3                 : BOOL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/RWTH-EBC/AixOCAT（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  SCHEDULER_2(E0 := TRUE, E1 := TRUE, E2 := TRUE, E3 := TRUE, C0 := 1, C1 := 1);
//   输出 Q0、Q1、Q2、Q3 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK SCHEDULER_2
VAR_INPUT
	E0 : BOOL;
	E1 : BOOL;
	E2 : BOOL;
	E3 : BOOL;
END_VAR
VAR_INPUT CONSTANT
	C0, C1, C2, C3 : UINT;
	O0, O1, O2, O3 : UINT;
END_VAR
VAR_OUTPUT
	Q0, Q1, Q2, Q3 : BOOL;
END_VAR
VAR
	sx : UINT;
END_VAR


(*
version 1.0	29. sep 2008
programmer 	hugo
tested by		tobias

SCHEDULER_2 is used to call programs or function blocks at specific cycles.
C0..C3 defines after how many cycles the output becomes active.
O0..O3 defines a cycle offset at startup.

*)
Q0 := E0 AND (sx MOD C0 - O0 = 0);
Q1 := E1 AND (sx MOD C1 - O1 = 0);
Q2 := E2 AND (sx MOD C2 - O2 = 0);
Q3 := E3 AND (sx MOD C3 - O3 = 0);

(* increment cycle counter every cycle *)
sx := sx + 1;


(* revision history
hm 29. sep. 2008		rev 1.0
	original version


*)
END_FUNCTION_BLOCK
