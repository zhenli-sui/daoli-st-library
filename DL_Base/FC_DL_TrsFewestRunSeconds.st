(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsFewestRunSeconds
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU FewestRunSeconds ｜ License Apache-2.0
 *                         来源文件：examples/OSCAT/water_booster_pump_station/non-oop/src/Main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* The healthy pump with the fewest run seconds, leaving out the pump Exclude (0 leaves none out);
   a tie goes to the lower number, and 0 means that no pump is left. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] Healthy1           : BOOL ｜ 原文无注
// [IN   ] Healthy2           : BOOL ｜ 原文无注
// [IN   ] Healthy3           : BOOL ｜ 原文无注
// [IN   ] Seconds1           : UDINT ｜ 原文无注
// [IN   ] Seconds2           : UDINT ｜ 原文无注
// [IN   ] Seconds3           : UDINT ｜ 原文无注
// [IN   ] Exclude            : INT ｜ 原文无注
// [RET  ] <return>           : INT
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FewestRunSeconds(Healthy1 := TRUE, Healthy2 := TRUE, Healthy3 := TRUE, Seconds1 := 1, Seconds2 := 1, Seconds3 := 1);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FewestRunSeconds : INT
VAR_INPUT
    Healthy1 : BOOL;
    Healthy2 : BOOL;
    Healthy3 : BOOL;
    Seconds1 : UDINT;
    Seconds2 : UDINT;
    Seconds3 : UDINT;
    Exclude : INT;
END_VAR
VAR
    Fewest : UDINT;
END_VAR

FewestRunSeconds := INT#0;
IF Healthy1 AND Exclude <> INT#1 THEN
    FewestRunSeconds := INT#1;
    Fewest := Seconds1;
END_IF;
IF Healthy2 AND Exclude <> INT#2 AND (FewestRunSeconds = INT#0 OR Seconds2 < Fewest) THEN
    FewestRunSeconds := INT#2;
    Fewest := Seconds2;
END_IF;
IF Healthy3 AND Exclude <> INT#3 AND (FewestRunSeconds = INT#0 OR Seconds3 < Fewest) THEN
    FewestRunSeconds := INT#3;
END_IF;

END_FUNCTION
