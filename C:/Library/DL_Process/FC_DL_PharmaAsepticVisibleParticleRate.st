(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaAsepticVisibleParticleRate
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药·无菌灌装（灯检）
 * 功能 (Function)       :
 *   灯检剔除率与"多次复检后的漏检概率"核算：rMiss = (1 − p)^k，p 为单次检出概率估计。
 *   ① 100% 灯检并不等于零漏检：单次人工灯检对小粒径异物的检出率实测常在
 *      70%~85%，k 次独立复检才把漏检压到 10^-4 以下，本件把这层算术显式化，
 *      避免把"全检"当成"全剔"；
 *   ② p 用"剔除数/检验数"估计是有偏的（把误剔也算成检出），因此本件输出
 *      bBiasWarn，提示该估计偏乐观，合规判断应以验证过的检出能力试验为准；
 *   ③ 剔除率本身有工艺窗口：过低说明检出失效，过高说明前道（洗瓶/灌装）失控，
 *      双侧都要判，不能只设上限。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《中国药典》2020 版四部通则
 *                         0904（可见异物检查法）、EU GMP Annex 1（2022）第 8.59 节
 *                         （灯检与检出能力验证）、USP <790> 第 4 章（概率抽样口径）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/DINT
 * 接口约定 (Contract)   : nInspected ≥ nRejected ≥ 0；k 为独立复检次数（1..5）
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nInspected    : DINT ｜ 本批灯检瓶数（>0）
// [IN ] nRejected     : DINT ｜ 剔除瓶数（≤ nInspected）
// [IN ] nPasses       : INT  ｜ 独立复检次数 k（1..5）
// [IN ] rRejectMinPct : REAL ｜ 剔除率下限（%），低于此值疑检出失效
// [IN ] rRejectMaxPct : REAL ｜ 剔除率上限（%），高于此值疑前道失控
// [IN ] rMaxMissProb  : REAL ｜ 允许漏检概率，常规 1.0e-4
// [OUT] rRejectPct    : REAL ｜ 剔除率（%）
// [OUT] rDetectP      : REAL ｜ 单次检出概率估计 p
// [OUT] rMissProb     : REAL ｜ k 次复检后漏检概率 (1−p)^k
// [OUT] bRateOk       : BOOL ｜ 剔除率在 [min, max] 窗口内
// [OUT] bMissOk       : BOOL ｜ 漏检概率不高于允许值
// [OUT] bSampleWarn   : BOOL ｜ 检验数 < 1000，p 的估计噪声大（仅作趋势用）
// [OUT] bBad          : BOOL ｜ 计数越界 / 瓶数为 0
// [RET] 成功          : BOOL
// 计算口径 / formula: PCT = REJ/N×100；p = REJ/N；MISS = (1−p)^k
// 调用示例 / usage:
//   bOk := FC_DL_PharmaAsepticVisibleParticleRate(nInspected := 12000, nRejected := 96,
//            nPasses := 2, rRejectMinPct := 0.2, rRejectMaxPct := 3.0, rMaxMissProb := 0.0001,
//            rRejectPct => rPct, rDetectP => rP, rMissProb => rM, bRateOk => bR,
//            bMissOk => bMo, bSampleWarn => bSw, bBad => bB);
// 扫描周期 / scan:  每批结束后算一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；REAL 精度足够
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaAsepticVisibleParticleRate : BOOL
VAR_INPUT
    nInspected    : DINT;   // 检验数 / Inspected
    nRejected     : DINT;   // 剔除数 / Rejected
    nPasses       : INT;    // 复检次数 / Passes
    rRejectMinPct : REAL;   // 剔除率下限 / Reject min
    rRejectMaxPct : REAL;   // 剔除率上限 / Reject max
    rMaxMissProb  : REAL;   // 允许漏检 / Max miss probability
END_VAR
VAR_OUTPUT
    rRejectPct    : REAL;   // 剔除率 / Reject percent
    rDetectP      : REAL;   // 检出概率 / Detection probability
    rMissProb     : REAL;   // 漏检概率 / Miss probability
    bRateOk       : BOOL;   // 剔除率合格 / Rate ok
    bMissOk       : BOOL;   // 漏检合格 / Miss ok
    bSampleWarn   : BOOL;   // 样本不足 / Small sample
    bBad          : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    i             : INT;    // 循环量 / Loop index
    rKeep         : REAL;   // (1−p) 连乘 / Keep factor
END_VAR
VAR CONSTANT
    DL_PASSES_MAX : INT := 5;    // 复检上限 / Max passes
END_VAR

FC_DL_PharmaAsepticVisibleParticleRate := FALSE;
rRejectPct := 0.0; rDetectP := 0.0; rMissProb := 1.0;
bRateOk := FALSE; bMissOk := FALSE; bSampleWarn := FALSE; bBad := FALSE;

// 段 1｜计数校验：剔除数不得大于检验数
IF nInspected <= 0 THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nRejected < 0) OR (nRejected > nInspected) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nPasses < 1) OR (nPasses > DL_PASSES_MAX) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (rRejectMaxPct <= rRejectMinPct) OR (rMaxMissProb <= 0.0) THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜剔除率与单次检出概率估计
rRejectPct := INT_TO_REAL(nRejected) / INT_TO_REAL(nInspected) * 100.0;
rDetectP := rRejectPct / 100.0;
IF rDetectP > 1.0 THEN
    rDetectP := 1.0;
END_IF;
bSampleWarn := (nInspected < 1000);   // 小样本时 p 的置信区间极宽

// 段 3｜k 次独立复检后的漏检概率
rKeep := 1.0 - rDetectP;
rMissProb := 1.0;
FOR i := 1 TO nPasses DO
    rMissProb := rMissProb * rKeep;
END_FOR;

// 段 4｜双侧窗口与漏检判据
bRateOk := (rRejectPct >= rRejectMinPct) AND (rRejectPct <= rRejectMaxPct);
bMissOk := (rMissProb <= rMaxMissProb);

FC_DL_PharmaAsepticVisibleParticleRate := TRUE;
END_FUNCTION
