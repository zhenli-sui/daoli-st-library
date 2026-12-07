(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasSpecEnergyCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑注塑（塑料注射成型）
 * 功能 (Function)       :
 *   单件比能耗（kWh/kg）与待机分摊占比。
 *     比能耗 = (注射段电量 + 待机分摊电量) / 合格品总质量。
 *     为什么要把待机分摊进去：注塑机 60% 时间是待机（冷却、取件、停机），
 *     只算注射段电量会把比能耗低估一半以上，导致能耗对标永远"比同行好"，掩盖真实差距。
 *     待机分摊按「待机功率 × 待机时长 / 本模周期」折到单模，再除以本模合格质量。
 *     能耗基线参照 Euromap 60 与 GB 21456 注塑机能效限定值的口径，仅作相对比较。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 294-4（模塑收缩率测定）、ASTM D955、ISO 1133 / GB/T 3682（熔体质量流动速率）、注射机厂商手册锁模力与注射量标定章节；公式形式在件内注释给出，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 电量 kWh；质量 g；时间 s；输出 kWh/kg
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fShotEnergyKWh : REAL                   ｜ 本模注射段电耗 kWh
// [IN  ] fPartMassG     : REAL                   ｜ 单件质量 g
// [IN  ] nCav           : INT                    ｜ 型腔数
// [IN  ] fIdleKW        : REAL                   ｜ 待机功率 kW
// [IN  ] fIdleSec       : REAL                   ｜ 本模待机时长 s
// [IN  ] fCycleSec      : REAL                   ｜ 本模周期 s
// [OUT ] fSpecKWhKg     : REAL                   ｜ 比能耗 kWh/kg
// [OUT ] fIdleSharePct  : REAL                   ｜ 待机分摊占比 %
// [OUT ] bHigh          : BOOL                   ｜ 比能耗超 1.2 kWh/kg
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// [LOC ] fIdleKWh       : REAL                   ｜ 待机分摊电量 kWh
// [LOC ] fTotalKWh      : REAL                   ｜ 总电量 kWh
// [LOC ] fMassKg        : REAL                   ｜ 合格质量 kg
// 计算口径 / formula: idle_kWh = idleKW·idleSec/3600 ；spec = (shot+idle)/(part·cav/1000)
// 调用示例 / usage:
//   bV := FC_DL_PlasSpecEnergyCalc(fShotEnergyKWh := 0.12, fPartMassG := 12.5, nCav := 4,
//             fIdleKW := 3.5, fIdleSec := 5.5, fCycleSec := 14.5,
//             fSpecKWhKg => fS, fIdleSharePct => fI, bHigh => bH, bOk => bOk);
//     // 待机 0.00535 kWh；总 0.1254 kWh；合格质量 0.05 kg → 2.51 kWh/kg → 超门限
// 扫描周期 / scan:  按批或按班统计；纯函数，不做累计
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasSpecEnergyCalc : BOOL
VAR_INPUT
    fShotEnergyKWh : REAL                  ;  // 本模注射段电耗 kWh / Energy of the injection segment per shot
    fPartMassG     : REAL                  ;  // 单件质量 g / Part mass in grams
    nCav           : INT                   ;  // 型腔数 / Cavity count
    fIdleKW        : REAL                  ;  // 待机功率 kW / Idle power in kilowatts
    fIdleSec       : REAL                  ;  // 本模待机时长 s / Idle time of this shot in seconds
    fCycleSec      : REAL                  ;  // 本模周期 s / Cycle time of this shot in seconds
END_VAR
VAR_OUTPUT
    fSpecKWhKg     : REAL                  ;  // 比能耗 kWh/kg / Specific energy in kilowatt hours per kilogram
    fIdleSharePct  : REAL                  ;  // 待机分摊占比 % / Idle share of total energy in percent
    bHigh          : BOOL                  ;  // 比能耗超 1.2 kWh/kg / Specific energy above 1.2
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fIdleKWh       : REAL                  ;  // 待机分摊电量 kWh / Idle energy share in kilowatt hours
    fTotalKWh      : REAL                  ;  // 总电量 kWh / Total energy in kilowatt hours
    fMassKg        : REAL                  ;  // 合格质量 kg / Qualified mass in kilograms
END_VAR
VAR CONSTANT
    DL_KWH_PER_G         : REAL       := 1000.0        ;  // g→kg 与 W→kW 合并换算 / Combined grams to kilograms factor
    DL_SEC_PER_H         : REAL       := 3600.0        ;  // s→h / Seconds per hour
    DL_SPEC_LIM          : REAL       := 1.2           ;  // 比能耗告警门限 kWh/kg / Specific energy warning threshold
END_VAR

(* 段 0：出口预置 *)
FC_DL_PlasSpecEnergyCalc := FALSE;
bOk := FALSE; bHigh := FALSE;
fSpecKWhKg := 0.0; fIdleSharePct := 0.0;
fIdleKWh := 0.0; fTotalKWh := 0.0; fMassKg := 0.0;

(* 段 1：全域闸 *)
IF (fShotEnergyKWh < 0.0) OR (fShotEnergyKWh > 500.0) THEN RETURN; END_IF;   // 注射段电耗越界 / Shot energy out of range
IF (fPartMassG <= 0.0) OR (fPartMassG > 50000.0) THEN RETURN; END_IF;          // 单件质量越界 / Part mass out of range
IF (nCav < 1) OR (nCav > 128) THEN RETURN; END_IF;                            // 型腔数越界 / Cavity count out of range
IF (fIdleKW < 0.0) OR (fIdleKW > 500.0) THEN RETURN; END_IF;                  // 待机功率越界 / Idle power out of range
IF (fIdleSec < 0.0) OR (fIdleSec > 3600.0) THEN RETURN; END_IF;               // 待机时间越界 / Idle time out of range
IF (fCycleSec <= 0.0) OR (fCycleSec > 3600.0) THEN RETURN; END_IF;            // 周期越界 / Cycle out of range

(* 段 2：计算 *)
fIdleKWh := fIdleKW * fIdleSec / DL_SEC_PER_H;                                // 待机分摊电量 / Idle energy share
fTotalKWh := fShotEnergyKWh + fIdleKWh;                                       // 总电量 / Total energy
fMassKg := fPartMassG * INT_TO_REAL(nCav) / DL_KWH_PER_G;                     // 合格质量 kg / Qualified mass in kilograms
IF fMassKg <= 0.0 THEN RETURN; END_IF;                                        // 防除零 / Division guard
fSpecKWhKg := fTotalKWh / fMassKg;                                            // 比能耗 / Specific energy
IF fTotalKWh > 0.0 THEN
    fIdleSharePct := fIdleKWh / fTotalKWh * 100.0;                             // 待机占比 / Idle share
END_IF;
bHigh := fSpecKWhKg > DL_SPEC_LIM;                                            // 超门限 / Above threshold
bOk := TRUE;
FC_DL_PlasSpecEnergyCalc := bOk;

END_FUNCTION
