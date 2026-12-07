(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortShorePowerCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口与散货码头
 * 功能 (Function)       :
 *   靠港船舶岸电替代量与 CO₂ 减排测算。
 *     替代电量 = 辅机功率 × 靠泊小时 × 岸电接入率；
 *     减排 = 原辅机燃油排放（油耗 × 燃料碳因子） − 岸电排放（电量 × 电网因子）。
 *     为什么要用"油耗"而不是"辅机功率×排放因子"：船用辅机效率差异大（35~45%），
 *     用功率反推误差可达 25%，而油耗是按船报表直接读的，误差 <5%。
 *     接入率是最关键的变量：政策要求 100%，实际因插座不兼容常只有 40~70%，
 *     不按实际接入率算的减排量在核查时会被全额否掉。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 18435（港口装卸术语）、JTS 165（海港总体设计规范）装卸能力与泊位通过能力章节、GB 16994（油码头安全）富余水深惯例、PIANC WG 报告（岸电与港口排放）；公式形式在件内注释给出
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 功率 kW、小时 h、油耗 kg/h、碳因子 kg/kg 与 kg/kWh
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fAuxKW         : REAL                   ｜ 辅机功率 kW
// [IN  ] fAuxFuelKgH    : REAL                   ｜ 辅机油耗 kg/h
// [IN  ] fBerthH        : REAL                   ｜ 靠泊小时 h
// [IN  ] fConnRatePct   : REAL                   ｜ 岸电接入率 %
// [IN  ] fFuelCO2       : REAL                   ｜ 燃油碳因子 kg CO₂/kg
// [IN  ] fGridCO2       : REAL                   ｜ 电网碳因子 kg CO₂/kWh
// [OUT ] fEnergyKWh     : REAL                   ｜ 替代电量 kWh
// [OUT ] fCo2SavedKg    : REAL                   ｜ CO₂ 减排 kg
// [OUT ] fSavedPct      : REAL                   ｜ 相对燃油排放的减排率 %
// [OUT ] bNegative      : BOOL                   ｜ 电网因子过高致净减排为负
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// [LOC ] fConn          : REAL                   ｜ 接入率小数
// [LOC ] fFuelCo2       : REAL                   ｜ 原燃油排放 kg
// [LOC ] fGridCo2       : REAL                   ｜ 岸电排放 kg
// 计算口径 / formula: E = auxKW·H·conn ；save = fuel·H·conn·cf − E·grid ；pct = save/(fuel·H·conn·cf)
// 调用示例 / usage:
//   bV := FC_DL_PortShorePowerCalc(fAuxKW := 1500.0, fAuxFuelKgH := 320.0, fBerthH := 24.0,
//             fConnRatePct := 60.0, fFuelCO2 := 3.2, fGridCO2 := 0.58,
//             fEnergyKWh => fE, fCo2SavedKg => fS, fSavedPct => fP, bNegative => bN, bOk => bOk);
//     // 替代 21600 kWh；燃油排放 14746 kg；岸电 12528 kg；净减排 2218 kg（15%）
// 扫描周期 / scan:  每船结算或年度碳核查；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortShorePowerCalc : BOOL
VAR_INPUT
    fAuxKW         : REAL                  ;  // 辅机功率 kW / Auxiliary engine power
    fAuxFuelKgH    : REAL                  ;  // 辅机油耗 kg/h / Auxiliary fuel rate
    fBerthH        : REAL                  ;  // 靠泊小时 h / Berth hours
    fConnRatePct   : REAL                  ;  // 岸电接入率 % / Shore power connection rate
    fFuelCO2       : REAL                  ;  // 燃油碳因子 kg CO₂/kg / Fuel carbon factor
    fGridCO2       : REAL                  ;  // 电网碳因子 kg CO₂/kWh / Grid carbon factor
END_VAR
VAR_OUTPUT
    fEnergyKWh     : REAL                  ;  // 替代电量 kWh / Substituted energy
    fCo2SavedKg    : REAL                  ;  // CO₂ 减排 kg / CO2 avoided
    fSavedPct      : REAL                  ;  // 相对燃油排放的减排率 % / Saving rate against fuel emissions
    bNegative      : BOOL                  ;  // 电网因子过高致净减排为负 / Negative net saving
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fConn          : REAL                  ;  // 接入率小数 / Connection rate as a fraction
    fFuelCo2       : REAL                  ;  // 原燃油排放 kg / Fuel emissions
    fGridCo2       : REAL                  ;  // 岸电排放 kg / Shore power emissions
END_VAR
VAR CONSTANT
    DL_TINY              : REAL       := 1.0E-6        ;  // 微小量哨兵 / Tiny sentinel
END_VAR

(* 段 0：出口预置 *)
FC_DL_PortShorePowerCalc := FALSE;
bOk := FALSE; bNegative := FALSE;
fEnergyKWh := 0.0; fCo2SavedKg := 0.0; fSavedPct := 0.0;
fFuelCo2 := 0.0; fGridCo2 := 0.0;

(* 段 1：全域闸 *)
IF (fAuxKW < 50.0) OR (fAuxKW > 20000.0) THEN RETURN; END_IF;          // 辅机功率越界 / Aux power out of range
IF (fAuxFuelKgH < 0.0) OR (fAuxFuelKgH > 5000.0) THEN RETURN; END_IF;  // 油耗越界 / Fuel rate out of range
IF (fBerthH <= 0.0) OR (fBerthH > 240.0) THEN RETURN; END_IF;          // 靠泊小时越界 / Berth hours out of range
IF (fConnRatePct < 0.0) OR (fConnRatePct > 100.0) THEN RETURN; END_IF; // 接入率越界 / Connection rate out of range
IF (fFuelCO2 < 2.0) OR (fFuelCO2 > 4.5) THEN RETURN; END_IF;           // 碳因子越界 / Fuel carbon factor out of range
IF (fGridCO2 < 0.0) OR (fGridCO2 > 1.5) THEN RETURN; END_IF;           // 电网因子越界 / Grid factor out of range

(* 段 2：计算 *)
fConn := fConnRatePct / 100.0;                                        // 接入率小数 / Connection rate
fEnergyKWh := fAuxKW * fBerthH * fConn;                                // 替代电量 / Substituted energy
fFuelCo2 := fAuxFuelKgH * fBerthH * fConn * fFuelCO2;                  // 原燃油排放 / Fuel emissions
fGridCo2 := fEnergyKWh * fGridCO2;                                     // 岸电排放 / Shore power emissions
fCo2SavedKg := fFuelCo2 - fGridCo2;                                    // 净减排 / Net saving
bNegative := fCo2SavedKg < 0.0;                                       // 负减排 / Negative
IF fFuelCo2 > DL_TINY THEN
    fSavedPct := fCo2SavedKg / fFuelCo2 * 100.0;                       // 减排率 / Saving rate
END_IF;
bOk := TRUE;
FC_DL_PortShorePowerCalc := bOk;

END_FUNCTION
