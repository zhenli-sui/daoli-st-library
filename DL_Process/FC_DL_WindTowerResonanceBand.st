(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindTowerResonanceBand
 * 类型 (Type)           : FC（风电：塔架共振转速禁行带判定）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       : 叶轮转频（1P）与其叶片通过频率（3P）在升速/降速过程
 *                         中必然扫过塔架一阶频率。若在共振带内停留，塔架会持
 *                         续放大振动。控制要求不是"禁止经过"，而是"禁止停留"
 *                         ——必须快速穿越。本件判定 1P/3P 是否落入塔架频率的
 *                         ±rBandPct 带内，并给出"加速穿越"或"降速退回"的方向
 *                         与目标转速，供主控在带内时禁用转速保持。
 *                         现场价值：这是避免塔架疲劳与共振停机的基本保护，方向
 *                         判错会导致机组卡在共振带内反复启停。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据结构动力学共振避让
 *                         （1P/3P 与塔架一阶频率分离）与 GB/T 18451.1 独立
 *                         实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 转速 rpm（叶轮），频率 Hz。1P = rpm/60，
 *                         nP = nBlades × 1P。带内判定含边界（闭区间）。
 *                         穿越方向：当前转速已高于带中心 → 继续加速；否则降速
 *                         退回带下沿以下。目标转速按带边 ×(1±rMarginPct)。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rRotorRpm    : REAL ｜ 叶轮转速（rpm）
// [IN   ] rTowerFreqHz : REAL ｜ 塔架一阶频率（Hz），典型 0.25~0.35
// [IN   ] nBlades      : INT  ｜ 叶片数（3）
// [IN   ] rBandPct     : REAL ｜ 禁行带半宽（%），建议 10
// [IN   ] rMarginPct   : REAL ｜ 目标转速越出带边的余量（%），建议 5
// [OUT  ] rFreq1P      : REAL ｜ 1P 频率（Hz）
// [OUT  ] rFreqNP      : REAL ｜ 叶片通过频率（Hz）
// [OUT  ] bInBand1P    : BOOL ｜ 1P 在禁行带内
// [OUT  ] bInBandNP    : BOOL ｜ nP 在禁行带内
// [OUT  ] bForbidHold  : BOOL ｜ 禁止转速保持（必须穿越）
// [OUT  ] nPassDir     : INT  ｜ 穿越方向 +1 加速 / −1 降速 / 0 无需
// [OUT  ] rRpmTarget   : REAL ｜ 建议目标转速（rpm）
// [OUT  ] bValid       : BOOL ｜ 入参可用
// 调用示例 / usage: nRc := FC_DL_WindTowerResonanceBand(rRotorRpm := 9.6,
//     rTowerFreqHz := 0.30, nBlades := 3, rBandPct := 10.0, rMarginPct := 5.0,
//     rFreq1P => rF1, rFreqNP => rFn, bInBand1P => bB1, bInBandNP => bBn,
//     bForbidHold => bFH, nPassDir => nDir, rRpmTarget => rTgt, bValid => bOk);
// 扫描周期 / scan:   纯函数；随主控 100ms 调用；穿越动作本身由主控斜坡实现
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_WindTowerResonanceBand : INT
VAR_INPUT
    rRotorRpm    : REAL;
    rTowerFreqHz : REAL;
    nBlades      : INT;
    rBandPct     : REAL;
    rMarginPct   : REAL;
END_VAR
VAR_OUTPUT
    rFreq1P    : REAL;
    rFreqNP    : REAL;
    bInBand1P  : BOOL;
    bInBandNP  : BOOL;
    bForbidHold: BOOL;
    nPassDir   : INT;
    rRpmTarget : REAL;
    bValid     : BOOL;
END_VAR
VAR
    rLo     : REAL;
    rHi     : REAL;
    rF1Lo   : REAL;
    rF1Hi   : REAL;
    rFpLo   : REAL;
    rFpHi   : REAL;
    rRpmLo  : REAL;
    rRpmHi  : REAL;
END_VAR

FC_DL_WindTowerResonanceBand := 0;
rFreq1P := 0.0;
rFreqNP := 0.0;
bInBand1P := FALSE;
bInBandNP := FALSE;
bForbidHold := FALSE;
nPassDir := 0;
rRpmTarget := 0.0;
bValid := FALSE;

IF (rRotorRpm >= 0.0) AND (rTowerFreqHz > 0.05) AND (rTowerFreqHz < 5.0)
   AND (nBlades >= 2) AND (nBlades <= 5) AND (rBandPct > 0.0) AND (rBandPct < 50.0) THEN

    (* 1) 塔架禁行带（闭区间） *)
    rLo := rTowerFreqHz * (1.0 - rBandPct / 100.0);
    rHi := rTowerFreqHz * (1.0 + rBandPct / 100.0);

    (* 2) 1P 与 nP *)
    rFreq1P := rRotorRpm / 60.0;
    rFreqNP := rFreq1P * INT_TO_REAL(nBlades);

    IF (rFreq1P >= rLo) AND (rFreq1P <= rHi) THEN
        bInBand1P := TRUE;
    END_IF
    IF (rFreqNP >= rLo) AND (rFreqNP <= rHi) THEN
        bInBandNP := TRUE;
    END_IF

    (* 3) 转速换算出的带边（用于给目标转速） *)
    rRpmLo := rLo * 60.0;
    rRpmHi := rHi * 60.0;

    IF bInBand1P OR bInBandNP THEN
        bForbidHold := TRUE;

        (* 4) 穿越方向：已过带中心则加速穿出，否则降速退回带下沿 *)
        IF rRotorRpm >= (rTowerFreqHz * 60.0) THEN
            nPassDir := 1;
            rRpmTarget := rRpmHi * (1.0 + rMarginPct / 100.0);
        ELSE
            nPassDir := -1;
            rRpmTarget := rRpmLo * (1.0 - rMarginPct / 100.0);
            IF rRpmTarget < 0.0 THEN
                rRpmTarget := 0.0;
            END_IF
        END_IF
    ELSE
        nPassDir := 0;
        rRpmTarget := rRotorRpm;
    END_IF
    bValid := TRUE;
ELSE
    FC_DL_WindTowerResonanceBand := 1;
END_IF

END_FUNCTION
