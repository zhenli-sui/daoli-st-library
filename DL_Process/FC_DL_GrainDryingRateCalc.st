(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrainDryingRateCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业（粮食烘干与清理）
 * 功能 (Function)       :
 *                         干燥速率（干基口径）与单程降水判定。干燥速率必须用干基水分：湿基水分在降水过程中分母
 *                         本身在变，同样每小时去 1 个百分点的湿基水分，越到后期对应的实际去水量越少，用湿基算
 *                         速率会得出「越干越快」的假象。本件把湿基换算成干基后求速率（%/h），并按稻谷单程降水
 *                         上限给出提示——速率本身不是越高越好，超限就要分段。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《粮食干燥与储运技术》干燥曲线与干基水分定义、GB/T 5497 水分测定；
 *                         湿基→干基换算 M_d = M_w/(100−M_w)×100 为标准式。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         EXPT 幂运算，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 水分湿基 %，时间 min，速率 %/h（干基）。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rMoistStartPct : REAL ｜ 起始水分（湿基）%
// [IN   ] rMoistEndPct   : REAL ｜ 结束水分（湿基）%
// [IN   ] rElapsedMin    : REAL ｜ 经历时间 min
// [IN   ] rDropLimitPct  : REAL ｜ 单程允许降水（湿基）%（稻谷 5~7）
// [OUT  ] rDryStartPct   : REAL ｜ 起始干基水分 %
// [OUT  ] rDryEndPct     : REAL ｜ 结束干基水分 %
// [OUT  ] rRatePctPerH   : REAL ｜ 干燥速率 %/h（干基）
// [OUT  ] rDropWetPct    : REAL ｜ 实际降水（湿基）%
// [OUT  ] nLevel         : INT  ｜ 0 正常 1 接近单程上限 2 超上限/入参非法
// [OUT  ] bBad           : BOOL ｜ 入参非法
// 计算口径 / formula:
//   干基水分 M_d = M_w / (100 − M_w) × 100  [%]
//   速率 = (M_d,起 − M_d,止) / 时间 × 60  [%/h]
//   降水（湿基）= M_w,起 − M_w,止
//   判级：降水 > 上限 → 2；降水 > 0.8×上限 → 1
// 调用示例 / usage:
//   rV := FC_DL_GrainDryingRateCalc(rMoistStartPct := 22.0, rMoistEndPct := 17.0,
//           rElapsedMin := 45.0, rDropLimitPct := 6.0, rDryStartPct => rDs,
//           rDryEndPct => rDe, rRatePctPerH => rVr, rDropWetPct => rDw,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每段干燥结束或每 5 min 采样一次）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 水分按湿基百分数输入，干基换算在函数内完成，调用方不要预换算
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GrainDryingRateCalc : REAL
VAR_INPUT
    rMoistStartPct : REAL;   // 起始水分湿基 [%] / Start moisture wet basis
    rMoistEndPct   : REAL;   // 结束水分湿基 [%] / End moisture wet basis
    rElapsedMin    : REAL;   // 经历时间 [min] / Elapsed time
    rDropLimitPct  : REAL;   // 单程降水上限 [%] / Single pass limit
END_VAR
VAR_OUTPUT
    rDryStartPct : REAL;   // 起始干基 [%] / Start dry basis
    rDryEndPct   : REAL;   // 结束干基 [%] / End dry basis
    rRatePctPerH : REAL;   // 速率 [%/h] / Rate
    rDropWetPct  : REAL;   // 降水湿基 [%] / Wet basis drop
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_MIN   : REAL := 60.0;     // min 折 h [-] / minutes per hour
    DL_WARN  : REAL := 0.8;      // 接近上限比例 [-] / Near limit
END_VAR

// 段 1｜预置
FC_DL_GrainDryingRateCalc := 0.0;
rDryStartPct := 0.0;
rDryEndPct := 0.0;
rRatePctPerH := 0.0;
rDropWetPct := 0.0;
nLevel := 0;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rMoistStartPct > -DL_BIG AND rMoistStartPct < DL_BIG)
   OR NOT (rMoistEndPct > -DL_BIG AND rMoistEndPct < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rElapsedMin > -DL_BIG AND rElapsedMin < DL_BIG)
   OR NOT (rDropLimitPct > -DL_BIG AND rDropLimitPct < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rElapsedMin <= 0.0) OR (rDropLimitPct <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rMoistStartPct <= 0.0) OR (rMoistStartPct >= 100.0)
   OR (rMoistEndPct <= 0.0) OR (rMoistEndPct >= 100.0) THEN
    bBad := TRUE;    // 湿基水分到 100% 时干基发散
    nLevel := 2;
    RETURN;
END_IF;
IF rMoistEndPct > rMoistStartPct THEN
    bBad := TRUE;    // 吸湿回升不是干燥段，不能算负速率
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜湿基→干基（分母是绝干物，不是湿基）
rDryStartPct := rMoistStartPct / (100.0 - rMoistStartPct) * 100.0;
rDryEndPct := rMoistEndPct / (100.0 - rMoistEndPct) * 100.0;

// 段 5｜速率与降水
rRatePctPerH := (rDryStartPct - rDryEndPct) / rElapsedMin * DL_MIN;
rDropWetPct := rMoistStartPct - rMoistEndPct;

// 段 6｜判级（单程降水超限即须分段干燥）
IF rDropWetPct > rDropLimitPct THEN
    nLevel := 2;
ELSIF rDropWetPct > DL_WARN * rDropLimitPct THEN
    nLevel := 1;
END_IF;

FC_DL_GrainDryingRateCalc := rRatePctPerH;
END_FUNCTION
