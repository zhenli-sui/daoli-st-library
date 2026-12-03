(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperRefinerSpecificEnergy
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（打浆比能量）
 * 功能 (Function)       : 精浆机打浆比能量核算。以电机净功率（输入功率扣空载损耗）
 *                         除以绝干纤维产量，得 kWh/t 绝干浆，再与工艺设定值比对分级。
 *                         空载功率不去掉会把「开机不投浆」的损耗摊进打浆能耗，测点
 *                         漂移时比能量单向虚高，故空载值必须单独给定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《制浆造纸手册》第二册打浆章
 *                         「打浆比能耗 = 净功率 / 绝干产量」与 TAPPI T 248 游离度-
 *                         能耗相关口径；单位换算（L/min→t/h）独立推导，未复制上游实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500；只用 IEC 标准算符。
 * 接口约定 (Contract)   : 功率 kW，流量 L/min，浓度百分数；比能量 kWh/t 绝干浆。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rMotorKw    : REAL ｜ 精浆机电机输入功率 kW
// [IN   ] rNoLoadKw   : REAL ｜ 空载（无浆）功率 kW
// [IN   ] rFlowLpm    : REAL ｜ 浆料体积流量 L/min
// [IN   ] rConsPct    : REAL ｜ 浆料浓度 %（质量分数）
// [IN   ] rTargetKwhT : REAL ｜ 工艺设定比能量 kWh/t
// [OUT  ] rFiberTph   : REAL ｜ 绝干纤维产量 t/h
// [OUT  ] rSpecKwhT   : REAL ｜ 实际比能量 kWh/t
// [OUT  ] rDevKwhT    : REAL ｜ 比能量偏差 kWh/t
// [OUT  ] nLevel      : INT  ｜ 0 正常 1 预警 2 超限
// [OUT  ] bBad        : BOOL ｜ 入参非法（结果不可信）
// [RET  ] 比能量      : REAL ｜ kWh/t 绝干浆，非法时返回 -1.0
// 计算口径 / formula: 净功率=P−P0 [kW]；产量=(Q·60/1000)·ρ·c [t/h]，ρ=1.0 t/m³；
//                     E=净功率/产量 [kWh/t]
// 调用示例 / usage:
//   rE := FC_DL_PaperRefinerSpecificEnergy(rMotorKw := 1850.0, rNoLoadKw := 310.0,
//           rFlowLpm := 9500.0, rConsPct := 4.2, rTargetKwhT := 92.0,
//           rFiberTph => rFt, rSpecKwhT => rE, rDevKwhT => rDev,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  1 s 周期（打浆为慢过程，比能量按分钟窗平滑后送入）
// 运行环境 / env:   IEC 61131-3 标准 ST；不依赖厂商库；扫描周期须稳定，否则功率口径漂移
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperRefinerSpecificEnergy : REAL
VAR_INPUT
    rMotorKw    : REAL;   // 电机输入功率 [kW] / Motor input power [kW]
    rNoLoadKw   : REAL;   // 空载功率 [kW] / No-load power [kW]
    rFlowLpm    : REAL;   // 浆流量 [L/min] / Stock flow [L/min]
    rConsPct    : REAL;   // 浆浓 [%] / Stock consistency [%]
    rTargetKwhT : REAL;   // 设定比能量 [kWh/t] / Target specific energy [kWh/t]
END_VAR
VAR_OUTPUT
    rFiberTph   : REAL;   // 绝干产量 [t/h] / Bone-dry throughput [t/h]
    rSpecKwhT   : REAL;   // 实际比能量 [kWh/t] / Actual specific energy [kWh/t]
    rDevKwhT    : REAL;   // 比能量偏差 [kWh/t] / Specific energy deviation [kWh/t]
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rNetKw      : REAL;   // 净功率 [kW] / Net power [kW]
    rDevRatio   : REAL;   // 相对偏差 [-] / Relative deviation [-]
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜输出预置（先给哨兵，任何提前返回都不留旧值）
FC_DL_PaperRefinerSpecificEnergy := -1.0;
rFiberTph := 0.0;
rSpecKwhT := 0.0;
rDevKwhT := 0.0;
nLevel := 0;
bBad := FALSE;
rNetKw := 0.0;
rDevRatio := 0.0;

// 段 2｜非有限拦截（NaN/Inf 先挡，否则后续比较全假）
IF NOT (rMotorKw > -DL_BIG AND rMotorKw < DL_BIG)
   OR NOT (rNoLoadKw > -DL_BIG AND rNoLoadKw < DL_BIG)
   OR NOT (rFlowLpm > -DL_BIG AND rFlowLpm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rConsPct > -DL_BIG AND rConsPct < DL_BIG)
   OR NOT (rTargetKwhT > -DL_BIG AND rTargetKwhT < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：浓度开区间 (0,100)，设定值须正
IF rFlowLpm <= DL_EPS OR rConsPct <= 0.0 OR rConsPct >= 100.0 OR rTargetKwhT <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rMotorKw <= 0.0 OR rNoLoadKw < 0.0 OR rNoLoadKw >= rMotorKw THEN
    bBad := TRUE;   // 空载功率不小于输入功率：测点或量程错，净功率无意义
    RETURN;
END_IF;

// 段 4｜绝干产量：L/min → m³/h → t/h，再乘质量浓度
rFiberTph := (rFlowLpm * 60.0 / 1000.0) * (rConsPct / 100.0);
IF rFiberTph < DL_EPS THEN
    bBad := TRUE;   // 产量趋零时比能量会发散
    RETURN;
END_IF;

// 段 5｜比能量 = 净功率 / 绝干产量
rNetKw := rMotorKw - rNoLoadKw;
rSpecKwhT := rNetKw / rFiberTph;
rDevKwhT := rSpecKwhT - rTargetKwhT;
IF NOT (rSpecKwhT > -DL_BIG AND rSpecKwhT < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 6｜相对偏差分级（5% 预警 / 10% 超限，双侧同判）
rDevRatio := rDevKwhT / rTargetKwhT;
IF rDevRatio < 0.0 THEN
    rDevRatio := -rDevRatio;
END_IF;
IF rDevRatio >= 0.10 THEN
    nLevel := 2;
ELSIF rDevRatio >= 0.05 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_PaperRefinerSpecificEnergy := rSpecKwhT;
END_FUNCTION
