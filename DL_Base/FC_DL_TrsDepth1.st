(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsDepth1
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU Depth1 ｜ License Apache-2.0
 *                         来源文件：crates/trust-runtime/tests/fixtures/bounded-c/faults/src/main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* Bounded-C corpus, faults: one faulting scan per selected kind (census rows F1 to F4, S10 and
   S11). The test writes fault_kind between scans: 1 division by zero, 2 an index outside the
   array, 3 a NULL dereference, 4 a REAL overflow, 5 the work allowance, 6 a call chain one
   level deeper than the chips admit. Any other value runs the healthy branch. *)
VAR_GLOBAL
    ticks : DINT := DINT#0;
    fault_kind : INT := INT#0;
    zero : DINT := DINT#0;
    outside : DINT := DINT#9;
    nothing : REF_TO DINT;
    big : REAL := REAL#1.0E30;
    spins : DINT := DINT#0;
END_VAR

FUNCTION Depth1 : INT
Depth1 := INT#1;

END_FUNCTION
