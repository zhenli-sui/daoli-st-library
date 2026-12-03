(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsCABS
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU CABS ｜ License Apache-2.0
 *                         来源文件：libraries/oscat/src/07_complex_mathematics/oscat_complex_mathematics.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* OSCAT BASIC 3.33 Chapter 7 complex mathematics helpers. *)

FUNCTION CABS : REAL
VAR_INPUT
    X : COMPLEX;
END_VAR
CABS := HYPOT(X := X.RE, Y := X.IM);

END_FUNCTION
