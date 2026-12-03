(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsARRAYABS
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU _ARRAY_ABS ｜ License Apache-2.0
 *                         来源文件：libraries/oscat/src/06_arrays/oscat_arrays.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* OSCAT BASIC 3.33 Chapter 6 Arrays helpers. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] PT                 : POINTER TO ARRAY[*] OF REAL ｜ 原文无注
// [IN   ] SIZE               : UINT ｜ 原文无注
// [RET  ] <return>           : BOOL
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := _ARRAY_ABS(PT := aRef, SIZE := 1);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION _ARRAY_ABS : BOOL
VAR_INPUT
    PT : POINTER TO ARRAY[*] OF REAL;
    SIZE : UINT;
END_VAR
VAR
    Count : INT;
    I : INT;
END_VAR
Count := UINT_TO_INT(SIZE) / 4;
FOR I := 0 TO Count - 1 DO
    PT^[I] := ABS(PT^[I]);
END_FOR;
_ARRAY_ABS := TRUE;

END_FUNCTION
