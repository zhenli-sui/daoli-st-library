(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdChainDoorInfiltrationCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·冷链与冷库
 * 功能 (Function)       :
 *   开门渗透换热的工程估算：冷热空气密度差在门洞形成重力流，等效流速按
 *      v = √(g·H·Δρ/ρ冷) 估计，乘以门面积、开启时间与流量系数（0.6）得侵入空气量，
 *      再按显热算能耗。冷库实际能耗里渗透通常占 15~30 %，且完全由开门行为决定，
 *      这是唯一"不改设备就能省"的一项。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook Refrigeration（冷库负荷与门洞渗透）、GB 50072 冷库设计规范、IARW 冷库运营指南、ISO 22005 食品链追溯、IEC 60068-2-38 温湿循环（温度完整性）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入门洞面积/高度、库内/外温度、累计开启时间；输出侵入空气量、质量、能耗与平均功率
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fDoorAreaM2    : REAL                     ｜ 门洞面积 m²
// [IN  ] fDoorHeightM   : REAL                     ｜ 门洞高度 m
// [IN  ] fTinC          : REAL                     ｜ 库内温度 °C
// [IN  ] fToutC         : REAL                     ｜ 库外温度 °C
// [IN  ] fOpenMin       : REAL                     ｜ 累计开启 min
// [OUT ] fAirM3         : REAL                     ｜ 侵入空气量 m³
// [OUT ] fMassKg        : REAL                     ｜ 侵入空气质量 kg
// [OUT ] fEnergyKwh     : REAL                     ｜ 渗透能耗 kWh
// [OUT ] fAvgKw         : REAL                     ｜ 平均热流 kW
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fRhoIn         : REAL                     ｜ 库内空气密度
// [LOC ] fRhoOut        : REAL                     ｜ 库外空气密度
// [LOC ] fVel           : REAL                     ｜ 等效流速 m/s
// 计算口径 / formula:
//   ρ = 353/(T+273.15)；v = √(9.81·H·|Δρ|/ρ内)；V = 0.6·A·v·t；Q = m·1.005·ΔT/3600 kWh
// 调用示例 / usage:
//   r := FC_DL_ColdChainDoorInfiltrationCalc(fDoorAreaM2 := 4.0, fDoorHeightM := 3.0, fTinC := -20.0,
//                fToutC := 30.0, fOpenMin := 10.0, fAirM3 => 3172.5892,
//                fMassKg => 4423.9541, fEnergyKwh => 61.751, fAvgKw => 370.5062,
//                bOk => TRUE);
//   // 流速 2.2 m/s，侵入 3,169 m³ / 4,418 kg，渗透能耗 61.7 kWh（10 min 开门） → fAirM3=3172.5892；fMassKg=4423.9541；fEnergyKwh=61.751；fAvgKw=370.5062；bOk=TRUE
// 扫描周期 / scan:  每次门开闭事件结束后累加计算；也可按班统计，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ColdChainDoorInfiltrationCalc : BOOL
VAR_INPUT
    fDoorAreaM2    : REAL                      ;  // 门洞面积 m² / Door area
    fDoorHeightM   : REAL                      ;  // 门洞高度 m / Door height
    fTinC          : REAL                      ;  // 库内温度 °C / Inside temp
    fToutC         : REAL                      ;  // 库外温度 °C / Outside temp
    fOpenMin       : REAL                      ;  // 累计开启 min / Open minutes
END_VAR
VAR_OUTPUT
    fAirM3         : REAL                      ;  // 侵入空气量 m³ / Air volume
    fMassKg        : REAL                      ;  // 侵入空气质量 kg / Air mass
    fEnergyKwh     : REAL                      ;  // 渗透能耗 kWh / Energy
    fAvgKw         : REAL                      ;  // 平均热流 kW / Average kW
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fRhoIn         : REAL                      ;  // 库内空气密度 / Rho in
    fRhoOut        : REAL                      ;  // 库外空气密度 / Rho out
    fVel           : REAL                      ;  // 等效流速 m/s / Velocity
END_VAR
VAR CONSTANT
    DL_CC_CD                  : REAL     := 0.60             ;  // 门洞流量系数 / Discharge coef
    DL_CC_G                   : REAL     := 9.81             ;  // 重力加速度 / Gravity
END_VAR
(* 段 0：出口预置 *)
FC_DL_ColdChainDoorInfiltrationCalc := FALSE;
fAirM3 := 0.0; fMassKg := 0.0; fEnergyKwh := 0.0; fAvgKw := 0.0; bOk := FALSE;

(* 段 1：域闸（库内必须比库外冷，否则不是渗透而是排热） *)
IF fDoorAreaM2 <= 0.0 THEN RETURN; END_IF;
IF fDoorHeightM <= 0.0 THEN RETURN; END_IF;
IF fOpenMin <= 0.0 THEN RETURN; END_IF;
IF fTinC >= fToutC THEN RETURN; END_IF;
IF fTinC < -60.0 THEN RETURN; END_IF;

(* 段 2：空气密度（理想气体近似 353/(T+273.15)） *)
fRhoIn := 353.0 / (fTinC + 273.15);
fRhoOut := 353.0 / (fToutC + 273.15);

(* 段 3：重力流等效流速 *)
fVel := SQRT(DL_CC_G * fDoorHeightM * ABS(fRhoIn - fRhoOut) / fRhoIn);

(* 段 4：侵入量、质量、能耗 *)
fAirM3 := DL_CC_CD * fDoorAreaM2 * fVel * fOpenMin * 60.0;
fMassKg := fAirM3 * fRhoIn;
fEnergyKwh := fMassKg * 1.005 * (fToutC - fTinC) / 3600.0;
fAvgKw := fEnergyKwh / (fOpenMin / 60.0);

bOk := TRUE;
FC_DL_ColdChainDoorInfiltrationCalc := bOk;
END_FUNCTION
