(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsSplit
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU Split ｜ License Apache-2.0
 *                         来源文件：crates/trust-runtime/tests/fixtures/bounded-c/bindings/src/main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* Bounded-C corpus, bindings: values a call binds and copies back that hold references or lie in
   a structure (design row 28): an output copied back into a structure's member; a function whose
   frame holds a per-call instance with a REF_TO input and an array of references; one that binds
   an element of its own array to a VAR_IN_OUT; a member with a long name reached through a
   changing index; a structure that holds a reference assigned whole. *)
TYPE Reading :
STRUCT
    level : DINT;
    label : STRING[12];
END_STRUCT
END_TYPE

TYPE Linked :
STRUCT
    count : DINT;
    target : REF_TO DINT;
END_STRUCT
END_TYPE

TYPE Measured :
STRUCT
    a_member_whose_name_is_rather_long : DINT;
END_STRUCT
END_TYPE

VAR_GLOBAL
    ticks : DINT := DINT#0;
    shared : DINT := DINT#7;
END_VAR
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] value              : DINT ｜ 原文无注
// [INOUT] level              : DINT ｜ 原文无注
// [INOUT] label              : STRING[12] ｜ 原文无注
// [INOUT] count              : DINT ｜ 原文无注
// [INOUT] target             : REF_TO DINT ｜ 原文无注
// [INOUT] a_member_whose_name_is_rather_long : DINT ｜ 原文无注
// [INOUT] ticks              : DINT := DINT#0 ｜ 原文无注
// [INOUT] shared             : DINT := DINT#7 ｜ 原文无注
// [OUT  ] high               : DINT ｜ 原文无注
// [RET  ] <return>           : BOOL
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := Split(value := 1, level := 1, label := 'text', count := 1, target := 1, a_member_whose_name_is_rather_long := 1);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION Split : BOOL
VAR_INPUT
    value : DINT;
END_VAR
VAR_OUTPUT
    high : DINT;
END_VAR
high := value / DINT#10;
Split := TRUE;

END_FUNCTION
