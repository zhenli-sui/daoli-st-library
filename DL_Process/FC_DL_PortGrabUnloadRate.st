(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortGrabUnloadRate
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口与散货码头
 * 功能 (Function)       :
 *   抓斗卸船效率（t/h）与单斗质量。
 *     单斗质量 = 抓斗容积 × 堆积密度 × 充满系数（散粮 0.85~0.95，矿石 0.75~0.9，黏湿煤 0.6）。
 *     小时效率 = 单斗质量 × 3600 / 循环时间。
 *     充满系数是最容易被当成 1.0 的参数：黏湿料在抓斗里挂壁，实际只有 0.6，
 *     按 1.0 算会把卸船能力高估 40%，直接导致船期亏舱罚款。
 *     本件不含清舱作业（推扒机/人工清扫），清舱段单独按船型另计。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 18435（港口装卸术语）、JTS 165（海港总体设计规范）装卸能力与泊位通过能力章节、GB 16994（油码头安全）富余水深惯例、PIANC WG 报告（岸电与港口排放）；公式形式在件内注释给出
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 容积 m³（0.5..40）、密度 t/m³、充满系数 0.4..1.0、周期 s
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fGrabVolM3     : REAL                   ｜ 抓斗额定容积 m³
// [IN  ] fBulkDensity   : REAL                   ｜ 物料堆积密度 t/m³
// [IN  ] fFillFactor    : REAL                   ｜ 充满系数 0..1
// [IN  ] fCycleSec      : REAL                   ｜ 单循环时间 s
// [OUT ] fGrabTons      : REAL                   ｜ 单斗质量 t
// [OUT ] fRateTph       : REAL                   ｜ 小时效率 t/h
// [OUT ] bLow           : BOOL                   ｜ 效率低于 300 t/h（需查挂壁）
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// 计算口径 / formula: grab = V·ρ·fill ；rate = grab·3600/cycle
// 调用示例 / usage:
//   bV := FC_DL_PortGrabUnloadRate(fGrabVolM3 := 12.0, fBulkDensity := 1.6, fFillFactor := 0.8,
//             fCycleSec := 55.0, fGrabTons => fG, fRateTph => fR, bLow => bL, bOk => bOk);
//     // 单斗 15.36 t；效率 1005 t/h
// 扫描周期 / scan:  每船开工前按货种设一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortGrabUnloadRate : BOOL
VAR_INPUT
    fGrabVolM3     : REAL                  ;  // 抓斗额定容积 m³ / Grab rated volume
    fBulkDensity   : REAL                  ;  // 物料堆积密度 t/m³ / Bulk density
    fFillFactor    : REAL                  ;  // 充满系数 0..1 / Fill factor
    fCycleSec      : REAL                  ;  // 单循环时间 s / Cycle time per grab
END_VAR
VAR_OUTPUT
    fGrabTons      : REAL                  ;  // 单斗质量 t / Tonnes per grab
    fRateTph       : REAL                  ;  // 小时效率 t/h / Hourly rate in tonnes per hour
    bLow           : BOOL                  ;  // 效率低于 300 t/h（需查挂壁） / Rate below 300, check sticking
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR CONSTANT
    DL_SEC_HOUR          : REAL       := 3600.0        ;  // 秒每小时 / Seconds per hour
    DL_GRAB_LIM          : REAL       := 300.0         ;  // 效率告警门限 t/h / Rate warning threshold
END_VAR

(* 段 0：出口预置 *)
FC_DL_PortGrabUnloadRate := FALSE;
bOk := FALSE; bLow := FALSE;
fGrabTons := 0.0; fRateTph := 0.0;

(* 段 1：全域闸 *)
IF (fGrabVolM3 < 0.5) OR (fGrabVolM3 > 40.0) THEN RETURN; END_IF;      // 容积越界 / Volume out of range
IF (fBulkDensity <= 0.0) OR (fBulkDensity > 6.0) THEN RETURN; END_IF;  // 密度越界 / Density out of range
IF (fFillFactor < 0.4) OR (fFillFactor > 1.0) THEN RETURN; END_IF;     // 充满系数越界 / Fill factor out of range
IF (fCycleSec < 20.0) OR (fCycleSec > 300.0) THEN RETURN; END_IF;      // 周期越界 / Cycle out of range

(* 段 2：计算 *)
fGrabTons := fGrabVolM3 * fBulkDensity * fFillFactor;                  // 单斗质量 / Tonnes per grab
fRateTph := fGrabTons * DL_SEC_HOUR / fCycleSec;                       // 小时效率 / Hourly rate
bLow := fRateTph < DL_GRAB_LIM;                                        // 低效提示 / Low rate hint
bOk := TRUE;
FC_DL_PortGrabUnloadRate := bOk;

END_FUNCTION
