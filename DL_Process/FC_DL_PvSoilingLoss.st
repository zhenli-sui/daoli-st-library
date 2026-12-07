(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvSoilingLoss
 * 类型 (Type)           : FC（光伏积灰损失估算与清洗决策）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏
 * 功能 (Function)       : 积灰损失用"同样辐照下的归一化发电量对比"来算：把
 *                         本串（脏）与同站刚清洗过的参考串（净）在同一时段、
 *                         同一辐照下归一，比值损失即积灰损失。同时扣除有效
 *                         降雨的自清洁量（小雨 5~15mm 反而把灰糊成泥，判据须
 *                         区分"冲洗雨"与"糊灰雨"）。
 *                         现场价值：清洗一次几万元，靠"感觉脏了"清洗是浪费；
 *                         损失率超过 3%~5% 且清洗成本可回收时才该洗。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61724-1（归一化效率
 *                         对比口径）与 GB/T 19964 运维导则中积灰与清洗要求
 *                         独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 两侧发电量必须同窗、同朝向、同倾角；参考串必须近期
 *                         清洗（≤7 天）。降雨只做"折算扣减"，不改变实测损失；
 *                         清洗建议阈值由调用方给定，不写死经济性结论。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSoiledKwh   : REAL ｜ 脏串窗口发电量（kWh，已按辐照归一为 STC 等效）
// [IN   ] rCleanKwh    : REAL ｜ 参考净串窗口发电量（同窗同辐照归一）
// [IN   ] rRainMm      : REAL ｜ 窗口内累计降雨（mm）
// [IN   ] rWashRainMm  : REAL ｜ 有效冲洗雨阈值（mm，建议 15）
// [IN   ] rCleanThPct  : REAL ｜ 触发清洗的损失阈值（%，建议 4）
// [OUT  ] rLossPct     : REAL ｜ 积灰损失率（%）
// [OUT  ] rAdjLossPct  : REAL ｜ 扣除有效降雨自清洁后的折算损失率（%）
// [OUT  ] bNeedClean   : BOOL ｜ 建议安排清洗
// [OUT  ] bValid       : BOOL ｜ 参考串有效（>0.1kWh）
// 调用示例 / usage: FC_DL_PvSoilingLoss(rSoiledKwh := 48.2, rCleanKwh := 50.1,
//   rRainMm := 3.0, rWashRainMm := 15.0, rCleanThPct := 4.0,
//   rLossPct => rLoss, rAdjLossPct => rAdj, bNeedClean => bClean, bValid => bOk);
// 扫描周期 / scan:   纯函数；每日统计窗结束调用一次（积灰是慢变量，无需高频）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvSoilingLoss : INT
VAR_INPUT
    rSoiledKwh  : REAL;
    rCleanKwh   : REAL;
    rRainMm     : REAL;
    rWashRainMm : REAL;
    rCleanThPct : REAL;
END_VAR
VAR_OUTPUT
    rLossPct    : REAL;
    rAdjLossPct : REAL;
    bNeedClean  : BOOL;
    bValid      : BOOL;
END_VAR
VAR
    rLoss  : REAL;
    rSelf  : REAL;
END_VAR

FC_DL_PvSoilingLoss := 0;
rLossPct := 0.0;
rAdjLossPct := 0.0;
bNeedClean := FALSE;
bValid := FALSE;

IF (rCleanKwh > 0.1) AND (rSoiledKwh >= 0.0) THEN
    bValid := TRUE;
    rLoss := (1.0 - rSoiledKwh / rCleanKwh) * 100.0;
    IF rLoss < 0.0 THEN
        rLoss := 0.0;      // 脏串反而高，通常是参考串选错或朝向不同
    END_IF
    rLossPct := rLoss;

    (* 有效冲洗雨（≥阈值）自清洁折算：按经验给出线性扣减，最多扣 2/3 *)
    IF (rWashRainMm > 0.0) AND (rRainMm >= rWashRainMm) THEN
        rSelf := rLoss * 0.66;
    ELSIF (rWashRainMm > 0.0) AND (rRainMm > 5.0) THEN
        (* 5mm~阈值：小雨只糊灰，不扣减（这一段是现场最常见的误判点） *)
        rSelf := 0.0;
    ELSE
        rSelf := 0.0;
    END_IF

    rAdjLossPct := rLoss - rSelf;
    IF rAdjLossPct < 0.0 THEN
        rAdjLossPct := 0.0;
    END_IF

    bNeedClean := (rAdjLossPct >= rCleanThPct);
END_IF

END_FUNCTION
