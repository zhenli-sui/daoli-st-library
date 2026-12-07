(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AxcMESSAGE8
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU MESSAGE_8 ｜ License MIT
 *                         来源文件：OSCAT/OSCAT/OSCAT/oscat_basic/POUs/String/MESSAGE_8.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] IN1                : BOOL ｜ 原文无注
// [IN   ] IN2                : BOOL ｜ 原文无注
// [IN   ] IN3                : BOOL ｜ 原文无注
// [IN   ] IN4                : BOOL ｜ 原文无注
// [IN   ] IN5                : BOOL ｜ 原文无注
// [IN   ] IN6                : BOOL ｜ 原文无注
// [IN   ] IN7                : BOOL ｜ 原文无注
// [IN   ] IN8                : BOOL ｜ 原文无注
// [IN   ] S1                 : STRING(STRING_LENGTH) ｜ 原文无注
// [IN   ] S2                 : STRING(STRING_LENGTH) ｜ 原文无注
// [IN   ] S3                 : STRING(STRING_LENGTH) ｜ 原文无注
// [IN   ] S4                 : STRING(STRING_LENGTH) ｜ 原文无注
// [IN   ] S5                 : STRING(STRING_LENGTH) ｜ 原文无注
// [IN   ] S6                 : STRING(STRING_LENGTH) ｜ 原文无注
// [IN   ] S7                 : STRING(STRING_LENGTH) ｜ 原文无注
// [IN   ] S8                 : STRING(STRING_LENGTH) ｜ 原文无注
// [OUT  ] M                  : STRING(STRING_LENGTH) ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/RWTH-EBC/AixOCAT（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  MESSAGE_8(IN1 := TRUE, IN2 := TRUE, IN3 := TRUE, IN4 := TRUE, IN5 := TRUE, IN6 := TRUE);
//   输出 M 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK MESSAGE_8
VAR_INPUT
	IN1 : BOOL;
	IN2 : BOOL;
	IN3 : BOOL;
	IN4 : BOOL;
	IN5 : BOOL;
	IN6 : BOOL;
	IN7 : BOOL;
	IN8 : BOOL;
END_VAR
VAR_INPUT CONSTANT
	S1 : STRING(STRING_LENGTH);
	S2 : STRING(STRING_LENGTH);
	S3 : STRING(STRING_LENGTH);
	S4 : STRING(STRING_LENGTH);
	S5 : STRING(STRING_LENGTH);
	S6 : STRING(STRING_LENGTH);
	S7 : STRING(STRING_LENGTH);
	S8 : STRING(STRING_LENGTH);
END_VAR
VAR_OUTPUT
	M : STRING(STRING_LENGTH);
END_VAR


(*
version 1.1	29. mar. 2008
programmer 	hugo
tested by	tobias

this function generates one out of 4 messages specified by S1 .. S8.
the selected message will be presented at the output M.
In1 has higher priority then In2 which has higher priority then IN3 and in8 has the lowest priority.
*)
(* check if an alarm is present if yes set the output M otherwise clear M *)
IF in1 THEN
	M := S1;
ELSIF in2 THEN
	M := S2;
ELSIF in3 THEN
	M := S3;
ELSIF in4 THEN
	M := S4;
ELSIF in5 THEN
	M := S5;
ELSIF in6 THEN
	M := S6;
ELSIF in7 THEN
	M := S7;
ELSIF in8 THEN
	M := S8;
ELSE
	M := '';
END_IF;

(* revision history
hm	26.12.2007		rev 1.0
	original version

hm	29. mar. 2008	rev 1.1
	changed STRING to STRING(STRING_LENGTH)
*)

END_FUNCTION_BLOCK
