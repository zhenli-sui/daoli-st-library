(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OreBlendRatioSolve
 * 类型 (Type)           : FC（矿山：两仓配矿比例求解）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山选矿配料
 * 功能 (Function)       : 高品位矿与低品位矿按比例混合进厂，是最直接的品位调节
 *                         手段。给定两仓品位与目标品位，比例可解析求出：
 *                         x = (G目标 − G低) / (G高 − G低)。难点不在公式，而在
 *                         "解出来不可行"的情况——目标品位高于高品位仓或低于低品位仓
 *                         时，任何比例都达不到，必须报不可行而不是给个钳位值假装
 *                         能配。本件同时输出实际可达品位与偏差，便于配矿工判断
 *                         "差多少、要不要换仓"，并按总给料折算各仓流量设定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据两组分线性配矿（品位加权）
 *                         物料平衡方程独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 品位单位任意（%TFe、g/t 均可），两仓必须同单位。
 *                         rRatioA 为高品位仓占比 0..1；bFeasible=FALSE 时该值
 *                         为钳位后的最接近方案，仅供显示，不得下发给配料秤。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rGradeHigh   : REAL ｜ 高品位仓品位
// [IN   ] rGradeLow    : REAL ｜ 低品位仓品位
// [IN   ] rGradeTarget : REAL ｜ 目标品位
// [IN   ] rTolPct      : REAL ｜ 允许品位偏差（%）
// [IN   ] rTotalTph    : REAL ｜ 总给料量（t/h，0 表示不折算流量）
// [OUT  ] rRatioA      : REAL ｜ 高品位仓占比（0..1）
// [OUT  ] rRatioB      : REAL ｜ 低品位仓占比（0..1）
// [OUT  ] rGradeOut    : REAL ｜ 混合后实际品位
// [OUT  ] rDevPct      : REAL ｜ 相对目标偏差（%）
// [OUT  ] rTphHigh     : REAL ｜ 高品位仓流量（t/h）
// [OUT  ] rTphLow      : REAL ｜ 低品位仓流量（t/h）
// [OUT  ] bFeasible    : BOOL ｜ 目标可达
// [OUT  ] bGradeEqual  : BOOL ｜ 两仓品位相同（比例任意）
// 调用示例 / usage:
//   bOk := FC_DL_OreBlendRatioSolve(rGradeHigh := 62.5, rGradeLow := 41.0,
//       rGradeTarget := 55.0, rTolPct := 1.0, rTotalTph := 600.0,
//       rRatioA => rA, rRatioB => rB, rGradeOut => rG, rDevPct => rD,
//       rTphHigh => rTH, rTphLow => rTL, bFeasible => bF, bGradeEqual => bE);
// 扫描周期 / scan:   纯函数；换仓或目标变更时调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 四则，跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_OreBlendRatioSolve : BOOL
VAR_INPUT
    rGradeHigh   : REAL;
    rGradeLow    : REAL;
    rGradeTarget : REAL;
    rTolPct      : REAL := 1.0;
    rTotalTph    : REAL := 0.0;
END_VAR
VAR_OUTPUT
    rRatioA    : REAL;
    rRatioB    : REAL;
    rGradeOut  : REAL;
    rDevPct    : REAL;
    rTphHigh   : REAL;
    rTphLow    : REAL;
    bFeasible  : BOOL;
    bGradeEqual : BOOL;
END_VAR
VAR
    rSpan : REAL;
    rX    : REAL;
    rY    : REAL;
END_VAR

FC_DL_OreBlendRatioSolve := FALSE;
rRatioA := 0.0;
rRatioB := 0.0;
rGradeOut := 0.0;
rDevPct := 0.0;
rTphHigh := 0.0;
rTphLow := 0.0;
bFeasible := FALSE;
bGradeEqual := FALSE;

rSpan := rGradeHigh - rGradeLow;

// 两仓品位相同：只要目标等于该品位即任意比例可行，否则物理上不可达
IF ABS(rSpan) < 0.0001 THEN
    bGradeEqual := TRUE;
    rRatioA := 0.5;
    rRatioB := 0.5;
    rGradeOut := rGradeHigh;
    IF ABS(rGradeTarget - rGradeHigh) <= ABS(rGradeTarget) * rTolPct / 100.0 THEN
        bFeasible := TRUE;
    END_IF
ELSE
    rX := (rGradeTarget - rGradeLow) / rSpan;   // 高品位仓所需占比
    IF (rX >= 0.0) AND (rX <= 1.0) THEN
        rRatioA := rX;
        bFeasible := TRUE;
    ELSIF rX > 1.0 THEN
        rRatioA := 1.0;                         // 目标高于高品位仓：配不出来
        bFeasible := FALSE;
    ELSE
        rRatioA := 0.0;                         // 目标低于低品位仓：同样配不出来
        bFeasible := FALSE;
    END_IF
    rRatioB := 1.0 - rRatioA;
    rGradeOut := rRatioA * rGradeHigh + rRatioB * rGradeLow;
    IF rGradeTarget <> 0.0 THEN
        rDevPct := (rGradeOut - rGradeTarget) / rGradeTarget * 100.0;
    END_IF
END_IF

// 折算流量：不可行时也给出，但调用方须按 bFeasible 决定是否下发
IF rTotalTph > 0.0 THEN
    rY := rTotalTph;
    rTphHigh := rY * rRatioA;
    rTphLow := rY * rRatioB;
END_IF

FC_DL_OreBlendRatioSolve := bFeasible;

END_FUNCTION
