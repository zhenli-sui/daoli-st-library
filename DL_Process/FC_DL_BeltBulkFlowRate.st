(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BeltBulkFlowRate
 * 类型 (Type)           : FC（矿山：带式输送机瞬时输送量核算）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山选矿输送
 * 功能 (Function)       : 皮带秤贵且需标定，很多中段皮带只有"带速 + 料层厚度"两个
 *                         信号。本件按 Q = 线密度 × 带速 × 倾角修正 折算瞬时输送量：
 *                         线密度由料层截面与堆积密度估得，倾角修正按"上运每度约
 *                         减 0.4% 有效输送能力"（物料下滑与装料不满的合并效果）估算。
 *                         输出还给出相对额定能力的利用率，用于判断"是皮带满了还是
 *                         上游没料"——这两者的处置完全不同（提速 vs 查料仓）。
 *                         若现场有皮带秤实测值，可直接用 rTphMeas 覆盖本估算。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据带式输送机输送量
 *                         Q = 3.6·q·v 通行公式与倾角对输送能力的折减经验独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 线密度单位 kg/m，带速 m/s，输出 t/h。rTphMeas > 0 时
 *                         以实测为准，估算值仅作对照（两者偏差用于皮带秤漂移检查）。
 *                         倾角修正只对正倾角（上运）生效，下运不减。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rLoadKgM      : REAL ｜ 料层线密度（kg/m）
// [IN   ] rBeltSpeedMs  : REAL ｜ 带速（m/s）
// [IN   ] rInclineDeg   : REAL ｜ 倾角（°，上运为正）
// [IN   ] rRatedTph     : REAL ｜ 额定输送能力（t/h，0 表示不判利用率）
// [IN   ] rTphMeas      : REAL ｜ 皮带秤实测（t/h，0 表示无）
// [OUT  ] rTphEst       : REAL ｜ 估算输送量（t/h）
// [OUT  ] rTphUsed      : REAL ｜ 采用值（有实测取实测）
// [OUT  ] rUtilPct      : REAL ｜ 利用率（%）
// [OUT  ] rIncFactor    : REAL ｜ 倾角修正系数
// [OUT  ] rScaleDevPct  : REAL ｜ 实测与估算偏差（%，正为实测偏大）
// [OUT  ] bEstOnly      : BOOL ｜ 仅有估算值（无皮带秤）
// 调用示例 / usage:
//   rTph := FC_DL_BeltBulkFlowRate(rLoadKgM := rLoad, rBeltSpeedMs := rV,
//       rInclineDeg := 14.0, rRatedTph := 1200.0, rTphMeas := rScaleTph,
//       rTphEst => rE, rTphUsed => rU, rUtilPct => rP, rIncFactor => rIF,
//       rScaleDevPct => rSD, bEstOnly => bOnly);
// 扫描周期 / scan:   纯函数；建议 1 s 调用一次（输送量变化较慢）
// 运行环境 / env:   IEC 61131-3 标准 ST；需 SIN 或等价查表，本件用线性折减
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_BeltBulkFlowRate : REAL
VAR_INPUT
    rLoadKgM     : REAL;
    rBeltSpeedMs : REAL;
    rInclineDeg  : REAL := 0.0;
    rRatedTph    : REAL := 0.0;
    rTphMeas     : REAL := 0.0;
END_VAR
VAR_OUTPUT
    rTphEst      : REAL;
    rTphUsed     : REAL;
    rUtilPct     : REAL;
    rIncFactor   : REAL;
    rScaleDevPct : REAL;
    bEstOnly     : BOOL;
END_VAR
VAR
    rQ  : REAL;
    rDg : REAL;
END_VAR

FC_DL_BeltBulkFlowRate := 0.0;
rTphEst := 0.0;
rTphUsed := 0.0;
rUtilPct := 0.0;
rIncFactor := 1.0;
rScaleDevPct := 0.0;
bEstOnly := TRUE;

IF (rLoadKgM <= 0.0) OR (rBeltSpeedMs <= 0.0) THEN
    RETURN;
END_IF

// 1) 基础输送量：kg/m × m/s × 3.6 = t/h
rQ := rLoadKgM * rBeltSpeedMs * 3.6;

// 2) 倾角折减：上运每度约减 0.4%，下限 0.6（陡倾角另有专门校核，这里只做量级修正）
rDg := rInclineDeg;
IF rDg > 0.0 THEN
    rIncFactor := 1.0 - rDg * 0.004;
    IF rIncFactor < 0.6 THEN
        rIncFactor := 0.6;
    END_IF
END_IF

rTphEst := rQ * rIncFactor;

// 3) 实测优先：皮带秤存在时以实测为准，估算值只用于漂移比对
IF rTphMeas > 0.0 THEN
    bEstOnly := FALSE;
    rTphUsed := rTphMeas;
    IF rTphEst > 0.0 THEN
        rScaleDevPct := (rTphMeas - rTphEst) / rTphEst * 100.0;
    END_IF
ELSE
    rTphUsed := rTphEst;
    bEstOnly := TRUE;
END_IF

IF rRatedTph > 0.0 THEN
    rUtilPct := rTphUsed / rRatedTph * 100.0;
END_IF

FC_DL_BeltBulkFlowRate := rTphUsed;

END_FUNCTION
