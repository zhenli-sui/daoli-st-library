(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementGrateCoolerHeatRecovery
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥（篦冷机热回收）
 * 功能 (Function)       : 篦冷机热回收率核算（显热口径）。熟料出窑约 1350~1400°C，
 *                         这部分显热是窑系统热效率的命门：回收进二次风/三次风的比例
 *                         直接决定单位热耗。回收率 = 空气带走热 / 熟料带入热，
 *                         分母必须用**入篦冷机温度减基准温度**（不是减环境温度就完事，
 *                         基准要与热平衡表一致，一般取 0°C 或 20°C 并全程统一）。
 *                         高于 100% 在物理上不可能，出现即说明流量或温度测点错位，
 *                         必须判非法而不是截断到 100%——截断会把仪表故障洗成"优秀"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 26281 水泥回转窑热平衡、
 *                         热效率与综合能耗计算方法；篦冷机热回收率定义与越界拦截为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 熟料 t/h，风量 Nm³/h，温度 °C，热量 kW。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rClinkerTph : REAL ｜ 熟料产量 t/h
// [IN   ] rInTempC    : REAL ｜ 入篦冷机熟料温度 °C
// [IN   ] rRefTempC   : REAL ｜ 热平衡基准温度 °C（与全厂热平衡表一致）
// [IN   ] rSecNm3h   : REAL ｜ 二次风量 Nm³/h
// [IN   ] rSecTempC  : REAL ｜ 二次风温度 °C
// [IN   ] rTerNm3h   : REAL ｜ 三次风量 Nm³/h
// [IN   ] rTerTempC  : REAL ｜ 三次风温度 °C
// [OUT  ] rQinKw     : REAL ｜ 熟料带入热 kW
// [OUT  ] rQairKw    : REAL ｜ 空气带走热 kW
// [OUT  ] rRecoveryPct: REAL ｜ 热回收率 %
// [OUT  ] nLevel     : INT  ｜ 0 正常 1 偏低 2 严重偏低或数据非法
// [OUT  ] bBad       : BOOL ｜ 入参非法
// [RET  ] 热回收率   : REAL ｜ %，非法时返回 -1.0
// 计算口径 / formula:
//   Qin=产量×1000/3600×1.05×(Tin−Tref)；Qair=Σ风量/3600×1.30×(T风−Tref)
//   回收率=Qair/Qin×100
// 调用示例 / usage:
//   rR := FC_DL_CementGrateCoolerHeatRecovery(rClinkerTph := 200.0, rInTempC := 1370.0,
//           rRefTempC := 20.0, rSecNm3h := 78000.0, rSecTempC := 1050.0,
//           rTerNm3h := 45000.0, rTerTempC := 880.0,
//           rQinKw => rQi, rQairKw => rQa, rRecoveryPct => rRp,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 慢周期（30~60 s；风温风量本身滞后大，秒级刷新无意义）
// 运行环境 / env:   IEC 61131-3 标准 ST；比热取常数口径（熟料 1.05、空气 1.30 kJ/(kg·K)），
//                   高精度热平衡须用变比热积分另件
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementGrateCoolerHeatRecovery : REAL
VAR_INPUT
    rClinkerTph : REAL;   // 熟料产量 [t/h] / Clinker rate [t/h]
    rInTempC    : REAL;   // 入篦冷机温度 [C] / Inlet clinker temperature [C]
    rRefTempC   : REAL;   // 基准温度 [C] / Reference temperature [C]
    rSecNm3h    : REAL;   // 二次风量 [Nm3/h] / Secondary air flow [Nm3/h]
    rSecTempC   : REAL;   // 二次风温 [C] / Secondary air temperature [C]
    rTerNm3h    : REAL;   // 三次风量 [Nm3/h] / Tertiary air flow [Nm3/h]
    rTerTempC   : REAL;   // 三次风温 [C] / Tertiary air temperature [C]
END_VAR
VAR_OUTPUT
    rQinKw       : REAL;   // 带入热 [kW] / Heat input [kW]
    rQairKw      : REAL;   // 回收热 [kW] / Heat recovered [kW]
    rRecoveryPct : REAL;   // 回收率 [%] / Recovery [%]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rMassKgS  : REAL;   // 熟料质量流 [kg/s] / Clinker mass flow [kg/s]
    rSecNm3s  : REAL;   // 二次风体积流 [Nm3/s] / Secondary air flow [Nm3/s]
    rTerNm3s  : REAL;   // 三次风体积流 [Nm3/s] / Tertiary air flow [Nm3/s]
    rDTin     : REAL;   // 熟料温差 [K] / Clinker delta T [K]
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_CP_CL : REAL := 1.05;     // 熟料比热 [kJ/(kg*K)] / Clinker specific heat
    DL_CP_AIR: REAL := 1.30;     // 空气比热 [kJ/(Nm3*K)] / Air volumetric heat
    DL_REC_OK: REAL := 70.0;     // 回收率合格 [%] / Recovery pass
    DL_REC_WN: REAL := 55.0;     // 回收率下限 [%] / Recovery floor
END_VAR

// 段 1｜预置
FC_DL_CementGrateCoolerHeatRecovery := -1.0;
rQinKw := 0.0;
rQairKw := 0.0;
rRecoveryPct := 0.0;
nLevel := 0;
bBad := FALSE;
rMassKgS := 0.0;
rSecNm3s := 0.0;
rTerNm3s := 0.0;
rDTin := 0.0;

// 段 2｜非有限拦截
IF NOT (rClinkerTph > -DL_BIG AND rClinkerTph < DL_BIG)
   OR NOT (rInTempC > -DL_BIG AND rInTempC < DL_BIG)
   OR NOT (rRefTempC > -DL_BIG AND rRefTempC < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rSecNm3h > -DL_BIG AND rSecNm3h < DL_BIG)
   OR NOT (rSecTempC > -DL_BIG AND rSecTempC < DL_BIG)
   OR NOT (rTerNm3h > -DL_BIG AND rTerNm3h < DL_BIG)
   OR NOT (rTerTempC > -DL_BIG AND rTerTempC < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：产量为正；风量非负；入窑温度须高于基准
IF (rClinkerTph <= DL_EPS) OR (rSecNm3h < 0.0) OR (rTerNm3h < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
rDTin := rInTempC - rRefTempC;
IF rDTin <= 0.0 THEN
    bBad := TRUE;   // 入料温度低于基准，热平衡符号反了
    RETURN;
END_IF;

// 段 4｜带入热（t/h→kg/s 用 /3.6）
rMassKgS := rClinkerTph / 3.6;
rQinKw := rMassKgS * DL_CP_CL * rDTin;
IF rQinKw <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 5｜回收热：风量按标况体积×比热，温差不低于 0（风温低于基准时该支为 0）
rSecNm3s := rSecNm3h / 3600.0;
rTerNm3s := rTerNm3h / 3600.0;
rQairKw := 0.0;
IF rSecTempC > rRefTempC THEN
    rQairKw := rQairKw + rSecNm3s * DL_CP_AIR * (rSecTempC - rRefTempC);
END_IF;
IF rTerTempC > rRefTempC THEN
    rQairKw := rQairKw + rTerNm3s * DL_CP_AIR * (rTerTempC - rRefTempC);
END_IF;

// 段 6｜回收率与分级（>100% 物理不可能，判非法不截断）
rRecoveryPct := rQairKw / rQinKw * 100.0;
IF rRecoveryPct > 100.0 THEN
    bBad := TRUE;   // 流量或温度测点错位，数据不可用
    nLevel := 2;
    FC_DL_CementGrateCoolerHeatRecovery := rRecoveryPct;   // 回原值供诊断
    RETURN;
END_IF;
IF rRecoveryPct >= DL_REC_OK THEN
    nLevel := 0;
ELSIF rRecoveryPct >= DL_REC_WN THEN
    nLevel := 1;
ELSE
    nLevel := 2;
END_IF;

FC_DL_CementGrateCoolerHeatRecovery := rRecoveryPct;
END_FUNCTION
