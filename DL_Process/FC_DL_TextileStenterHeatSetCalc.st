(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TextileStenterHeatSetCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·纺织（定型）
 * 功能 (Function)       : 热定型驻留时间与热负荷核算。驻留时间 = 定型区长度/车速，是热定型
 *                         效果的第一决定量（温度够但时间不足同样定型不良）；热负荷按织物
 *                         升温显热 + 含水蒸发潜热估算，用于判断定型机加热能力是否够。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据涤纶热定型 170~200 ℃/20~40 s 工艺窗口
 *                         与织物比热 1.5 kJ/(kg·K)、水蒸发潜热 2450 kJ/kg；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用实数运算。
 * 接口约定 (Contract)   : 长度 m、车速 m/min、克重 g/m²、幅宽 m、含水率 %（对干重）。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rZoneLenM   : REAL ｜ 定型区长度 m
// [IN   ] rSpeedMpm   : REAL ｜ 车速 m/min
// [IN   ] rFabricGsm  : REAL ｜ 织物克重 g/m²
// [IN   ] rWidthM     : REAL ｜ 幅宽 m
// [IN   ] rMoistPct   : REAL ｜ 含水率 %
// [IN   ] rInTempC    : REAL ｜ 进布温度 ℃
// [IN   ] rSetTempC   : REAL ｜ 定型温度 ℃
// [IN   ] rMinDwellS  : REAL ｜ 最短驻留时间 s
// [OUT  ] rDwellS     : REAL ｜ 驻留时间 s
// [OUT  ] rMassFlowKgs: REAL ｜ 干织物质量流量 kg/s
// [OUT  ] rHeatKw     : REAL ｜ 所需热功率 kW
// [OUT  ] nLevel      : INT  ｜ 0 正常 1 驻留不足 2 温度不足
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] 驻留时间 s  : REAL
// 计算口径 / formula: dwell = L/v×60；m_dot = gsm·W·v/60/1000；Q = m_dot·(cp·ΔT + w·Lv)
// 调用示例 / usage:
//   rT := FC_DL_TextileStenterHeatSetCalc(rZoneLenM := 24.0, rSpeedMpm := 45.0,
//   rFabricGsm := 180.0, rWidthM := 1.8, rMoistPct := 60.0, rInTempC := 30.0,
//   rSetTempC := 190.0, rMinDwellS := 25.0, rDwellS => rT, rMassFlowKgs => rM,
//   rHeatKw => rQ, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  1 s 周期；纯代数
// 运行环境 / env:   IEC 61131-3 标准 ST；温度低于工艺下限单列等级，不与驻留不足混报
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TextileStenterHeatSetCalc : REAL
VAR_INPUT
    rZoneLenM   : REAL;   // 定型区长度 [m] / Setting zone length [m]
    rSpeedMpm   : REAL;   // 车速 [m/min] / Line speed [m/min]
    rFabricGsm  : REAL;   // 克重 [g/m2] / Fabric weight [g/m2]
    rWidthM     : REAL;   // 幅宽 [m] / Fabric width [m]
    rMoistPct   : REAL;   // 含水率 [%] / Moisture content [%]
    rInTempC    : REAL;   // 进布温度 [C] / Inlet temperature [C]
    rSetTempC   : REAL;   // 定型温度 [C] / Setting temperature [C]
    rMinDwellS  : REAL;   // 最短驻留 [s] / Minimum dwell [s]
END_VAR
VAR_OUTPUT
    rDwellS      : REAL;   // 驻留时间 [s] / Dwell time [s]
    rMassFlowKgs : REAL;   // 质量流量 [kg/s] / Dry mass flow [kg/s]
    rHeatKw      : REAL;   // 热功率 [kW] / Heat power [kW]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rDT     : REAL;        // 温升 [K] / Temperature rise [K]
    rLatent : REAL;        // 蒸发项 [kJ/kg] / Latent term [kJ/kg]
    rPerKg  : REAL;        // 每 kg 需热 [kJ/kg] / Heat per kg [kJ/kg]
END_VAR
VAR CONSTANT
    DL_EPS   : REAL := 1.0E-9;   // 分母零闸 [-] / Division-zero gate
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_CP    : REAL := 1.5;      // 织物比热 [kJ/(kg·K)] / Fabric specific heat
    DL_LV    : REAL := 2450.0;   // 水蒸发潜热 [kJ/kg] / Latent heat of water
    DL_TMIN  : REAL := 170.0;    // 涤纶定型温度下限 [C] / PET setting lower limit
END_VAR

FC_DL_TextileStenterHeatSetCalc := 0.0;
rDwellS := 0.0;
rMassFlowKgs := 0.0;
rHeatKw := 0.0;
nLevel := 0;
bBad := FALSE;

IF NOT (rZoneLenM > -DL_BIG AND rZoneLenM < DL_BIG)
   OR NOT (rSpeedMpm > -DL_BIG AND rSpeedMpm < DL_BIG)
   OR NOT (rFabricGsm > -DL_BIG AND rFabricGsm < DL_BIG)
   OR NOT (rWidthM > -DL_BIG AND rWidthM < DL_BIG)
   OR NOT (rMoistPct > -DL_BIG AND rMoistPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF (rZoneLenM <= 0.0) OR (rSpeedMpm <= DL_EPS) OR (rFabricGsm <= 0.0) OR (rWidthM <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rMoistPct < 0.0) OR (rMoistPct > 300.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rSetTempC <= rInTempC THEN
    // 定型温度不高于进布温度，热负荷计算失去意义
    bBad := TRUE;
    RETURN;
END_IF;

rDwellS := rZoneLenM / rSpeedMpm * 60.0;                    // m / (m/min) × 60 = s
rMassFlowKgs := rFabricGsm * rWidthM * rSpeedMpm / 60.0 / 1000.0;   // g/m2·m·m/min → kg/s

rDT := rSetTempC - rInTempC;
rLatent := rMoistPct / 100.0 * DL_LV;                        // 含水率对干重的比例
rPerKg := DL_CP * rDT + rLatent;                             // kJ/kg
rHeatKw := rMassFlowKgs * rPerKg;                            // kg/s × kJ/kg = kW

// 分级：温度不足是根因，优先报；温度达标但驻留不足同样定型不良
IF rSetTempC < DL_TMIN THEN
    nLevel := 2;
ELSIF rDwellS < rMinDwellS THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_TextileStenterHeatSetCalc := rDwellS;
END_FUNCTION
