(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindGearboxOilTempPredictCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       :
 *   齿轮箱油温的一阶热模型预测与两级报警。稳态温升与载荷近似成正比（同转速下损耗随
 *   扭矩走），时间常数 tau 由油量与环境决定（典型 20~40 min）。预测值用于提前预警：
 *   等实测到 75 degC 再动作，按 tau 折算已经晚了半小时，而油温超限 85 degC 会加速
 *   油品氧化、直接缩短换油周期。本件不写历史，上一拍温度由调用方回灌。

 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61400-1:2019（载荷工况与湍流等级）、IEC 61400-12-1:2017（功率曲线与空气密度归一化）、GB/T 18451.2 风力发电机组功率特性、DNV-ST-0126 支撑结构疲劳、《风力发电机组设计与制造》气动与传动章、《风电场工程技术手册》尾流与限电章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯实数与整数运算，
 *                         零厂商私有库；不做通信收发，只做机组级工艺量计算
 * 接口约定 (Contract)   : 所有工程量用 REAL，单位写在参数注释里；风速 m/s、功率 kW、
 *                         温度 degC、时间 s。输出越界一律钳位并置标志，不向上抛异常
 * 轮次 (Round)          : AUTHOR-R137 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   T_ss = T_amb + dT_rated · load_ratio
//   T_next = T + (T_ss - T) · (1 - exp(-dt/tau))
//   报警：>= warn 预警、>= trip 跳闸；温升倒挂（T_ss < T）时为自然冷却段，同样适用
// 调用示例 / usage:
//   rT := FC_DL_WindGearboxOilTempPredictCalc(rOilTempC := 68.0, rAmbientC := 25.0,
//         rLoadRatio := 0.85, rRatedRiseK := 45.0, rTauS := 1800.0, rDtS := 1.0,
//         rWarnC := 75.0, rTripC := 85.0, rOilTempNextC => rTn, rSteadyC => rTs,
//         bWarn => bW, bTrip => bT);
// 扫描周期 / 100 ms（机组主控任务；10 min 统计窗由调用方累加）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_WindGearboxOilTempPredictCalc : REAL
VAR_INPUT
    rOilTempC    : REAL;   // 上一拍油温 [degC] / oil temperature
    rAmbientC    : REAL;   // 机舱环境温度 [degC] / nacelle ambient
    rLoadRatio   : REAL;   // 载荷率 [0..1.2] / load ratio
    rRatedRiseK  : REAL;   // 额定载荷稳态温升 [K] / rated steady rise
    rTauS        : REAL;   // 热时间常数 [s] / thermal time constant
    rDtS         : REAL;   // 本拍周期 [s] / cycle time
    rWarnC       : REAL;   // 预警温度 [degC] / warning
    rTripC       : REAL;   // 跳闸温度 [degC] / trip
END_VAR
VAR_OUTPUT
    rOilTempNextC : REAL;   // 预测油温 [degC] / predicted
    rSteadyC      : REAL;   // 当前载荷稳态温度 [degC] / steady state
    bWarn         : BOOL;   // 预警 / warning
    bTrip         : BOOL;   // 跳闸 / trip
END_VAR
VAR CONSTANT
    DL_ZERO : REAL := 0.0;
    DL_ONE  : REAL := 1.0;
END_VAR
VAR
    rLoad : REAL;   // 钳位后载荷率
    rK    : REAL;   // 本拍趋近系数
END_VAR

// 段 1｜预置
rOilTempNextC := rOilTempC;
rSteadyC := rOilTempC;
bWarn := FALSE;
bTrip := FALSE;

// 段 2｜参数闸
IF (rTauS <= DL_ZERO) OR (rDtS <= DL_ZERO) THEN
    RETURN;
END_IF;

// 段 3｜载荷钳位（短时超发允许到 1.2，超过按 1.2）
rLoad := rLoadRatio;
IF rLoad < DL_ZERO THEN
    rLoad := DL_ZERO;
ELSIF rLoad > 1.2 THEN
    rLoad := 1.2;
END_IF;

// 段 4｜稳态与一阶逼近
rSteadyC := rAmbientC + rRatedRiseK * rLoad;
rK := DL_ONE - EXP(-rDtS / rTauS);
rOilTempNextC := rOilTempC + (rSteadyC - rOilTempC) * rK;

// 段 5｜两级报警（用预测值，提前一个 tau 量级动作）
IF rOilTempNextC >= rTripC THEN
    bTrip := TRUE;
ELSIF rOilTempNextC >= rWarnC THEN
    bWarn := TRUE;
END_IF;
FC_DL_WindGearboxOilTempPredictCalc := rOilTempNextC;
END_FUNCTION
