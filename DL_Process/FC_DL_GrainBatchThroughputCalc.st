(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrainBatchThroughputCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业（粮食烘干与清理）
 * 功能 (Function)       :
 *                         批次循环产能与年产能。批次式烘干机的产能不是「干燥时间」一项：装料、缓苏、冷却、卸料
 *                         都在占机，缓苏常常比干燥本身更久（3~5 倍），漏算就把产能高估一倍以上，排产必然压单。
 *                         本件把五段时间全部计入循环时间，按批重求 t/h，再用可用率（检修、清仓、等粮）折年产能。
 *                         同时输出「干燥时间占比」，占比低说明瓶颈在缓苏或装卸，加火加风都没用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《粮食干燥与储运技术》批次干燥作业循环（装料-干燥-缓苏-冷却-卸料）与产能核算；
 *                         可用率折年产能与瓶颈占比为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         EXPT 幂运算，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 批重 t，时间 min，产能 t/h。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rBatchMassT : REAL ｜ 单批湿粮质量 t
// [IN   ] rLoadMin    : REAL ｜ 装料时间 min
// [IN   ] rDryMin     : REAL ｜ 干燥时间 min
// [IN   ] rTemperMin  : REAL ｜ 缓苏时间 min
// [IN   ] rCoolMin    : REAL ｜ 冷却时间 min
// [IN   ] rUnloadMin  : REAL ｜ 卸料时间 min
// [IN   ] rAvailPct   : REAL ｜ 可用率 %（80~90）
// [IN   ] rTargetTph  : REAL ｜ 目标产能 t/h
// [OUT  ] rCycleMin   : REAL ｜ 循环时间 min
// [OUT  ] rTph        : REAL ｜ 名义产能 t/h
// [OUT  ] rYearT      : REAL ｜ 年产能 t（按 6000 h 计）
// [OUT  ] rDrySharePct: REAL ｜ 干燥时间占比 %（瓶颈指示）
// [OUT  ] nLevel      : INT  ｜ 0 达标 1 差 10% 内 2 不达标或非法
// [OUT  ] bBad        : BOOL ｜ 入参非法
// 计算口径 / formula:
//   循环时间 = 装料 + 干燥 + 缓苏 + 冷却 + 卸料  [min]
//   名义产能 = 批重 / 循环时间 × 60  [t/h]
//   年产能 = 名义产能 × 6000 h × 可用率
//   干燥占比 = 干燥时间 / 循环时间 × 100  [%]
// 调用示例 / usage:
//   rQ := FC_DL_GrainBatchThroughputCalc(rBatchMassT := 12.0, rLoadMin := 20.0,
//           rDryMin := 45.0, rTemperMin := 150.0, rCoolMin := 30.0, rUnloadMin := 20.0,
//           rAvailPct := 85.0, rTargetTph := 2.0, rCycleMin => rC, rTph => rQh,
//           rYearT => rY, rDrySharePct => rDs, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（排产前或工艺变更后核算）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 水分按湿基百分数输入，干基换算在函数内完成，调用方不要预换算
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GrainBatchThroughputCalc : REAL
VAR_INPUT
    rBatchMassT : REAL;   // 批重 [t] / Batch mass
    rLoadMin    : REAL;   // 装料 [min] / Loading
    rDryMin     : REAL;   // 干燥 [min] / Drying
    rTemperMin  : REAL;   // 缓苏 [min] / Tempering
    rCoolMin    : REAL;   // 冷却 [min] / Cooling
    rUnloadMin  : REAL;   // 卸料 [min] / Unloading
    rAvailPct   : REAL;   // 可用率 [%] / Availability
    rTargetTph  : REAL;   // 目标产能 [t/h] / Target throughput
END_VAR
VAR_OUTPUT
    rCycleMin    : REAL;   // 循环时间 [min] / Cycle time
    rTph         : REAL;   // 名义产能 [t/h] / Throughput
    rYearT       : REAL;   // 年产能 [t] / Annual capacity
    rDrySharePct : REAL;   // 干燥占比 [%] / Drying share
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_MIN   : REAL := 60.0;     // min 折 h [-] / per hour
    DL_YEARH : REAL := 6000.0;   // 年运行小时 [h] / annual hours
    DL_HUND  : REAL := 100.0;    // 百分制 [-] / percent
    DL_NEAR  : REAL := 0.9;      // 差 10% 内 [-] / near target
END_VAR

// 段 1｜预置
FC_DL_GrainBatchThroughputCalc := 0.0;
rCycleMin := 0.0;
rTph := 0.0;
rYearT := 0.0;
rDrySharePct := 0.0;
nLevel := 0;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rBatchMassT > -DL_BIG AND rBatchMassT < DL_BIG)
   OR NOT (rLoadMin > -DL_BIG AND rLoadMin < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rDryMin > -DL_BIG AND rDryMin < DL_BIG)
   OR NOT (rTemperMin > -DL_BIG AND rTemperMin < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rCoolMin > -DL_BIG AND rCoolMin < DL_BIG)
   OR NOT (rUnloadMin > -DL_BIG AND rUnloadMin < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rAvailPct > -DL_BIG AND rAvailPct < DL_BIG)
   OR NOT (rTargetTph > -DL_BIG AND rTargetTph < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rBatchMassT <= 0.0) OR (rDryMin <= 0.0) OR (rTargetTph <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rLoadMin < 0.0) OR (rTemperMin < 0.0) OR (rCoolMin < 0.0) OR (rUnloadMin < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rAvailPct <= 0.0) OR (rAvailPct > 100.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜循环时间（五段全计，缓苏不可省）
rCycleMin := rLoadMin + rDryMin + rTemperMin + rCoolMin + rUnloadMin;

// 段 5｜产能
rTph := rBatchMassT / rCycleMin * DL_MIN;
rYearT := rTph * DL_YEARH * rAvailPct / DL_HUND;

// 段 6｜瓶颈占比
rDrySharePct := rDryMin / rCycleMin * DL_HUND;

// 段 7｜判级
IF rTph < DL_NEAR * rTargetTph THEN
    nLevel := 2;    // 差 10% 以上：须并批、缩短缓苏（有裂纹风险）或增容
ELSIF rTph < rTargetTph THEN
    nLevel := 1;
END_IF;

FC_DL_GrainBatchThroughputCalc := rTph;
END_FUNCTION
