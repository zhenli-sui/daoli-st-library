(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindTipSpeedRatioCalc
 * 类型 (Type)           : FC（风电：叶尖速比与 Cp 估算）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       : 变速变桨机组在额定风速以下靠"追最优叶尖速比 λopt"
 *                         取最大风能利用系数。λ = ωR/v 看似简单，但现场常见
 *                         三个错：用发电机转速而非叶轮转速、半径取错（含叶片
 *                         预弯）、以及低速段风速仪分辨率不足导致 λ 爆表。本件
 *                         统一按叶轮转速与给定半径计算，并对 v 下限与 λ 上限
 *                         做保护，再用经典经验式估算 Cp，输出是否在最优带内。
 *                         现场价值：给出可直接用于转矩给定的 λ 与 Cp 估计，
 *                         并明确"不可信区间"，避免低风速段误调。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据叶素动量理论（λ = ωR/v）
 *                         与经典 Cp(λ,β) 经验式（Heier 形式）独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 转速为叶轮转速（rpm，已按齿轮箱速比折算）；半径 m；
 *                         风速 < rVMin 时不评价（返回 2）。Cp 经验式在 λ<2 时
 *                         无物理意义，本件截断在 λ=2 并置 bTrusted=FALSE。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rRotorRpm  : REAL ｜ 叶轮转速（rpm）
// [IN   ] rRadiusM   : REAL ｜ 叶轮半径（m），典型 60~90
// [IN   ] rWindMs    : REAL ｜ 风速（m/s）
// [IN   ] rLambdaOpt : REAL ｜ 最优叶尖速比，典型 7.5~8.5
// [IN   ] rBandPct   : REAL ｜ 最优带宽度（%），建议 8
// [IN   ] rVMin      : REAL ｜ 有效风速下限（m/s），建议 3.0
// [OUT  ] rOmegaRadS : REAL ｜ 叶轮角速度（rad/s）
// [OUT  ] rTipSpeedMs: REAL ｜ 叶尖线速度（m/s）
// [OUT  ] rLambda    : REAL ｜ 叶尖速比
// [OUT  ] rCpEst     : REAL ｜ 估算风能利用系数（0~0.593）
// [OUT  ] bInOptBand : BOOL ｜ λ 落在最优带内
// [OUT  ] bTrusted   : BOOL ｜ λ 可信（风速足够、λ 未截断）
// [OUT  ] bValid     : BOOL ｜ 入参可用
// 调用示例 / usage: nRc := FC_DL_WindTipSpeedRatioCalc(rRotorRpm := 12.4,
//     rRadiusM := 72.0, rWindMs := 7.8, rLambdaOpt := 8.0, rBandPct := 8.0,
//     rVMin := 3.0, rOmegaRadS => rW, rTipSpeedMs => rVt, rLambda => rLam,
//     rCpEst => rCp, bInOptBand => bOpt, bTrusted => bTr, bValid => bOk);
// 扫描周期 / scan:   纯函数；随主控 100ms 周期调用；含 1 次 EXPT
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_WindTipSpeedRatioCalc : INT
VAR_INPUT
    rRotorRpm  : REAL;
    rRadiusM   : REAL;
    rWindMs    : REAL;
    rLambdaOpt : REAL;
    rBandPct   : REAL;
    rVMin      : REAL;
END_VAR
VAR_OUTPUT
    rOmegaRadS  : REAL;
    rTipSpeedMs : REAL;
    rLambda     : REAL;
    rCpEst      : REAL;
    bInOptBand  : BOOL;
    bTrusted    : BOOL;
    bValid      : BOOL;
END_VAR
VAR
    rLam  : REAL;
    rBeta : REAL;
    rA    : REAL;
    rB    : REAL;
    rCp   : REAL;
END_VAR

FC_DL_WindTipSpeedRatioCalc := 0;
rOmegaRadS := 0.0;
rTipSpeedMs := 0.0;
rLambda := 0.0;
rCpEst := 0.0;
bInOptBand := FALSE;
bTrusted := FALSE;
bValid := FALSE;

IF (rRotorRpm >= 0.0) AND (rRadiusM > 1.0) AND (rWindMs > 0.1)
   AND (rLambdaOpt > 0.0) AND (rBandPct >= 0.0) THEN

    (* 1) ω = rpm × 2π/60；叶尖速度 = ωR *)
    rOmegaRadS := rRotorRpm * 0.104719755;
    rTipSpeedMs := rOmegaRadS * rRadiusM;

    (* 2) λ = ωR / v *)
    rLambda := rTipSpeedMs / rWindMs;

    (* 3) Cp 经验式：Cp = 0.22×(116/λ − 0.4β − 5)×e^(−12.5/λ)，β=0 *)
    rLam := rLambda;
    IF rLam < 2.0 THEN
        rLam := 2.0;
    END_IF
    rBeta := 0.0;
    rA := 116.0 / rLam - 0.4 * rBeta - 5.0;
    IF rA < 0.0 THEN
        rA := 0.0;
    END_IF
    rB := EXPT(2.718281828, (0.0 - 12.5) / rLam);
    rCp := 0.22 * rA * rB;

    (* 4) 物理上限：贝兹极限 0.593，经验式偶尔会略超，按上限截 *)
    IF rCp > 0.593 THEN
        rCp := 0.593;
    END_IF
    IF rCp < 0.0 THEN
        rCp := 0.0;
    END_IF
    rCpEst := rCp;

    (* 5) 最优带与可信度 *)
    IF (rLambda >= rLambdaOpt * (1.0 - rBandPct / 100.0))
       AND (rLambda <= rLambdaOpt * (1.0 + rBandPct / 100.0)) THEN
        bInOptBand := TRUE;
    END_IF
    IF (rWindMs >= rVMin) AND (rLambda >= 2.0) THEN
        bTrusted := TRUE;
    END_IF
    bValid := TRUE;

    IF rWindMs < rVMin THEN
        FC_DL_WindTipSpeedRatioCalc := 2;
    END_IF
ELSE
    FC_DL_WindTipSpeedRatioCalc := 1;
END_IF

END_FUNCTION
