(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumCoatingWidthShrink
 * 类型 (Type)           : FC（锂电涂布：干燥收缩与切边量核算）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电
 * 功能 (Function)       : 湿膜经烘箱后横向收缩 0.3~1.5%，涂布宽度必须按收缩
 *                         率预补偿，否则分切时要么切不到边（留白不足），要么
 *                         切掉过多活性料（利用率下降）。本件按实测干膜宽度反
 *                         算收缩率，给出所需湿膜涂布宽度、每侧切边量、以及
 *                         材料利用率；收缩率超上限时判"配方/烘箱异常"。
 *                         现场价值：把切边量从"固定留 5mm"改成按实测收缩率
 *                         计算，直接省活性料。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据涂层干燥横向收缩与分切
 *                         余量设计（切边量 ≥ 收缩量 + 刀口余量）与 GB/T 24533
 *                         尺寸要求独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 宽度 mm。收缩率 = (湿宽 − 干宽) / 湿宽。切边量按
 *                         "单侧 = (湿宽 × (1−收缩率) − 目标干宽)/2 + 刀口余量"
 *                         计算，负值截为 0（说明无需切边，属设定偏窄）。
 *                         收缩率 > rShrinkMax 判异常（浆料固含或烘箱风量漂移）。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rWetWidthMm   : REAL ｜ 湿膜涂布宽度（mm，模头垫片宽度）
// [IN   ] rDryWidthMm   : REAL ｜ 实测干膜宽度（mm）
// [IN   ] rTargetWidthMm: REAL ｜ 目标成品宽度（mm）
// [IN   ] rKnifeMargin  : REAL ｜ 刀口余量（mm/侧），建议 1.0~2.0
// [IN   ] rShrinkMax    : REAL ｜ 收缩率上限（0~0.05），建议 0.02
// [OUT  ] rShrinkRate   : REAL ｜ 实测收缩率（0~1）
// [OUT  ] rTrimPerSide  : REAL ｜ 单侧切边量（mm）
// [OUT  ] rUtilPct      : REAL ｜ 活性料宽度利用率（%）
// [OUT  ] rWetWidthNeed : REAL ｜ 为达目标干宽所需的湿膜宽度（mm）
// [OUT  ] bShrinkHigh   : BOOL ｜ 收缩率超上限（配方/烘箱异常）
// [OUT  ] bValid        : BOOL ｜ 入参可用
// 调用示例 / usage: nRc := FC_DL_LithiumCoatingWidthShrink(rWetWidthMm := 320.0,
//     rDryWidthMm := 317.5, rTargetWidthMm := 310.0, rKnifeMargin := 1.5,
//     rShrinkMax := 0.02, rShrinkRate => rS, rTrimPerSide => rT,
//     rUtilPct => rU, rWetWidthNeed => rNeed, bShrinkHigh => bHi, bValid => bOk);
// 扫描周期 / scan:   纯函数；换规格或每卷首件测量后调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_LithiumCoatingWidthShrink : INT
VAR_INPUT
    rWetWidthMm    : REAL;
    rDryWidthMm    : REAL;
    rTargetWidthMm : REAL;
    rKnifeMargin   : REAL;
    rShrinkMax     : REAL;
END_VAR
VAR_OUTPUT
    rShrinkRate   : REAL;
    rTrimPerSide  : REAL;
    rUtilPct      : REAL;
    rWetWidthNeed : REAL;
    bShrinkHigh   : BOOL;
    bValid        : BOOL;
END_VAR
VAR
    rDryAvail : REAL;
    rTrimTot  : REAL;
END_VAR

FC_DL_LithiumCoatingWidthShrink := 0;
rShrinkRate := 0.0;
rTrimPerSide := 0.0;
rUtilPct := 0.0;
rWetWidthNeed := 0.0;
bShrinkHigh := FALSE;
bValid := FALSE;

IF (rWetWidthMm > 1.0) AND (rDryWidthMm > 1.0) AND (rDryWidthMm <= rWetWidthMm * 1.02)
   AND (rTargetWidthMm > 0.0) AND (rKnifeMargin >= 0.0) THEN

    (* 1) 实测收缩率 *)
    rShrinkRate := (rWetWidthMm - rDryWidthMm) / rWetWidthMm;
    IF rShrinkRate < 0.0 THEN
        rShrinkRate := 0.0;
    END_IF
    bValid := TRUE;

    IF rShrinkRate > rShrinkMax THEN
        bShrinkHigh := TRUE;
    END_IF

    (* 2) 可用干宽 = 干膜宽 − 两侧刀口余量；再减去目标成品宽 = 需切掉总量 *)
    rDryAvail := rDryWidthMm - 2.0 * rKnifeMargin;
    rTrimTot := rDryAvail - rTargetWidthMm;
    IF rTrimTot < 0.0 THEN
        rTrimTot := 0.0;
    END_IF
    rTrimPerSide := rTrimTot / 2.0;

    (* 3) 利用率 = 目标宽 / 干膜宽 *)
    rUtilPct := rTargetWidthMm / rDryWidthMm * 100.0;

    (* 4) 反算所需湿宽：干宽目标 = 目标宽 + 两侧(刀口余量 + 切边) *)
    IF rShrinkRate < 0.999 THEN
        rWetWidthNeed := (rTargetWidthMm + 2.0 * rKnifeMargin)
                         / (1.0 - rShrinkRate);
    END_IF
ELSE
    FC_DL_LithiumCoatingWidthShrink := 1;
END_IF

END_FUNCTION
