(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumCalendarGapToDensity
 * 类型 (Type)           : FC（锂电辊压：辊缝 → 压实密度换算与辊缝修正量）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电
 * 功能 (Function)       : 辊压工序的操作量是"辊缝（µm）"，质量指标是"压实密度
 *                         （g/cm3）"。二者之间还有回弹：出口厚度并不等于辊缝，
 *                         而是辊缝加上按压缩量比例回弹的部分。忽略回弹会把手
 *                         调方向调反（越压越松时继续减辊缝）。本件按"出口厚度
 *                         = 辊缝 + k×(来料厚度 − 辊缝)"估算出口厚度，换算出
 *                         压实密度，并按密度偏差给出辊缝修正量（带限幅）。
 *                         现场价值：换规格时辊缝一次到位，减少试压废料。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据粉末压实（面密度守恒 +
 *                         弹性回弹）与 GB/T 24533 极片压实要求独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 面密度 mg/cm2、厚度 µm、密度 g/cm3。回弹系数 0~0.5
 *                         （0 = 完全塑性，无回弹）。修正量限幅 ±rGapStepMax µm，
 *                         避免一次调过头。密度换算恒等式：g/cm3 = (mg/cm2×10)
 *                         ÷ (µm) —— 单位恰好相消，无需再乘系数。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rArealMgCm2 : REAL ｜ 单面面密度（mg/cm2）
// [IN   ] rThkInUm    : REAL ｜ 辊压前来料厚度（µm）
// [IN   ] rGapUm      : REAL ｜ 当前辊缝设定（µm）
// [IN   ] rSpringback : REAL ｜ 回弹系数（0~0.5），典型 0.10~0.25
// [IN   ] rDensityTgt : REAL ｜ 目标压实密度（g/cm3）
// [IN   ] rGain      : REAL ｜ 修正增益（0~1.5），建议 0.6
// [IN   ] rGapStepMax: REAL ｜ 单次修正限幅（µm），建议 5.0
// [OUT  ] rThkOutUm   : REAL ｜ 估算出口厚度（µm）
// [OUT  ] rDensity    : REAL ｜ 估算压实密度（g/cm3）
// [OUT  ] rDensityErr : REAL ｜ 密度偏差（g/cm3，正=偏松）
// [OUT  ] rGapCorr    : REAL ｜ 建议辊缝修正量（µm，正=加大辊缝）
// [OUT  ] bValid      : BOOL ｜ 入参可用
// 调用示例 / usage: nRc := FC_DL_LithiumCalendarGapToDensity(rArealMgCm2 := 18.5,
//     rThkInUm := 190.0, rGapUm := 128.0, rSpringback := 0.18,
//     rDensityTgt := 1.62, rGain := 0.6, rGapStepMax := 5.0,
//     rThkOutUm => rOut, rDensity => rDen, rDensityErr => rErr,
//     rGapCorr => rCorr, bValid => bOk);
// 扫描周期 / scan:   纯函数；换规格或每 5~10s 跟随测厚刷新；无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_LithiumCalendarGapToDensity : INT
VAR_INPUT
    rArealMgCm2 : REAL;
    rThkInUm    : REAL;
    rGapUm      : REAL;
    rSpringback : REAL;
    rDensityTgt : REAL;
    rGain       : REAL;
    rGapStepMax : REAL;
END_VAR
VAR_OUTPUT
    rThkOutUm   : REAL;
    rDensity    : REAL;
    rDensityErr : REAL;
    rGapCorr    : REAL;
    bValid      : BOOL;
END_VAR
VAR
    rCompress : REAL;
    rCorr     : REAL;
END_VAR

FC_DL_LithiumCalendarGapToDensity := 0;
rThkOutUm := 0.0;
rDensity := 0.0;
rDensityErr := 0.0;
rGapCorr := 0.0;
bValid := FALSE;

IF (rArealMgCm2 > 0.0) AND (rThkInUm > 1.0) AND (rGapUm > 0.0)
   AND (rGapUm < rThkInUm) AND (rSpringback >= 0.0) AND (rSpringback < 0.5)
   AND (rDensityTgt > 0.1) THEN

    (* 1) 压缩量 = 来料厚度 − 辊缝；出口厚度 = 辊缝 + 回弹量 *)
    rCompress := rThkInUm - rGapUm;
    rThkOutUm := rGapUm + rSpringback * rCompress;

    IF rThkOutUm > 0.5 THEN
        (* 2) 单位恒等：mg/cm2 × 10 ÷ µm = g/cm3 *)
        rDensity := (rArealMgCm2 * 10.0) / rThkOutUm;
        rDensityErr := rDensityTgt - rDensity;

        (* 3) 辊缝修正：密度偏松（err>0）→ 减小辊缝；按厚度比例折算后限幅 *)
        IF rDensity > 0.01 THEN
            rCorr := (0.0 - rDensityErr) / rDensity * rThkOutUm * rGain;
            IF rCorr > rGapStepMax THEN
                rCorr := rGapStepMax;
            ELSIF rCorr < (0.0 - rGapStepMax) THEN
                rCorr := 0.0 - rGapStepMax;
            END_IF
            rGapCorr := rCorr;
        END_IF
        bValid := TRUE;
    END_IF
ELSE
    FC_DL_LithiumCalendarGapToDensity := 1;
END_IF

END_FUNCTION
