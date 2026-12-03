(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsLaneReady
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU LaneReady ｜ License Apache-2.0
 *                         来源文件：examples/OSCAT/warehouse_conveyor_merge_mediator/non-oop/src/Main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* Whether lane Lane (1 to 3) has a carton waiting and is not jammed; FALSE for any other number. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] Lane               : INT ｜ 原文无注
// [IN   ] Waiting1           : BOOL ｜ 原文无注
// [IN   ] Waiting2           : BOOL ｜ 原文无注
// [IN   ] Waiting3           : BOOL ｜ 原文无注
// [IN   ] Jam1               : BOOL ｜ 原文无注
// [IN   ] Jam2               : BOOL ｜ 原文无注
// [IN   ] Jam3               : BOOL ｜ 原文无注
// [RET  ] <return>           : BOOL
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := LaneReady(Lane := 1, Waiting1 := TRUE, Waiting2 := TRUE, Waiting3 := TRUE, Jam1 := TRUE, Jam2 := TRUE);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION LaneReady : BOOL
VAR_INPUT
    Lane : INT;
    Waiting1 : BOOL;
    Waiting2 : BOOL;
    Waiting3 : BOOL;
    Jam1 : BOOL;
    Jam2 : BOOL;
    Jam3 : BOOL;
END_VAR

CASE Lane OF
    1: LaneReady := Waiting1 AND NOT Jam1;
    2: LaneReady := Waiting2 AND NOT Jam2;
    3: LaneReady := Waiting3 AND NOT Jam3;
ELSE
    LaneReady := FALSE;
END_CASE;

END_FUNCTION
