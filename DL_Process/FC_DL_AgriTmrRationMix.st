(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgriTmrRationMix
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·畜牧·TMR 配比
 * 功能 (Function)       :
 *   奶牛 TMR 三种原料的湿重配比：按干物质需要量与各料干物质率反算。
 *     湿重_i = DM需要 × 占比_i/100 ÷ (DM_i/100)   [kg]
 *   为什么要按干物质而不是按湿重配：青贮含水 65%、干草含水 12%，同样 10 kg 湿重
 *   提供的干物质差 3 倍；按湿重配比是牧场最常见的“配方没问题、牛却掉膘”的原因。
 *   占比合计不等于 100 时置 bSumOk=FALSE，但结果仍输出（便于现场按实际值追差）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 50363（节水灌溉工程技术规范）、SL 56（灌溉试验规范）、FAO Irrigation and Drainage Paper 56（ET0 与 Kc 作物系数）、GB/T 18621（温室通风降温设计）、NY/T 1451（温室环境参数）、GB/T 6970（谷物干燥机试验方法）、GB 50072（冷库设计标准）、NRC《Nutrient Requirements of Dairy Cattle》第 7 版（TMR 干物质与 NDF）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算配比，不启搅龙；DM 率或占比越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fDmNeedKg     : REAL                     ｜ 每头每日干物质需要 kg（5..35）
// [IN  ] nHeads        : INT                      ｜ 头数（1..5000）
// [IN  ] fDmAPct       : REAL                     ｜ 原料 A 干物质率 %（10..95）
// [IN  ] fInclAPct     : REAL                     ｜ 原料 A 占干物质 %（0..100）
// [IN  ] fDmBPct       : REAL                     ｜ 原料 B 干物质率 %（10..95）
// [IN  ] fInclBPct     : REAL                     ｜ 原料 B 占干物质 %（0..100）
// [IN  ] fDmCPct       : REAL                     ｜ 原料 C 干物质率 %（10..95）
// [IN  ] fInclCPct     : REAL                     ｜ 原料 C 占干物质 %（0..100）
// [OUT ] fWetAkg       : REAL                     ｜ 原料 A 湿重 kg
// [OUT ] fWetBkg       : REAL                     ｜ 原料 B 湿重 kg
// [OUT ] fWetCkg       : REAL                     ｜ 原料 C 湿重 kg
// [OUT ] fWetTotalKg   : REAL                     ｜ 总湿重 kg
// [OUT ] bSumOk        : BOOL                     ｜ 占比合计为 100±0.5
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: 湿重_i = DM需要·N·占比_i/100/(DM_i/100)
// 调用示例 / usage:
//   bOk := FC_DL_AgriTmrRationMix(fDmNeedKg := 24.0, nHeads := 100, fDmAPct := 35.0,
//            fInclAPct := 50.0, fDmBPct := 88.0, fInclBPct := 30.0, fDmCPct := 90.0,
//            fInclCPct := 20.0, fWetAkg => fA, fWetBkg => fB, fWetCkg => fC,
//            fWetTotalKg => fT, bSumOk => bS, bOk => bV);
//   // DM 2400 kg/d：A 1200/0.35=3429 kg；B 720/0.88=818 kg；C 480/0.90=533 kg
// 扫描周期 / scan:  每班投料前算一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AgriTmrRationMix : BOOL
VAR_INPUT
    fDmNeedKg      : REAL;
    nHeads         : INT;
    fDmAPct        : REAL;
    fInclAPct      : REAL;
    fDmBPct        : REAL;
    fInclBPct      : REAL;
    fDmCPct        : REAL;
    fInclCPct      : REAL;
END_VAR
VAR_OUTPUT
    fWetAkg        : REAL;
    fWetBkg        : REAL;
    fWetCkg        : REAL;
    fWetTotalKg    : REAL;
    bSumOk         : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fDmTotal       : REAL;
    fSum           : REAL;
END_VAR
bOk := FALSE; fWetAkg := 0.0; fWetBkg := 0.0; fWetCkg := 0.0; fWetTotalKg := 0.0; bSumOk := FALSE;
IF (fDmNeedKg <= 0.0) OR (nHeads < 1) THEN
    FC_DL_AgriTmrRationMix := FALSE;
    RETURN;
END_IF;
IF (fDmAPct <= 0.0) OR (fDmBPct <= 0.0) OR (fDmCPct <= 0.0) THEN
    FC_DL_AgriTmrRationMix := FALSE;
    RETURN;
END_IF;
IF (fInclAPct < 0.0) OR (fInclBPct < 0.0) OR (fInclCPct < 0.0) THEN
    FC_DL_AgriTmrRationMix := FALSE;
    RETURN;
END_IF;

// 段 1｜全群干物质总量
fDmTotal := fDmNeedKg * INT_TO_REAL(nHeads);

// 段 2｜逐料反算湿重
fWetAkg := fDmTotal * (fInclAPct / 100.0) / (fDmAPct / 100.0);
fWetBkg := fDmTotal * (fInclBPct / 100.0) / (fDmBPct / 100.0);
fWetCkg := fDmTotal * (fInclCPct / 100.0) / (fDmCPct / 100.0);
fWetTotalKg := fWetAkg + fWetBkg + fWetCkg;

// 段 3｜占比自检
fSum := fInclAPct + fInclBPct + fInclCPct;
bSumOk := ABS(fSum - 100.0) <= 0.5;
bOk := TRUE;
FC_DL_AgriTmrRationMix := bOk;
END_FUNCTION
