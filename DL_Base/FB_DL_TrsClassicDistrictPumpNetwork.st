(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TrsClassicDistrictPumpNetwork
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU ClassicDistrictPumpNetwork ｜ License Apache-2.0
 *                         来源文件：examples/OSCAT/district_pump_network_proxy_mediator/non-oop/src/Main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* The classic district pump station, one function block called once per 100 ms scan. The pump's
   speed follows the district's total demand, 2 % per m³/h up to 100 %: the local demand, and the
   north and east stations' demands, which arrive over a link. A remote demand is fresh while its
   quality is good and it is at most 30 s old; a stale one keeps its last fresh value, so that the
   district it serves is not cut off, and counts towards the stale alarm. Without suction pressure
   the pump stops: a class A alarm. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] LocalDemandM3H     : REAL ｜ 原文无注
// [IN   ] NorthDemandM3H     : REAL ｜ 原文无注
// [IN   ] NorthQualityGood   : BOOL ｜ 原文无注
// [IN   ] NorthAgeSeconds    : INT ｜ 原文无注
// [IN   ] EastDemandM3H      : REAL ｜ 原文无注
// [IN   ] EastQualityGood    : BOOL ｜ 原文无注
// [IN   ] EastAgeSeconds     : INT ｜ 原文无注
// [IN   ] SuctionHealthy     : BOOL ｜ 原文无注
// [OUT  ] TotalDemandM3H     : REAL ｜ 原文无注
// [OUT  ] PumpSpeedPct       : REAL ｜ 原文无注
// [OUT  ] RemoteStaleCount   : INT ｜ 原文无注
// [OUT  ] ClassAAlarm        : BOOL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  ClassicDistrictPumpNetwork(LocalDemandM3H := 1.0, NorthDemandM3H := 1.0, NorthQualityGood := TRUE, NorthAgeSeconds := 1, EastDemandM3H := 1.0, EastQualityGood := TRUE);
//   输出 TotalDemandM3H、PumpSpeedPct、RemoteStaleCount、ClassAAlarm 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK ClassicDistrictPumpNetwork
VAR_INPUT
    LocalDemandM3H : REAL;
    NorthDemandM3H : REAL;
    NorthQualityGood : BOOL;
    NorthAgeSeconds : INT;
    EastDemandM3H : REAL;
    EastQualityGood : BOOL;
    EastAgeSeconds : INT;
    SuctionHealthy : BOOL;
END_VAR
VAR_OUTPUT
    TotalDemandM3H : REAL;
    PumpSpeedPct : REAL;
    RemoteStaleCount : INT;
    ClassAAlarm : BOOL;
END_VAR
VAR
    NorthHeldM3H : REAL;
    EastHeldM3H : REAL;
END_VAR

RemoteStaleCount := INT#0;
IF NorthQualityGood AND NorthAgeSeconds <= INT#30 THEN
    NorthHeldM3H := NorthDemandM3H;
ELSE
    RemoteStaleCount := RemoteStaleCount + INT#1;
END_IF;
IF EastQualityGood AND EastAgeSeconds <= INT#30 THEN
    EastHeldM3H := EastDemandM3H;
ELSE
    RemoteStaleCount := RemoteStaleCount + INT#1;
END_IF;
TotalDemandM3H := LocalDemandM3H + NorthHeldM3H + EastHeldM3H;
ClassAAlarm := NOT SuctionHealthy;
IF ClassAAlarm THEN
    PumpSpeedPct := REAL#0.0;
ELSE
    PumpSpeedPct := LIMIT(REAL#0.0, TotalDemandM3H * REAL#2.0, REAL#100.0);
END_IF;

END_FUNCTION_BLOCK
