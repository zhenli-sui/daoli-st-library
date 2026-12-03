(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TrsSiloModel
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU SiloModel ｜ License Apache-2.0
 *                         来源文件：examples/OSCAT/silo_loading_composite_mediator/oop/src/Tests.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* The tests' silos, not a plant: called once per 100 ms scan, the silo whose diverter is set gains
   0.125 % of its volume for each scan the feeder ran before, 1.25 % a second; 0.125 is exact in
   binary, so the sums are too. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] FeederRan          : BOOL ｜ 原文无注
// [IN   ] Diverter1          : BOOL ｜ 原文无注
// [IN   ] Diverter2          : BOOL ｜ 原文无注
// [IN   ] Diverter3          : BOOL ｜ 原文无注
// [OUT  ] Level1             : REAL := REAL#80.0 ｜ 原文无注
// [OUT  ] Level2             : REAL := REAL#50.0 ｜ 原文无注
// [OUT  ] Level3             : REAL := REAL#60.0 ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  SiloModel(FeederRan := TRUE, Diverter1 := TRUE, Diverter2 := TRUE, Diverter3 := TRUE);
//   输出 Level1、Level2、Level3 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK SiloModel
VAR_INPUT
    FeederRan : BOOL;
    Diverter1 : BOOL;
    Diverter2 : BOOL;
    Diverter3 : BOOL;
END_VAR
VAR_OUTPUT
    Level1 : REAL := REAL#80.0;
    Level2 : REAL := REAL#50.0;
    Level3 : REAL := REAL#60.0;
END_VAR

IF FeederRan AND Diverter1 THEN
    Level1 := Level1 + REAL#0.125;
ELSIF FeederRan AND Diverter2 THEN
    Level2 := Level2 + REAL#0.125;
ELSIF FeederRan AND Diverter3 THEN
    Level3 := Level3 + REAL#0.125;
END_IF;

END_FUNCTION_BLOCK
