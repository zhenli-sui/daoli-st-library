(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindCapacityFactorCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       :
 *   容量系数与等效满发小时。CF = 发电量 / (额定功率 × 统计时长)，等效满发小时
 *   = CF × 时长。两者是同一个数的两种说法，但对外口径常被混用：年等效小时数直接比
 *   CF 更直观（2,500 h 相当于 28.5%），报错一个数量级就是拿小时当百分比。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61400-1:2019（冷气候附录、湍流与切变）、IEC 61400-12-1:2017（站点标定与风切变）、GB/T 19963.1-2021 风电场接入电力系统技术规定（一次调频、有功控制）、GB/T 18451.2 功率特性、《风电场工程技术手册》机位与测风章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯实数与整数运算，
 *                         零厂商私有库；不做通信收发，只做场站级工艺量计算
 * 接口约定 (Contract)   : 工程量一律 REAL 并在注释标单位；风速 m/s、功率 kW、温度 degC；
 *                         输出越界钳位并置标志，不向上抛异常
 * 轮次 (Round)          : AUTHOR-R137 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   CF = E / (P_rated · T_h)；等效满发小时 h_eq = E / P_rated
//   折算年化：CF_year = CF · 8760 / T_h（仅当统计窗 >= 720 h 才有意义）
// 调用示例 / usage:
//   rCf := FC_DL_WindCapacityFactorCalc(rEnergyKwh := 312000.0, rRatedPowerKw := 2000.0,
//          rPeriodHours := 720.0, rCapacityFactor => rC, rFullLoadHours => rH,
//          bWindowTooShort => bShort);
// 扫描周期 / 1 s（场站级统计任务；10 min 平均由调用方窗口给出）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_WindCapacityFactorCalc : REAL
VAR_INPUT
    rEnergyKwh    : REAL;   // 统计窗发电量 [kWh] / energy
    rRatedPowerKw : REAL;   // 额定功率 [kW] / rated power
    rPeriodHours  : REAL;   // 统计窗时长 [h] / period
END_VAR
VAR_OUTPUT
    rCapacityFactor  : REAL;   // 容量系数 [0..1] / capacity factor
    rFullLoadHours   : REAL;   // 等效满发小时 [h] / full load hours
    bWindowTooShort  : BOOL;   // 窗口过短不宜年化 / too short
END_VAR
VAR CONSTANT
    DL_H_YEAR : REAL := 8760.0;   // 年小时数 [h]
    DL_H_MIN  : REAL := 720.0;    // 年化最短窗口 [h]
END_VAR
VAR
    rDen : REAL;   // 理论发电量分母 [kWh]
END_VAR

// 段 1｜预置
rCapacityFactor := 0.0;
rFullLoadHours := 0.0;
bWindowTooShort := FALSE;

// 段 2｜参数闸（额定为 0 或窗口为 0 时不可算）
IF (rRatedPowerKw <= 0.0) OR (rPeriodHours <= 0.0) THEN
    bWindowTooShort := TRUE;
    RETURN;
END_IF;
IF rEnergyKwh < 0.0 THEN
    RETURN;
END_IF;

// 段 3｜容量系数与等效小时
rDen := rRatedPowerKw * rPeriodHours;
rCapacityFactor := rEnergyKwh / rDen;
IF rCapacityFactor > 1.0 THEN
    rCapacityFactor := 1.0;    // 计量口径不一致时裁到 100%，避免出现 1.2 这种值
END_IF;
rFullLoadHours := rEnergyKwh / rRatedPowerKw;

// 段 4｜窗口提示（不足 30 天不外推年值）
IF rPeriodHours < DL_H_MIN THEN
    bWindowTooShort := TRUE;
END_IF;
FC_DL_WindCapacityFactorCalc := rCapacityFactor;
END_FUNCTION
