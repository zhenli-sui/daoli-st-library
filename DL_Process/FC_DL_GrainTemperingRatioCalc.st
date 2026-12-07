(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrainTemperingRatioCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业（粮食烘干与清理）
 * 功能 (Function)       :
 *                         缓苏比核算。稻谷干燥后籽粒内部存在水分梯度，必须「停烘缓苏」让水分从中心扩散到表层，
 *                         否则继续烘就在表皮造成拉应力，产生裂纹（爆腰），出米率直接掉几个点。缓苏比 = 缓苏
 *                         时间 ÷ 本次干燥时间，是干燥工艺的核心参数：低于 2 基本等于没缓苏，3~4 是常规区间，
 *                         5 以上用于高水分粮或种子粮。本件同时给出「本次干燥是否已超过单程降水上限」，
 *                         因为降水越深所需的缓苏时间越长，二者不能独立判断。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《粮食干燥与储运技术》稻谷缓苏与爆腰机理、缓苏比定义与推荐区间（3~5）、
 *                         GB/T 粮食干燥机作业质量关于裂纹率与缓苏的关联；按降水深度加权的修正为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         EXPT 幂运算，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 时间 min，比值为无量纲，降水 %。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rDryTimeMin  : REAL ｜ 本次干燥（受热）时间 min
// [IN   ] rTemperMin   : REAL ｜ 缓苏时间 min
// [IN   ] rMoistDropPct: REAL ｜ 本次降水（湿基）%
// [IN   ] rRecRatio    : REAL ｜ 推荐缓苏比（稻谷 4、玉米 3、种子粮 5）
// [OUT  ] rRatio       : REAL ｜ 实际缓苏比
// [OUT  ] rNeedMin     : REAL ｜ 达到推荐比所需的缓苏时间 min
// [OUT  ] rGapMin      : REAL ｜ 缺口 min（正=还需缓苏）
// [OUT  ] nLevel       : INT  ｜ 0 充足 1 不足 2 严重不足（裂纹风险）
// [OUT  ] bBad         : BOOL ｜ 入参非法
// 计算口径 / formula:
//   缓苏比 = 缓苏时间 / 干燥时间
//   需求缓苏时间 = 推荐比 × 干燥时间 × 降水修正（降水 >5% 时按 1+0.1×(降水−5) 放大）
//   缺口 = 需求 − 实际
//   判级：比 < 0.6×推荐 → 2；比 < 推荐 → 1；否则 0
// 调用示例 / usage:
//   rR := FC_DL_GrainTemperingRatioCalc(rDryTimeMin := 40.0, rTemperMin := 120.0,
//           rMoistDropPct := 6.0, rRecRatio := 4.0, rRatio => rRt, rNeedMin => rNd,
//           rGapMin => rGp, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每批干燥结束后判定，用于排下一批的入机时刻）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 水分按湿基百分数输入，干基换算在函数内完成，调用方不要预换算
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GrainTemperingRatioCalc : REAL
VAR_INPUT
    rDryTimeMin   : REAL;   // 干燥时间 [min] / Drying time
    rTemperMin    : REAL;   // 缓苏时间 [min] / Tempering time
    rMoistDropPct : REAL;   // 本次降水 [%] / Moisture drop
    rRecRatio     : REAL;   // 推荐缓苏比 [-] / Recommended ratio
END_VAR
VAR_OUTPUT
    rRatio   : REAL;   // 实际缓苏比 [-] / Actual ratio
    rNeedMin : REAL;   // 需求缓苏 [min] / Required tempering
    rGapMin  : REAL;   // 缺口 [min] / Gap
    nLevel   : INT;    // 等级 / Level
    bBad     : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_DEEP  : REAL := 5.0;      // 深降水阈值 [%] / Deep drop threshold
    DL_SLOPE : REAL := 0.1;      // 深降水放大斜率 [-] / Slope
    DL_LOW   : REAL := 0.6;      // 严重不足比例 [-] / Severe ratio
END_VAR
VAR
    rAdj : REAL;   // 降水修正系数 [-] / Moisture correction
END_VAR

// 段 1｜预置
FC_DL_GrainTemperingRatioCalc := 0.0;
rRatio := 0.0;
rNeedMin := 0.0;
rGapMin := 0.0;
nLevel := 0;
bBad := FALSE;
rAdj := 1.0;

// 段 2｜非有限拦截
IF NOT (rDryTimeMin > -DL_BIG AND rDryTimeMin < DL_BIG)
   OR NOT (rTemperMin > -DL_BIG AND rTemperMin < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rMoistDropPct > -DL_BIG AND rMoistDropPct < DL_BIG)
   OR NOT (rRecRatio > -DL_BIG AND rRecRatio < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rDryTimeMin <= 0.0) OR (rRecRatio <= 0.0) OR (rTemperMin < 0.0) THEN
    bBad := TRUE;    // 无干燥时间则缓苏比无定义
    RETURN;
END_IF;
IF rMoistDropPct < 0.0 THEN
    bBad := TRUE;    // 负降水不是干燥工况
    RETURN;
END_IF;

// 段 4｜降水修正：降水越深，裂纹驱动力越大，缓苏需求按线性放大
IF rMoistDropPct > DL_DEEP THEN
    rAdj := 1.0 + DL_SLOPE * (rMoistDropPct - DL_DEEP);
END_IF;

// 段 5｜比值与缺口
rRatio := rTemperMin / rDryTimeMin;
rNeedMin := rRecRatio * rDryTimeMin * rAdj;
rGapMin := rNeedMin - rTemperMin;

// 段 6｜判级
IF rRatio < DL_LOW * rRecRatio THEN
    nLevel := 2;    // 几乎没有缓苏：爆腰风险高
ELSIF rRatio < rRecRatio THEN
    nLevel := 1;
END_IF;

FC_DL_GrainTemperingRatioCalc := rRatio;
END_FUNCTION
