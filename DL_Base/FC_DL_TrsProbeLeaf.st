(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsProbeLeaf
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU ProbeLeaf ｜ License Apache-2.0
 *                         来源文件：crates/trust-runtime/tests/fixtures/portability/stbc-3.0/gpio-temporal.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* Current-format board probe. The GPIO and depth oracle is unchanged, but
   neither can pass unless the admitted physical temporal layout is 64-bit. *)
TYPE TemporalOverlay : STRUCT OVERLAP
    elapsed AT %B0 : TIME;
    raw AT %B0 : LINT;
END_STRUCT; END_TYPE

VAR_GLOBAL
    probe_depth : INT := INT#1;
    temporal : TemporalOverlay;
    positive_ticks : LINT;
    temporal_ok : BOOL;
END_VAR

FUNCTION ProbeLeaf : INT
ProbeLeaf := INT#1;

END_FUNCTION
