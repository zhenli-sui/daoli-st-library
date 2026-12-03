(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsBump
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU Bump ｜ License Apache-2.0
 *                         来源文件：crates/trust-runtime/tests/fixtures/bounded-c/copies/src/main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* Bounded-C corpus, copies: assignments of whole arrays, structures and texts, which the flat store
   copies as bytes (specification 34 MEM-12; C1-10c, C1-12). An array to an array, a structure
   through dynamic indices on both sides, an array of structures, a global structure from an
   element, a structure that holds an array and an enumeration, a structure that holds a text, two
   copies whose source a call changes between the load and the store, which store the value the
   load read (a structure of numbers and one that holds a text, C1-19b), and texts: one of the same
   type, one cut into a shorter STRING, one cut into a shorter WSTRING and one cut into a
   structure's member through a dynamic reference. *)
TYPE Mode : (Idle, Run, Stop);
END_TYPE

TYPE Pair :
STRUCT
    a : DINT;
    b : REAL;
END_STRUCT
END_TYPE

TYPE Row :
STRUCT
    mode : Mode;
    cells : ARRAY[1..3] OF INT;
END_STRUCT
END_TYPE

TYPE Tagged :
STRUCT
    id : INT;
    name : STRING[8];
END_STRUCT
END_TYPE

VAR_GLOBAL
    ticks : DINT := DINT#0;
    latest : Pair;
END_VAR
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [INOUT] target             : DINT ｜ 原文无注
// [RET  ] <return>           : INT
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := Bump(target := 1);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION Bump : INT
VAR_IN_OUT
    target : DINT;
END_VAR
target := target + DINT#100;
Bump := INT#2;

END_FUNCTION
