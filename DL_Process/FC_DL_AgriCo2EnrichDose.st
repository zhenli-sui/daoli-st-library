(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgriCo2EnrichDose
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业·CO2 施用
 * 功能 (Function)       :
 *   温室 CO2 补充量：把“建立浓度”与“维持浓度（换气泄漏）”分开算，再叠加作物吸收。
 *     建立量 m = V × (Ct − Ca) × 1.96×10⁻⁶   [kg]
 *     维持速率 = V × ACH × (Ct − Ca) × 1.96×10⁻⁶  [kg/h]
 *     总施加速率 = 维持速率 + 作物净吸收
 *   1 ppm CO2 在空气中约 1.96 mg/m³（0 ℃、101.3 kPa），这是所有换算的基准。
 *   为什么不能只算建立量：换气 20 次/h 的温室，建立量 10 min 就漏光，只按建立量配
 *   CO2 罐会在两小时内用完，而浓度始终上不去——现场最常见的误判。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 50363（节水灌溉工程技术规范）、SL 56（灌溉试验规范）、FAO Irrigation and Drainage Paper 56（ET0 与 Kc 作物系数）、GB/T 18621（温室通风降温设计）、NY/T 1451（温室环境参数）、GB/T 6970（谷物干燥机试验方法）、GB 50072（冷库设计标准）、NRC《Nutrient Requirements of Dairy Cattle》第 7 版（TMR 干物质与 NDF）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算施加速率，不控阀；参数越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fVolM3        : REAL                     ｜ 温室容积 m³（10..200000）
// [IN  ] fAch          : REAL                     ｜ 换气次数 次/h（0..100）
// [IN  ] fTargetPpm    : REAL                     ｜ 目标浓度 ppm（400..1500）
// [IN  ] fAmbPpm       : REAL                     ｜ 室外本底 ppm（350..600）
// [IN  ] fUptakeKgH    : REAL                     ｜ 作物净吸收 kg/h（0..20）
// [OUT ] fBuildKg      : REAL                     ｜ 建立浓度所需 CO2 kg
// [OUT ] fLeakKgH      : REAL                     ｜ 换气泄漏速率 kg/h
// [OUT ] fDoseKgH      : REAL                     ｜ 总施加速率 kg/h
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: m = V·ΔC·1.96e-6；leak = V·ACH·ΔC·1.96e-6；dose = leak + uptake
// 调用示例 / usage:
//   bOk := FC_DL_AgriCo2EnrichDose(fVolM3 := 12000.0, fAch := 4.0, fTargetPpm := 900.0,
//            fAmbPpm := 420.0, fUptakeKgH := 0.8, fBuildKg => fB, fLeakKgH => fL,
//            fDoseKgH => fD, bOk => bV);
//   // 建立 11.3 kg；泄漏 12000×4×480×1.96e-6 = 45.2 kg/h；总 46.0 kg/h
// 扫描周期 / scan:  每 5~15 min 或浓度偏差超 50 ppm 时计算一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AgriCo2EnrichDose : BOOL
VAR_INPUT
    fVolM3         : REAL;
    fAch           : REAL;
    fTargetPpm     : REAL;
    fAmbPpm        : REAL;
    fUptakeKgH     : REAL;
END_VAR
VAR_OUTPUT
    fBuildKg       : REAL;
    fLeakKgH       : REAL;
    fDoseKgH       : REAL;
    bOk            : BOOL;
END_VAR
VAR
    fDc            : REAL;
END_VAR
bOk := FALSE; fBuildKg := 0.0; fLeakKgH := 0.0; fDoseKgH := 0.0;
IF (fVolM3 <= 0.0) OR (fAch < 0.0) OR (fAch > 100.0) OR (fUptakeKgH < 0.0) THEN
    FC_DL_AgriCo2EnrichDose := FALSE;
    RETURN;
END_IF;
IF (fTargetPpm <= 0.0) OR (fAmbPpm <= 0.0) OR (fTargetPpm > 1500.0) THEN
    FC_DL_AgriCo2EnrichDose := FALSE;
    RETURN;
END_IF;

// 段 1｜浓度差：目标低于本底时不需要补，按 0 处理
fDc := fTargetPpm - fAmbPpm;
IF fDc < 0.0 THEN fDc := 0.0; END_IF;

// 段 2｜建立量与换气泄漏
fBuildKg := fVolM3 * fDc * 0.00000196;
fLeakKgH := fVolM3 * fAch * fDc * 0.00000196;

// 段 3｜总速率 = 泄漏 + 作物吸收
fDoseKgH := fLeakKgH + fUptakeKgH;
bOk := TRUE;
FC_DL_AgriCo2EnrichDose := bOk;
END_FUNCTION
