(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindFrequencyDroopSupportCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       :
 *   一次调频有功增量（下垂控制）。电网频率偏离死区后，机组按调差率增加或减少有功：
 *   dP = -P_rated · (df / f_n) / droop。死区 ±0.03 Hz、调差率 2%~10%、限幅 ±10% Pn
 *   是 GB/T 19963.1 的常规要求。现场常见错误是把 droop 当百分数直接乘（写成 5 而不是
 *   0.05），增量被放大 100 倍，一次扰动就把机组顶到功率限值。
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
//   df = f_meas - f_nom；|df| <= deadband 时 dP = 0
//   dP = -P_rated · (df / f_nom) / droop，再按 ±limit_pct·P_rated 限幅
//   低频（df<0）增发为正，高频减发为负
// 调用示例 / usage:
//   rDp := FC_DL_WindFrequencyDroopSupportCalc(rFreqHz := 49.80, rNominalHz := 50.0,
//          rRatedPowerKw := 2000.0, rDroopPu := 0.05, rDeadbandHz := 0.03,
//          rLimitPct := 10.0, rDeltaPowerKw => rD, bActive => bAct, bClipped => bClip);
// 扫描周期 / 1 s（场站级统计任务；10 min 平均由调用方窗口给出）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_WindFrequencyDroopSupportCalc : REAL
VAR_INPUT
    rFreqHz      : REAL;   // 实测电网频率 [Hz] / grid frequency
    rNominalHz   : REAL;   // 额定频率 [Hz]，我国 50
    rRatedPowerKw: REAL;   // 机组额定有功 [kW] / rated power
    rDroopPu     : REAL;   // 调差率 [p.u.]，0.02~0.10
    rDeadbandHz  : REAL;   // 频率死区 [Hz] / deadband
    rLimitPct    : REAL;   // 增量限幅 [%Pn] / delta limit
END_VAR
VAR_OUTPUT
    rDeltaPowerKw : REAL;   // 有功增量 [kW]，正为增发 / delta power
    bActive       : BOOL;   // 已出死区 / active
    bClipped      : BOOL;   // 触限幅 / clipped
END_VAR
VAR CONSTANT
    DL_100 : REAL := 100.0;
END_VAR
VAR
    rDf   : REAL;   // 频差 [Hz]
    rLim  : REAL;   // 限幅值 [kW]
    rDp   : REAL;   // 未限幅增量 [kW]
END_VAR

// 段 1｜预置
rDeltaPowerKw := 0.0;
bActive := FALSE;
bClipped := FALSE;

// 段 2｜参数闸
IF (rNominalHz <= 0.0) OR (rRatedPowerKw <= 0.0) OR (rDroopPu <= 0.0) THEN
    RETURN;
END_IF;

// 段 3｜频差与死区
rDf := rFreqHz - rNominalHz;
IF ABS(rDf) <= rDeadbandHz THEN
    RETURN;    // 死区内不参与调频
END_IF;
bActive := TRUE;

// 段 4｜下垂增量与限幅
rDp := -rRatedPowerKw * (rDf / rNominalHz) / rDroopPu;
rLim := rRatedPowerKw * rLimitPct / DL_100;
IF rDp > rLim THEN
    rDp := rLim;
    bClipped := TRUE;
ELSIF rDp < -rLim THEN
    rDp := -rLim;
    bClipped := TRUE;
END_IF;
rDeltaPowerKw := rDp;
FC_DL_WindFrequencyDroopSupportCalc := rDp;
END_FUNCTION
