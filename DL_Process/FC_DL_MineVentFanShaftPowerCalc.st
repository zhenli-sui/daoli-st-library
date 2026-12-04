(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineVentFanShaftPowerCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山井下通风
 * 功能 (Function)       :
 *   通风机轴功率、电机功率与年电耗核算。
 *   ① 轴功率公式 P = Q·h/(1000·η) 中 Q 必须是 m³/s、h 必须是 Pa：
 *      若 Q 用 m³/min 而不除 60，功率会放大 60 倍（一条 200 m³/s 的主扇
 *      会算出 12 MW，实际 200 kW）；
 *   ② 风机全压效率在 60%~85% 区间，且随工况点漂移；用铭牌最佳效率算
 *      非最佳工况点会低估 15~25%，电机选型偏小；
 *   ③ 电机功率还要乘储备系数（轴流 1.1、离心 1.15）再除传动效率，
 *      直接取轴功率当电机功率是常见漏项。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 1236-2017 第 7 章
 *                         （风机功率与效率换算）；《矿井通风与安全》第 4 章；
 *                         MT/T 421 主通风机技术条件（储备系数）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 风量 m³/s、压力 Pa、功率 kW
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rAirflow   : REAL ｜ 工况风量 m³/s
// [IN ] rPressure  : REAL ｜ 工况全压 Pa
// [IN ] rFanEff    : REAL ｜ 风机全压效率 0.60~0.85
// [IN ] rMotorEff  : REAL ｜ 电机效率 0.90~0.96
// [IN ] rReserveK  : REAL ｜ 电机储备系数（轴流 1.10、离心 1.15）
// [IN ] rHoursYear : REAL ｜ 年运行小时（连续通风 8760）
// [OUT] rShaftKW   : REAL ｜ 风机轴功率 kW
// [OUT] rMotorKW   : REAL ｜ 电机所需功率 kW
// [OUT] rMotorPick : REAL ｜ 建议选型功率 kW（按标准档向上取到 5 kW 整数倍）
// [OUT] rEnergyKWh : REAL ｜ 年电耗 kWh
// [OUT] bBad       : BOOL ｜ 入参非法
// [RET] 可用       : BOOL（非 bBad）
// 计算口径 / formula: Pshaft = Q*h/(1000*ηf)；Pmotor = Pshaft*K/ηm；E = Pmotor*T
// 调用示例 / usage:
//   bOk := FC_DL_MineVentFanShaftPowerCalc(rAirflow := 210.0, rPressure := 1800.0,
//            rFanEff := 0.78, rMotorEff := 0.94, rReserveK := 1.10,
//            rHoursYear := 8760.0, rShaftKW => rPs, rMotorKW => rPm,
//            rMotorPick => rPk, rEnergyKWh => rE, bBad => bB);
// 扫描周期 / scan:  主扇改造/调风后算一次；月报按实测风压重算
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MineVentFanShaftPowerCalc : BOOL
VAR_INPUT
    rAirflow   : REAL;   // 风量 / Airflow
    rPressure  : REAL;   // 全压 / Total pressure
    rFanEff    : REAL;   // 风机效率 / Fan efficiency
    rMotorEff  : REAL;   // 电机效率 / Motor efficiency
    rReserveK  : REAL;   // 储备系数 / Reserve factor
    rHoursYear : REAL;   // 年运行小时 / Annual hours
END_VAR
VAR_OUTPUT
    rShaftKW   : REAL;   // 轴功率 / Shaft power
    rMotorKW   : REAL;   // 电机功率 / Motor power
    rMotorPick : REAL;   // 选型功率 / Selected rating
    rEnergyKWh : REAL;   // 年电耗 / Annual energy
    bBad       : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rStep : REAL;        // 标准档 / Standard step
END_VAR
VAR CONSTANT
    DL_KW      : REAL := 1000.0;   // W → kW
    DL_STEP    : REAL := 5.0;      // 选型档 5 kW
END_VAR

FC_DL_MineVentFanShaftPowerCalc := FALSE;
rShaftKW := 0.0; rMotorKW := 0.0; rMotorPick := 0.0; rEnergyKWh := 0.0; bBad := FALSE;

// 段 1｜入参校验：效率必须在 (0,1]，否则除零或放大
IF (rAirflow <= 0.0) OR (rPressure <= 0.0) OR (rFanEff <= 0.0) OR (rFanEff > 1.0) OR
   (rMotorEff <= 0.0) OR (rMotorEff > 1.0) OR (rReserveK < 1.0) OR
   (rHoursYear < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜轴功率：Q 已是 m³/s
rShaftKW := rAirflow * rPressure / (DL_KW * rFanEff);

// 段 3｜电机功率：储备系数与传动效率
rMotorKW := rShaftKW * rReserveK / rMotorEff;

// 段 4｜选型功率向上取到 5 kW 整数倍
rStep := DL_STEP;
rMotorPick := REAL_TO_INT(rMotorKW / rStep) * rStep;
IF rMotorPick < rMotorKW THEN
    rMotorPick := rMotorPick + rStep;
END_IF;
IF rMotorPick < rStep THEN
    rMotorPick := rStep;
END_IF;

// 段 5｜年电耗按电机输入功率计
rEnergyKWh := rMotorKW * rHoursYear;

FC_DL_MineVentFanShaftPowerCalc := TRUE;
END_FUNCTION
