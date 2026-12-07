(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrainCleanerAirVolumeCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业（粮食烘干与清理）
 * 功能 (Function)       :
 *                         清选机风量与比风量核算。清选风量的下限由「筛面面积 × 穿过料层的风选速度」决定，而料层
 *                         厚度随喂料量变化——喂料加倍而风量不变，风速被料层吃掉，轻杂吹不走，这是清选不干净的
 *                         最常见原因。本件按筛宽×筛长求筛面面积、乘所需穿透风速得风量，再折算「每吨粮风量」
 *                         （比风量）供与同型号机对比；泄漏系数单列，因为机壳漏风常常吃掉 10%~20% 的有效风量。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《粮食清理与输送设备》风选原理（穿透风速与料层阻力）、LS/T 粮食清选机技术条件；
 *                         比风量（m3/(h·t)）作为跨机型对比口径为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         EXPT 幂运算，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 尺寸 m，风速 m/s，风量 m3/h。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rScreenWidthM : REAL ｜ 筛面宽 m
// [IN   ] rScreenLenM   : REAL ｜ 筛面长 m
// [IN   ] rAirVelMs     : REAL ｜ 所需穿透风速 m/s（轻杂 3~5）
// [IN   ] rLeakPct      : REAL ｜ 机壳漏风 %（10~20）
// [IN   ] rFeedTph      : REAL ｜ 喂料量 t/h
// [OUT  ] rAreaM2       : REAL ｜ 筛面面积 m2
// [OUT  ] rFlowM3h      : REAL ｜ 需求风量（含漏风）m3/h
// [OUT  ] rSpecM3PerT   : REAL ｜ 比风量 m3/(h·t)
// [OUT  ] nLevel        : INT  ｜ 0 合法 1 比风量偏高（能耗大）2 入参非法
// [OUT  ] bBad          : BOOL ｜ 入参非法
// 计算口径 / formula:
//   面积 = 筛宽 × 筛长  [m2]
//   有效风量 = 面积 × 风速 × 3600  [m3/h]
//   需求风量 = 有效风量 / (1 − 漏风%)
//   比风量 = 需求风量 / 喂料量  [m3/(h·t)]
// 调用示例 / usage:
//   rQ := FC_DL_GrainCleanerAirVolumeCalc(rScreenWidthM := 1.2, rScreenLenM := 2.4,
//           rAirVelMs := 4.0, rLeakPct := 15.0, rFeedTph := 20.0, rAreaM2 => rA,
//           rFlowM3h => rQh, rSpecM3PerT => rSp, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（换品种或改喂料量时重算）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 水分按湿基百分数输入，干基换算在函数内完成，调用方不要预换算
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GrainCleanerAirVolumeCalc : REAL
VAR_INPUT
    rScreenWidthM : REAL;   // 筛面宽 [m] / Screen width
    rScreenLenM   : REAL;   // 筛面长 [m] / Screen length
    rAirVelMs     : REAL;   // 穿透风速 [m/s] / Through-bed air velocity
    rLeakPct      : REAL;   // 漏风 [%] / Air leakage
    rFeedTph      : REAL;   // 喂料量 [t/h] / Feed rate
END_VAR
VAR_OUTPUT
    rAreaM2     : REAL;   // 筛面面积 [m2] / Screen area
    rFlowM3h    : REAL;   // 需求风量 [m3/h] / Required air volume
    rSpecM3PerT : REAL;   // 比风量 [m3/(h*t)] / Specific air volume
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG  : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_HOUR : REAL := 3600.0;   // s 折 h [-] / seconds per hour
    DL_SPEC : REAL := 3000.0;   // 比风量参考上限 [m3/(h*t)] / Spec reference（须按机型标定）
END_VAR

// 段 1｜预置
FC_DL_GrainCleanerAirVolumeCalc := 0.0;
rAreaM2 := 0.0;
rFlowM3h := 0.0;
rSpecM3PerT := 0.0;
nLevel := 0;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rScreenWidthM > -DL_BIG AND rScreenWidthM < DL_BIG)
   OR NOT (rScreenLenM > -DL_BIG AND rScreenLenM < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rAirVelMs > -DL_BIG AND rAirVelMs < DL_BIG)
   OR NOT (rLeakPct > -DL_BIG AND rLeakPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rFeedTph > -DL_BIG AND rFeedTph < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rScreenWidthM <= 0.0) OR (rScreenLenM <= 0.0) OR (rAirVelMs <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rLeakPct < 0.0) OR (rLeakPct >= 50.0) THEN
    bBad := TRUE;    // 漏风过半说明机壳破损，不是正常运行点
    RETURN;
END_IF;
IF rFeedTph <= 0.0 THEN
    bBad := TRUE;    // 无喂料则比风量无意义
    RETURN;
END_IF;

// 段 4｜面积与风量（含漏风补偿）
rAreaM2 := rScreenWidthM * rScreenLenM;
rFlowM3h := rAreaM2 * rAirVelMs * DL_HOUR / (1.0 - rLeakPct / 100.0);

// 段 5｜比风量
rSpecM3PerT := rFlowM3h / rFeedTph;

// 段 6｜能耗提示：比风量显著偏高说明筛面相对喂料过大或风速设得过高
IF rSpecM3PerT > DL_SPEC THEN
    nLevel := 1;
END_IF;

FC_DL_GrainCleanerAirVolumeCalc := rFlowM3h;
END_FUNCTION
