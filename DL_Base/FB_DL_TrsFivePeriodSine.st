(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TrsFivePeriodSine
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU FivePeriodSine ｜ License Apache-2.0
 *                         来源文件：examples/control/07-classical-stability-and-frequency-design/48-sensitivity-functions/src/
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)

(* Five periods of amplitude·sin(ω·t) from Start, then 0. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] Start              : BOOL ｜ 原文无注
// [IN   ] Enable             : BOOL ｜ 原文无注
// [IN   ] Amplitude          : LREAL ｜ 原文无注
// [IN   ] OmegaRadS          : LREAL ｜ 原文无注
// [OUT  ] Value              : LREAL := 0.0 ｜ 原文无注
// [OUT  ] ElapsedS           : LREAL := 0.0 ｜ 原文无注
// [OUT  ] Running            : BOOL := FALSE ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FivePeriodSine(Start := TRUE, Enable := TRUE, Amplitude := 1.0, OmegaRadS := 1.0);
//   输出 Value、ElapsedS、Running 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FivePeriodSine
VAR_INPUT
    Start : BOOL;
    Enable : BOOL;
    Amplitude : LREAL;
    OmegaRadS : LREAL;
END_VAR
VAR_OUTPUT
    Value : LREAL := 0.0;
    ElapsedS : LREAL := 0.0;
    Running : BOOL := FALSE;
END_VAR
IF Start THEN
    Running := TRUE;
    ElapsedS := LREAL#0.0;
END_IF;
IF NOT Enable THEN
    Running := FALSE;
END_IF;
IF Running AND ElapsedS >= LREAL#5.0 * LREAL#2.0 * LREAL#3.14159265358979 / OmegaRadS - LREAL#1.0E-9 THEN
    Running := FALSE;
END_IF;
IF Running THEN
    Value := Amplitude * SIN(OmegaRadS * ElapsedS);
    ElapsedS := ElapsedS + LREAL#0.1;
ELSE
    Value := LREAL#0.0;
END_IF;

END_FUNCTION_BLOCK
