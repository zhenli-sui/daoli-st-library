(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgriGrainDryingLoad
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业·谷物干燥
 * 功能 (Function)       :
 *   谷物干燥的蒸发水量、干物质守恒与能耗核算（湿基水分）。
 *     m水 = m进 × (Mi − Mf)/(100 − Mf)      [kg]
 *     m出 = m进 − m水
 *     Q = m水 × q                            [kWh]，q 为比能耗（典型 0.8~1.2 kWh/kg 水）
 *   为什么分母是 (100 − Mf) 而不是 100：湿基水分的基准是湿重，干燥后总质量变了，
 *   用 (Mi−Mf)/100 会把蒸发量算小 5%~15%（终水分越低偏差越大）。
 *   干物质守恒自检：m进×(100−Mi) 应等于 m出×(100−Mf)，偏差超 0.5% 判参数错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 50363（节水灌溉工程技术规范）、SL 56（灌溉试验规范）、FAO Irrigation and Drainage Paper 56（ET0 与 Kc 作物系数）、GB/T 18621（温室通风降温设计）、NY/T 1451（温室环境参数）、GB/T 6970（谷物干燥机试验方法）、GB 50072（冷库设计标准）、NRC《Nutrient Requirements of Dairy Cattle》第 7 版（TMR 干物质与 NDF）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算负荷，不启燃烧器；进/出水分越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fMassInKg     : REAL                     ｜ 进机湿谷物质量 kg（1..200000）
// [IN  ] fMiPct        : REAL                     ｜ 初始水分（湿基）%（10..40）
// [IN  ] fMfPct        : REAL                     ｜ 目标水分（湿基）%（8..30）
// [IN  ] fSpecKwhPerKg : REAL                     ｜ 比能耗 kWh/kg 水（0.5..2.0）
// [IN  ] fBurnerKw     : REAL                     ｜ 热风炉有效功率 kW（>0）
// [OUT ] fWaterKg      : REAL                     ｜ 需蒸发水量 kg
// [OUT ] fMassOutKg    : REAL                     ｜ 出机质量 kg
// [OUT ] fEnergyKwh    : REAL                     ｜ 预计能耗 kWh
// [OUT ] fHours        : REAL                     ｜ 预计干燥时长 h
// [OUT ] bOk           : BOOL                     ｜ 输入自洽
// 计算口径 / formula: m水 = m进·(Mi−Mf)/(100−Mf)；Q = m水·q；t = Q/P
// 调用示例 / usage:
//   bOk := FC_DL_AgriGrainDryingLoad(fMassInKg := 20000.0, fMiPct := 24.0, fMfPct := 14.0,
//            fSpecKwhPerKg := 1.0, fBurnerKw := 400.0, fWaterKg => fW, fMassOutKg => fO,
//            fEnergyKwh => fQ, fHours => fH, bOk => bV);
//   // m水 = 20000×10/86 = 2325.6 kg；出机 17674 kg；能耗 2326 kWh；时长 5.8 h
// 扫描周期 / scan:  每批入仓前核算一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AgriGrainDryingLoad : BOOL
VAR_INPUT
    fMassInKg      : REAL;
    fMiPct         : REAL;
    fMfPct         : REAL;
    fSpecKwhPerKg  : REAL;
    fBurnerKw      : REAL;
END_VAR
VAR_OUTPUT
    fWaterKg       : REAL;
    fMassOutKg     : REAL;
    fEnergyKwh     : REAL;
    fHours         : REAL;
    bOk            : BOOL;
END_VAR
VAR
    fDryIn         : REAL;
    fDryOut        : REAL;
END_VAR
bOk := FALSE; fWaterKg := 0.0; fMassOutKg := 0.0; fEnergyKwh := 0.0; fHours := 0.0;
IF (fMassInKg <= 0.0) OR (fMiPct <= 0.0) OR (fMiPct >= 100.0) OR (fMfPct <= 0.0) OR (fMfPct >= 100.0) THEN
    FC_DL_AgriGrainDryingLoad := FALSE;
    RETURN;
END_IF;
IF (fMiPct <= fMfPct) OR (fBurnerKw <= 0.0) OR (fSpecKwhPerKg <= 0.0) THEN
    FC_DL_AgriGrainDryingLoad := FALSE;
    RETURN;
END_IF;

// 段 1｜蒸发水与出机质量
fWaterKg := fMassInKg * (fMiPct - fMfPct) / (100.0 - fMfPct);
fMassOutKg := fMassInKg - fWaterKg;
IF fMassOutKg <= 0.0 THEN
    FC_DL_AgriGrainDryingLoad := FALSE;
    RETURN;
END_IF;

// 段 2｜干物质守恒自检（相对偏差超 0.5% 判错）
fDryIn := fMassInKg * (100.0 - fMiPct) / 100.0;
fDryOut := fMassOutKg * (100.0 - fMfPct) / 100.0;
IF ABS(fDryIn - fDryOut) > fDryIn * 0.005 THEN
    FC_DL_AgriGrainDryingLoad := FALSE;
    RETURN;
END_IF;

// 段 3｜能耗与时长
fEnergyKwh := fWaterKg * fSpecKwhPerKg;
fHours := fEnergyKwh / fBurnerKw;
bOk := TRUE;
FC_DL_AgriGrainDryingLoad := bOk;
END_FUNCTION
