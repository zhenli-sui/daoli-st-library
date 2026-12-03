(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsEmptiestSilo
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU EmptiestSilo ｜ License Apache-2.0
 *                         来源文件：examples/OSCAT/silo_loading_composite_mediator/non-oop/src/Main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* The emptiest of the ready silos, those that ask for material and are not full; a tie goes to the
   lower number, and 0 means none. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] Ready1             : BOOL ｜ 原文无注
// [IN   ] Ready2             : BOOL ｜ 原文无注
// [IN   ] Ready3             : BOOL ｜ 原文无注
// [IN   ] Level1             : REAL ｜ 原文无注
// [IN   ] Level2             : REAL ｜ 原文无注
// [IN   ] Level3             : REAL ｜ 原文无注
// [RET  ] <return>           : INT
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := EmptiestSilo(Ready1 := TRUE, Ready2 := TRUE, Ready3 := TRUE, Level1 := 1.0, Level2 := 1.0, Level3 := 1.0);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION EmptiestSilo : INT
VAR_INPUT
    Ready1 : BOOL;
    Ready2 : BOOL;
    Ready3 : BOOL;
    Level1 : REAL;
    Level2 : REAL;
    Level3 : REAL;
END_VAR
VAR
    Lowest : REAL;
END_VAR

EmptiestSilo := INT#0;
IF Ready1 THEN
    EmptiestSilo := INT#1;
    Lowest := Level1;
END_IF;
IF Ready2 AND (EmptiestSilo = INT#0 OR Level2 < Lowest) THEN
    EmptiestSilo := INT#2;
    Lowest := Level2;
END_IF;
IF Ready3 AND (EmptiestSilo = INT#0 OR Level3 < Lowest) THEN
    EmptiestSilo := INT#3;
END_IF;

END_FUNCTION
