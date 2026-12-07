(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortYardRehandleCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口与散货码头
 * 功能 (Function)       :
 *   堆场翻箱率（rehandle ratio）与年翻箱量估算。
 *     随机提箱时，堆高 H、占用率 f 的贝位，目标箱上方平均还有 (H·f−1)/2 个箱，
 *     故每次提箱的翻箱数 = (H·f−1)/2；翻箱率 = 年提箱次数 × 该值 / 年吞吐箱量。
 *     为什么用随机模型而不是按序：出口箱进场顺序与装船顺序不一致，
 *     按序堆放的理想值 0 在实际业务里从未出现，用它做考核指标只会掩盖堆场拥堵。
 *     降低翻箱率的正解是缩小组贝或加大堆高配比，而不是提高司机速度。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 18435（港口装卸术语）、JTS 165（海港总体设计规范）装卸能力与泊位通过能力章节、GB 16994（油码头安全）富余水深惯例、PIANC WG 报告（岸电与港口排放）；公式形式在件内注释给出
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 堆高 2..8 层；占用率 50..98%；输出翻箱率（次/提箱）
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nStackHigh     : INT                    ｜ 平均堆高层数
// [IN  ] fFillPct       : REAL                   ｜ 贝位占用率 %
// [IN  ] nRetrievesYear : REAL                   ｜ 年提箱次数（提箱动作）
// [IN  ] fThroughputTeu : REAL                   ｜ 年吞吐箱量 TEU
// [OUT ] fRehandlePerMove : REAL                   ｜ 每次提箱平均翻箱数
// [OUT ] fRehandleYear  : REAL                   ｜ 年翻箱量（次）
// [OUT ] fRehandleRatio : REAL                   ｜ 翻箱率（翻箱/吞吐）
// [OUT ] bHighRisk      : BOOL                   ｜ 翻箱率超 0.8
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// [LOC ] fStackMean     : REAL                   ｜ 平均在堆层数
// 计算口径 / formula: rh/move = (H·f/100 − 1)/2（下限 0） ；ratio = rhTotal/throughput
// 调用示例 / usage:
//   bV := FC_DL_PortYardRehandleCalc(nStackHigh := 4, fFillPct := 85.0,
//             nRetrievesYear := 420000.0, fThroughputTeu := 900000.0,
//             fRehandlePerMove => fR, fRehandleYear => fRY, fRehandleRatio => fRR,
//             bHighRisk => bH, bOk => bOk);
//     // (4×0.85−1)/2 = 1.2 次/提箱；年 50.4 万次；翻箱率 0.56
// 扫描周期 / scan:  月度堆场绩效复盘；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortYardRehandleCalc : BOOL
VAR_INPUT
    nStackHigh     : INT                   ;  // 平均堆高层数 / Average stacking height in tiers
    fFillPct       : REAL                  ;  // 贝位占用率 % / Bay occupancy in percent
    nRetrievesYear : REAL                  ;  // 年提箱次数（提箱动作） / Annual retrieve moves
    fThroughputTeu : REAL                  ;  // 年吞吐箱量 TEU / Annual throughput in TEU
END_VAR
VAR_OUTPUT
    fRehandlePerMove : REAL                  ;  // 每次提箱平均翻箱数 / Rehandles per retrieve
    fRehandleYear  : REAL                  ;  // 年翻箱量（次） / Annual rehandle moves
    fRehandleRatio : REAL                  ;  // 翻箱率（翻箱/吞吐） / Rehandle ratio over throughput
    bHighRisk      : BOOL                  ;  // 翻箱率超 0.8 / Rehandle ratio above 0.8
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fStackMean     : REAL                  ;  // 平均在堆层数 / Mean stacked containers
END_VAR
VAR CONSTANT
    DL_RH_LIM            : REAL       := 0.8           ;  // 翻箱率告警门限 / Rehandle ratio warning threshold
    DL_TIER_MAX          : INT        := 10            ;  // 堆高上限（防误填） / Tier upper bound guard
END_VAR

(* 段 0：出口预置 *)
FC_DL_PortYardRehandleCalc := FALSE;
bOk := FALSE; bHighRisk := FALSE;
fRehandlePerMove := 0.0; fRehandleYear := 0.0; fRehandleRatio := 0.0;
fStackMean := 0.0;

(* 段 1：全域闸 *)
IF (nStackHigh < 2) OR (nStackHigh > DL_TIER_MAX) THEN RETURN; END_IF;      // 堆高越界 / Tier out of range
IF (fFillPct < 50.0) OR (fFillPct > 98.0) THEN RETURN; END_IF;              // 占用率越界 / Occupancy out of range
IF (nRetrievesYear < 1000.0) OR (nRetrievesYear > 1.0E7) THEN RETURN; END_IF; // 年提箱越界 / Retrieves out of range
IF (fThroughputTeu <= 0.0) THEN RETURN; END_IF;                             // 吞吐必须为正 / Throughput must be positive

(* 段 2：计算（比值小于 1 时置 0，避免负翻箱） *)
fStackMean := INT_TO_REAL(nStackHigh) * fFillPct / 100.0;                   // 平均在堆层数 / Mean stacked containers
fRehandlePerMove := (fStackMean - 1.0) / 2.0;                               // 随机提箱翻箱数 / Random-access rehandles
IF fRehandlePerMove < 0.0 THEN fRehandlePerMove := 0.0; END_IF;             // 负值兜底 / Negative floor
fRehandleYear := fRehandlePerMove * nRetrievesYear;                         // 年翻箱量 / Annual rehandles
fRehandleRatio := fRehandleYear / fThroughputTeu;                           // 翻箱率 / Ratio
bHighRisk := fRehandleRatio > DL_RH_LIM;                                    // 超门限 / Above threshold
bOk := TRUE;
FC_DL_PortYardRehandleCalc := bOk;

END_FUNCTION
