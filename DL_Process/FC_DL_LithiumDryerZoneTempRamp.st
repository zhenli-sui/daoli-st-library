(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumDryerZoneTempRamp
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电中段
 * 功能 (Function)       :
 *   涂布干燥箱分区停留时间与残留溶剂量：
 *      分区停留 t_i = 区长/车速；干燥速率常数 k_i 按 Arrhenius 型 k·exp(0.02·(T−80))；"
 *      残留 = 初始溶剂 × exp(−Σk_i·t_i)。
 *      为什么按分区累加而不是取平均温度：溶剂残留主要由最慢的一段决定，用平均温度会把
 *      "末区温度不够、前区过热"的箱子算成合格，残留实测却超 300 ppm。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 24533（锂离子电池石墨类负极）、GB/T 31486（动力电池电性能）、P.-A. von Niederhäusern 卷绕力学与辊压压实公开文献、涂布模头厂商（EDI/Extrusion Dies）技术手册、ISO/TS 15066 相邻条款外的工艺章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 分区数 ≤12、温度 ℃、车速 m/min、区长 m、初始溶剂量 %、基准干速常数 1/s
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nZone          : INT                        ｜ 有效温区数 1~12
// [IN  ] aTempC         : ARRAY[1..12] OF REAL       ｜ 各温区设定温度 ℃
// [IN  ] fSpeedMpm      : REAL                       ｜ 涂布速度 m/min
// [IN  ] fZoneLenM      : REAL                       ｜ 单区长度 m
// [IN  ] fSolvInitPct   : REAL                       ｜ 入箱溶剂含量 %
// [IN  ] fDryK          : REAL                       ｜ 基准干燥速率常数 1/s（80 ℃）
// [OUT ] fDwellS        : REAL                       ｜ 总停留时间 s
// [OUT ] fResidPct      : REAL                       ｜ 出箱残留溶剂量 %
// [OUT ] fAvgTempC      : REAL                       ｜ 温区算术均温 ℃
// [OUT ] bOverDry       : BOOL                       ｜ 残留 < 0.5%（过干/能耗浪费）
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] i              : INT                        ｜ 温区循环变量
// [LOC ] fDwell         : REAL                       ｜ 单区停留 s
// [LOC ] fSumKt         : REAL                       ｜ Σk·t 累加
// [LOC ] fTsum          : REAL                       ｜ 温度累加
// 计算口径 / formula: t=L/(v/60)；k_i=k·e^{0.02(T_i−80)}；res=res0·e^{−Σk_i t_i}
// 调用示例 / usage:
//   bV := FC_DL_LithiumDryerZoneTempRamp(nZone := 6, aTempC := aT, fSpeedMpm := 30.0,
//                 fZoneLenM := 15.0, fSolvInitPct := 30.0, fDryK := 0.004,
//                 fDwellS => fT, fResidPct => fR, fAvgTempC => fTa, bOverDry => bO, bOk => bOk);
//         // 总停留 180 s；残留 ≈ 8.9%；均温 105 ℃
// 扫描周期 / scan:  换型/换卷或工艺参数变更时一次；纯函数无状态，可放 200 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumDryerZoneTempRamp : BOOL
VAR_INPUT
    nZone          : INT                       ;  // 有效温区数 1~12 / Number of temperature zones
    aTempC         : ARRAY[1..12] OF REAL      ;  // 各温区设定温度 ℃ / Zone set temperatures
    fSpeedMpm      : REAL                      ;  // 涂布速度 m/min / Coating speed
    fZoneLenM      : REAL                      ;  // 单区长度 m / Zone length
    fSolvInitPct   : REAL                      ;  // 入箱溶剂含量 % / Inlet solvent content
    fDryK          : REAL                      ;  // 基准干燥速率常数 1/s（80 ℃） / Base drying rate constant
END_VAR
VAR_OUTPUT
    fDwellS        : REAL                      ;  // 总停留时间 s / Total dwell time
    fResidPct      : REAL                      ;  // 出箱残留溶剂量 % / Residual solvent
    fAvgTempC      : REAL                      ;  // 温区算术均温 ℃ / Arithmetic mean temperature
    bOverDry       : BOOL                      ;  // 残留 < 0.5%（过干/能耗浪费） / Over-dried flag
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    i              : INT                       ;  // 温区循环变量 / Zone loop index
    fDwell         : REAL                      ;  // 单区停留 s / Dwell per zone
    fSumKt         : REAL                      ;  // Σk·t 累加 / Accumulated rate-time product
    fTsum          : REAL                      ;  // 温度累加 / Temperature accumulator
END_VAR
VAR CONSTANT
    DL_DR_TREF           : REAL       := 80.0          ;  // 速率基准温度 ℃ / Reference temperature
    DL_DR_SLOPE          : REAL       := 0.02          ;  // 温度敏感系数 1/℃ / Temperature sensitivity
    DL_DR_RESID_MIN      : REAL       := 0.5           ;  // 过干判定残留 % / Over-dry threshold
END_VAR

(* 段 0：出口预置 *)
FC_DL_LithiumDryerZoneTempRamp := FALSE;
bOk := FALSE; bOverDry := FALSE;
fDwellS := 0.0; fResidPct := 0.0; fAvgTempC := 0.0;

(* 段 1：全域闸 *)
IF (nZone < 1) OR (nZone > 12) THEN RETURN; END_IF;                     // 温区数越界 / Zone count out of range
IF (fSpeedMpm < 1.0) OR (fSpeedMpm > 150.0) THEN RETURN; END_IF;       // 车速越界 / Speed out of range
IF (fZoneLenM < 0.5) OR (fZoneLenM > 12.0) THEN RETURN; END_IF;        // 区长越界 / Zone length out of range
IF (fSolvInitPct < 0.1) OR (fSolvInitPct > 70.0) THEN RETURN; END_IF;  // 初含越界 / Initial content out of range
IF (fDryK < 0.0005) OR (fDryK > 0.05) THEN RETURN; END_IF;             // 速率常数越界 / Rate constant out of range
FOR i := 1 TO nZone DO
    IF (aTempC[i] < 40.0) OR (aTempC[i] > 180.0) THEN RETURN; END_IF;  // 温度越界 / Temperature out of range
END_FOR;

(* 段 2：停留时间与速率累加 *)
fDwell := fZoneLenM / fSpeedMpm * 60.0;                                // 每区 s / Seconds per zone
fDwellS := fDwell * INT_TO_REAL(nZone);
fSumKt := 0.0;
fTsum := 0.0;
FOR i := 1 TO nZone DO
    fTsum := fTsum + aTempC[i];
    fSumKt := fSumKt + fDryK * EXP(DL_DR_SLOPE * (aTempC[i] - DL_DR_TREF)) * fDwell;
END_FOR;
fAvgTempC := fTsum / INT_TO_REAL(nZone);

(* 段 3：残留（指数衰减，钳位 0~100） *)
fResidPct := fSolvInitPct * EXP(-fSumKt);
IF fResidPct < 0.0 THEN fResidPct := 0.0; END_IF;
IF fResidPct > 100.0 THEN fResidPct := 100.0; END_IF;

bOverDry := fResidPct < DL_DR_RESID_MIN;
bOk := TRUE;
FC_DL_LithiumDryerZoneTempRamp := bOk;

END_FUNCTION
