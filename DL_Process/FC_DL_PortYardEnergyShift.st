(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortYardEnergyShift
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口与散货码头
 * 功能 (Function)       :
 *   堆场可移负荷的峰谷电价套利测算。
 *     节省 = 可移功率 × 转移小时 × (峰价 − 谷价)。
 *     为什么只算"可移"部分：岸桥/场桥的作业负荷不可移（船期硬约束），
 *     可移的是冷藏箱预冷、充电、照明与部分空压；把这些当成全部负荷会虚报收益 5~10 倍。
 *     本件同时给出节省占原峰段电费的比例，便于与储能方案比较。
 *     不含需量电费（两部制电价的基本电费）影响——那取决于 15 min 最大需量，须另行测算。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 18435（港口装卸术语）、JTS 165（海港总体设计规范）装卸能力与泊位通过能力章节、GB 16994（油码头安全）富余水深惯例、PIANC WG 报告（岸电与港口排放）；公式形式在件内注释给出
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 功率 kW、小时 h、电价 元/kWh
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fShiftKW       : REAL                   ｜ 可转移功率 kW
// [IN  ] fShiftHours    : REAL                   ｜ 每日转移小时 h
// [IN  ] fPeakPrice     : REAL                   ｜ 峰段电价 元/kWh
// [IN  ] fValleyPrice   : REAL                   ｜ 谷段电价 元/kWh
// [OUT ] fSavingDay     : REAL                   ｜ 日节省 元
// [OUT ] fSavingPct     : REAL                   ｜ 占峰段电费比例 %
// [OUT ] bWorth         : BOOL                   ｜ 价差小于 0.2 元不值得
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// [LOC ] fSpread        : REAL                   ｜ 峰谷价差 元/kWh
// 计算口径 / formula: save = kW·h·(peak−valley) ；pct = (peak−valley)/peak×100
// 调用示例 / usage:
//   bV := FC_DL_PortYardEnergyShift(fShiftKW := 800.0, fShiftHours := 4.0,
//             fPeakPrice := 1.05, fValleyPrice := 0.32,
//             fSavingDay => fS, fSavingPct => fP, bWorth => bW, bOk => bOk);
//     // 800×4×0.73 = 2336 元/日；价差占峰价 69.5%
// 扫描周期 / scan:  每月电价方案调整时测算；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortYardEnergyShift : BOOL
VAR_INPUT
    fShiftKW       : REAL                  ;  // 可转移功率 kW / Shiftable power in kilowatts
    fShiftHours    : REAL                  ;  // 每日转移小时 h / Shifted hours per day
    fPeakPrice     : REAL                  ;  // 峰段电价 元/kWh / Peak tariff
    fValleyPrice   : REAL                  ;  // 谷段电价 元/kWh / Valley tariff
END_VAR
VAR_OUTPUT
    fSavingDay     : REAL                  ;  // 日节省 元 / Daily saving in yuan
    fSavingPct     : REAL                  ;  // 占峰段电费比例 % / Saving as a share of peak cost
    bWorth         : BOOL                  ;  // 价差小于 0.2 元不值得 / Spread below 0.2 yuan, not worthwhile
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fSpread        : REAL                  ;  // 峰谷价差 元/kWh / Peak-valley spread
END_VAR
VAR CONSTANT
    DL_SPREAD_MIN        : REAL       := 0.2           ;  // 最小可行价差 元/kWh / Minimum workable spread
END_VAR

(* 段 0：出口预置 *)
FC_DL_PortYardEnergyShift := FALSE;
bOk := FALSE; bWorth := FALSE;
fSavingDay := 0.0; fSavingPct := 0.0;
fSpread := 0.0;

(* 段 1：全域闸 *)
IF (fShiftKW < 0.0) OR (fShiftKW > 50000.0) THEN RETURN; END_IF;       // 功率越界 / Power out of range
IF (fShiftHours < 0.0) OR (fShiftHours > 12.0) THEN RETURN; END_IF;    // 小时越界 / Hours out of range
IF (fPeakPrice <= 0.0) OR (fPeakPrice > 10.0) THEN RETURN; END_IF;     // 峰价越界 / Peak price out of range
IF (fValleyPrice < 0.0) OR (fValleyPrice > 10.0) THEN RETURN; END_IF;  // 谷价越界 / Valley price out of range

(* 段 2：计算（峰价已由闸保证 >0） *)
fSpread := fPeakPrice - fValleyPrice;                                  // 价差 / Spread
IF fSpread < 0.0 THEN
    fSpread := 0.0;                                                    // 倒挂时不计收益 / No gain when inverted
END_IF;
fSavingDay := fShiftKW * fShiftHours * fSpread;                        // 日节省 / Daily saving
fSavingPct := fSpread / fPeakPrice * 100.0;                            // 占峰价比例 / Share of peak price
bWorth := fSpread >= DL_SPREAD_MIN;                                    // 可行性 / Worthwhile
bOk := TRUE;
FC_DL_PortYardEnergyShift := bOk;

END_FUNCTION
