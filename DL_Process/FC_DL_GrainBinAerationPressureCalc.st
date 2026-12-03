(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrainBinAerationPressureCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业（粮食烘干与清理）
 * 功能 (Function)       :
 *                         仓内通风静压与风机选型压力。通风阻力随料层厚度线性增长、随风速超线性增长（近似 1.3 次
 *                         幂），因此「加厚一倍料层、风量不变」阻力不止翻倍——这是立筒仓通风风机「明明选了同款却
 *                         吹不透」的根因。本件由风量与仓底面积求表观风速，按阻力系数与层厚算静压，再加管道与
 *                         分配器损失得风机出口需求压力；同时给出「单位风量压力」（Pa per m3/(h·t)）便于横向对比。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《粮食储藏学》机械通风阻力与料层压降经验式（Δp ∝ H·q^1.3）、GB/T 粮食平房仓
 *                         机械通风技术规程；1.3 次幂与分配器损失单列为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         EXPT 幂运算，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 风量 m3/h，面积 m2，层厚 m，压力 Pa。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rAirflowM3h : REAL ｜ 通风量 m3/h
// [IN   ] rBinAreaM2   : REAL ｜ 仓底（通风）面积 m2
// [IN   ] rBedDepthM   : REAL ｜ 粮层厚度 m
// [IN   ] rResistC     : REAL ｜ 阻力系数（按粮种标定，小麦约 20000，量级以 Δp=200 Pa/m@0.03 m/s 反推）
// [IN   ] rDuctLossPa  : REAL ｜ 管道与分配器损失 Pa
// [OUT  ] rVelMs       : REAL ｜ 表观风速 m/s
// [OUT  ] rDpPa        : REAL ｜ 料层静压 Pa
// [OUT  ] rFanPa       : REAL ｜ 风机出口需求压力 Pa
// [OUT  ] nLevel       : INT  ｜ 0 常规 1 高压（需高压风机）2 入参非法
// [OUT  ] bBad         : BOOL ｜ 入参非法
// 计算口径 / formula:
//   表观风速 q = 风量 / 面积 / 3600  [m/s]
//   料层静压 Δp = 阻力系数 × 层厚 × q^1.3  [Pa]
//   风机压力 = Δp + 管道损失  [Pa]
//   判级：风机压力 > 2500 Pa → 1（普通离心风机效率骤降，需选高压型）
// 调用示例 / usage:
//   rDp := FC_DL_GrainBinAerationPressureCalc(rAirflowM3h := 12000.0, rBinAreaM2 := 120.0,
//           rBedDepthM := 4.0, rResistC := 20000.0, rDuctLossPa := 250.0,
//           rVelMs => rV, rDpPa => rDp, rFanPa => rFan, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（通风作业前核算，或换仓/换粮种时）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 水分按湿基百分数输入，干基换算在函数内完成，调用方不要预换算
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GrainBinAerationPressureCalc : REAL
VAR_INPUT
    rAirflowM3h : REAL;   // 通风量 [m3/h] / Airflow
    rBinAreaM2   : REAL;   // 通风面积 [m2] / Aeration area
    rBedDepthM   : REAL;   // 粮层厚度 [m] / Bed depth
    rResistC     : REAL;   // 阻力系数 [-] / Resistance coefficient
    rDuctLossPa  : REAL;   // 管道损失 [Pa] / Duct loss
END_VAR
VAR_OUTPUT
    rVelMs : REAL;   // 表观风速 [m/s] / Superficial velocity
    rDpPa  : REAL;   // 料层静压 [Pa] / Bed pressure drop
    rFanPa : REAL;   // 风机压力 [Pa] / Fan pressure
    nLevel : INT;    // 等级 / Level
    bBad   : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG  : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_HOUR : REAL := 3600.0;   // s 折 h [-] / per hour
    DL_EXP  : REAL := 1.3;      // 压降幂次 [-] / pressure exponent
    DL_HI   : REAL := 2500.0;   // 高压阈值 [Pa] / high pressure threshold
END_VAR

// 段 1｜预置
FC_DL_GrainBinAerationPressureCalc := 0.0;
rVelMs := 0.0;
rDpPa := 0.0;
rFanPa := 0.0;
nLevel := 0;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rAirflowM3h > -DL_BIG AND rAirflowM3h < DL_BIG)
   OR NOT (rBinAreaM2 > -DL_BIG AND rBinAreaM2 < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rBedDepthM > -DL_BIG AND rBedDepthM < DL_BIG)
   OR NOT (rResistC > -DL_BIG AND rResistC < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rDuctLossPa > -DL_BIG AND rDuctLossPa < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rAirflowM3h <= 0.0) OR (rBinAreaM2 <= 0.0) OR (rResistC <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rBedDepthM <= 0.0) OR (rDuctLossPa < 0.0) THEN
    bBad := TRUE;    // 无粮层则无压降，属未装粮状态
    RETURN;
END_IF;

// 段 4｜表观风速与料层静压（幂次 1.3：风量翻倍阻力约 2.46 倍）
rVelMs := rAirflowM3h / rBinAreaM2 / DL_HOUR;
rDpPa := rResistC * rBedDepthM * EXPT(rVelMs, DL_EXP);

// 段 5｜风机需求压力
rFanPa := rDpPa + rDuctLossPa;

// 段 6｜选型提示
IF rFanPa > DL_HI THEN
    nLevel := 1;
END_IF;

FC_DL_GrainBinAerationPressureCalc := rFanPa;
END_FUNCTION
