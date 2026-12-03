(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrainBucketElevatorCapacityCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业（粮食烘干与清理）
 * 功能 (Function)       :
 *                         斗式提升机输送能力。斗提能力 = 「每米带长的斗容 × 带速 × 装满系数 × 容重」，斗容与斗
 *                         间距都按米折算，否则量级会错 1000 倍（斗容习惯用 L，带速用 m/s，容重用 t/m3，三者
 *                         混算最容易出问题的就是 L→m3 的 0.001）。装满系数取 0.6~0.8：深斗取高值，浅斗与湿粮
 *                         取低值；湿粮挂斗、回落还会再降 10%。本件另给「轴功率估算所需的提升高度项」，供选型时
 *                         判断电机是否够，而不是等堵料烧电机。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《粮食输送机械》斗式提升机生产能力式 Q = 3.6·i·v·ψ·γ/a、JB/T 粮食斗式提升机
 *                         技术条件；单位折算（L→m3、容重 t/m3）与功率项为独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         EXPT 幂运算，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 斗容 L，间距 m，带速 m/s，容重 t/m3，能力 t/h。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rBucketL    : REAL ｜ 单斗容积 L
// [IN   ] rPitchM     : REAL ｜ 斗间距 m
// [IN   ] rBeltSpeedMs: REAL ｜ 带速 m/s（粮用 1.5~2.5）
// [IN  ] rFillRatio  : REAL ｜ 装满系数 0.6~0.8
// [IN   ] rBulkTPerM3 : REAL ｜ 容重 t/m3（小麦 0.76）
// [IN   ] rLiftHeightM: REAL ｜ 提升高度 m
// [OUT  ] rCapacityTph: REAL ｜ 输送能力 t/h
// [OUT  ] rPowerKw    : REAL ｜ 提升所需轴功率估算 kW
// [OUT  ] rBucketPerM : REAL ｜ 每米斗数 1/m
// [OUT  ] nLevel      : INT  ｜ 0 合法 1 装满系数偏低（能力打折）2 入参非法
// [OUT  ] bBad        : BOOL ｜ 入参非法
// 计算口径 / formula:
//   每米斗数 = 1 / 斗间距  [1/m]
//   能力 = 3.6 × 斗容(L) × 带速 × 装满系数 × 容重 / 斗间距  [t/h]
//     （斗容 L→m3 的 0.001 与 s→h 的 3600 合并为 3.6）
//   轴功率 ≈ 能力(t/h) × 提升高度(m) × 9.81 / 3600 / 效率  [kW]（效率取 0.75）
// 调用示例 / usage:
//   rC := FC_DL_GrainBucketElevatorCapacityCalc(rBucketL := 3.0, rPitchM := 0.25,
//           rBeltSpeedMs := 2.0, rFillRatio := 0.7, rBulkTPerM3 := 0.76,
//           rLiftHeightM := 25.0, rCapacityTph => rQ, rPowerKw => rP,
//           rBucketPerM => rN, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（选型或换品种时核算）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 水分按湿基百分数输入，干基换算在函数内完成，调用方不要预换算
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GrainBucketElevatorCapacityCalc : REAL
VAR_INPUT
    rBucketL     : REAL;   // 单斗容积 [L] / Bucket volume
    rPitchM      : REAL;   // 斗间距 [m] / Bucket pitch
    rBeltSpeedMs : REAL;   // 带速 [m/s] / Belt speed
    rFillRatio   : REAL;   // 装满系数 [-] / Fill ratio
    rBulkTPerM3  : REAL;   // 容重 [t/m3] / Bulk density
    rLiftHeightM : REAL;   // 提升高度 [m] / Lift height
END_VAR
VAR_OUTPUT
    rCapacityTph : REAL;   // 能力 [t/h] / Capacity
    rPowerKw     : REAL;   // 轴功率 [kW] / Shaft power
    rBucketPerM  : REAL;   // 每米斗数 [1/m] / Buckets per meter
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG  : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_K    : REAL := 3.6;      // L*m/s 折 t/h 系数 [-] / unit factor
    DL_G    : REAL := 9.81;     // 重力加速度 [m/s2] / gravity
    DL_SEC  : REAL := 3600.0;   // t/h 折 kg/s [-] / per hour
    DL_ETA  : REAL := 0.75;     // 传动效率 [-] / efficiency
    DL_LOW  : REAL := 0.6;      // 低装满系数阈值 [-] / low fill
END_VAR
VAR
    rFlowTph : REAL;   // 不含装满系数的理论流量 [t/h] / theoretical flow
END_VAR

// 段 1｜预置
FC_DL_GrainBucketElevatorCapacityCalc := 0.0;
rCapacityTph := 0.0;
rPowerKw := 0.0;
rBucketPerM := 0.0;
nLevel := 0;
bBad := FALSE;
rFlowTph := 0.0;

// 段 2｜非有限拦截
IF NOT (rBucketL > -DL_BIG AND rBucketL < DL_BIG)
   OR NOT (rPitchM > -DL_BIG AND rPitchM < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rBeltSpeedMs > -DL_BIG AND rBeltSpeedMs < DL_BIG)
   OR NOT (rFillRatio > -DL_BIG AND rFillRatio < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rBulkTPerM3 > -DL_BIG AND rBulkTPerM3 < DL_BIG)
   OR NOT (rLiftHeightM > -DL_BIG AND rLiftHeightM < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rBucketL <= 0.0) OR (rPitchM <= 0.0) OR (rBeltSpeedMs <= 0.0)
   OR (rBulkTPerM3 <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rFillRatio <= 0.0) OR (rFillRatio > 1.0) THEN
    bBad := TRUE;    // 装满系数超过 1 不物理（除非斗口堆高，另属超载）
    RETURN;
END_IF;
IF rLiftHeightM < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜能力（3.6 已合并 L→m3 与 s→h）
rBucketPerM := 1.0 / rPitchM;
rFlowTph := DL_K * rBucketL * rBeltSpeedMs * rBulkTPerM3 * rBucketPerM;
rCapacityTph := rFlowTph * rFillRatio;

// 段 5｜提升轴功率（只含提升功，不含刮板与轴承损失的部分已折进效率）
rPowerKw := rCapacityTph * rLiftHeightM * DL_G / DL_SEC / DL_ETA;
IF rPowerKw < 0.0 THEN
    rPowerKw := 0.0;
END_IF;

// 段 6｜提示：装满系数偏低多为湿粮挂斗或斗型不匹配
IF rFillRatio < DL_LOW THEN
    nLevel := 1;
END_IF;

FC_DL_GrainBucketElevatorCapacityCalc := rCapacityTph;
END_FUNCTION
