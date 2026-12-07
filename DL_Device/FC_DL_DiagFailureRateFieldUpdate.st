(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagFailureRateFieldUpdate
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（现场失效率贝叶斯更新）
 * 功能 (Function)       :
 *   把「厂家给的 MTBF」和「本厂自己的运行记录」按共轭贝叶斯合并，得到本厂后验失效率。
 *   维修计划的现实困境：只用厂家失效率，本地工况完全不同；只用本地记录，
 *   运行小时少的时候会得出荒谬结论（3000 小时没坏就算出 30 万小时 MTBF）。
 *   Gamma-Poisson 共轭正好解决这个问题：数据少时信任先验，数据多时后验被实测拉动。
 *   输出后验失效率、后验 MTBF 与相对先验的偏移，偏移过大提示「先验不适合本厂」。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61124（可靠性符合性试验的
 *                         失效率与 MTBF 统计判据的统计学基础）、ISO 14224 附录
 *                         （现场失效数据的分级与使用）、MIL-HDBK-217 的降额理念；
 *                         Gamma-Poisson 共轭推导为本件自写
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 失效率单位「每 10^6 小时」（FIT 的百倍，便于阅读）；
 *                         先验强度 rPriorStrength 相当于「先验折算的失效个数」，
 *                         取 1.0 表示先验只值一次失效的证据量；
 *                         运行小时必须包含本设备所有同类设备的总小时（否则偏乐观）
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula（Gamma(α0,β0) 先验 + Poisson 观测 → Gamma(α0+n, β0+T)）:
//   λ0 = 先验失效率 [1/h] = rLambdaPrior / 1e6
//   α0 = rPriorStrength，β0 = α0 / λ0
//   α  = α0 + nFailures，β = β0 + T
//   λ_post = α / β，MTBF_post = 1 / λ_post
//   shift% = (λ_post - λ0) / λ0 * 100
// 调用示例 / usage:
//   rLam := FC_DL_DiagFailureRateFieldUpdate(rLambdaPrior := 8.0, tOperH := 42000.0,
//             nFailures := 3, rPriorStrength := 1.0, rLambdaPost => rLp,
//             rMtbfPostH => rM, rShiftPct => rSh, bPriorUnsuitable => bBad);
// 扫描周期 / 1 h（可靠性统计，小时级刷新）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸；需与可靠性软件同数据比对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagFailureRateFieldUpdate : REAL
VAR_INPUT
    rLambdaPrior    : REAL;   // 先验失效率 [每 10^6 h]
    tOperH          : REAL;   // 实测累计运行小时 [h]
    nFailures       : INT;    // 观测到的失效次数
    rPriorStrength  : REAL;   // 先验强度（等价失效个数），典型 1.0~3.0
END_VAR
VAR_OUTPUT
    rLambdaPost        : REAL;  // 后验失效率 [每 10^6 h]
    rMtbfPostH         : REAL;  // 后验 MTBF [h]
    rShiftPct          : REAL;  // 相对先验偏移 [%]
    bPriorUnsuitable   : BOOL;  // TRUE = 偏移 > 100%，先验明显不适用
END_VAR
VAR CONSTANT
    DL_M    : REAL := 1000000.0;
    DL_SHF  : REAL := 100.0;
    DL_SHT  : REAL := 2.0;       // 偏移阈值 100% = 2 倍
    DL_EPS  : REAL := 1.0E-12;
    DL_A0MIN: REAL := 0.2;       // 先验强度下限，防先验被一次性观测抹平
END_VAR
VAR
    rLam0 : REAL;
    rA0   : REAL;
    rB0   : REAL;
    rA    : REAL;
    rB    : REAL;
    rT    : REAL;
    rN    : REAL;
END_VAR

// 段 1｜预置
rLambdaPost := 0.0;
rMtbfPostH := 0.0;
rShiftPct := 0.0;
bPriorUnsuitable := FALSE;

IF (rLambdaPrior > DL_EPS) AND (tOperH >= 0.0) THEN
    // 段 2｜先验参数化
    rLam0 := rLambdaPrior / DL_M;
    rA0 := rPriorStrength;
    IF rA0 < DL_A0MIN THEN
        rA0 := DL_A0MIN;
    END_IF;
    rB0 := rA0 / rLam0;

    // 段 3｜后验（观测失效计入 α，运行小时计入 β）
    rN := INT_TO_REAL(nFailures);
    IF rN < 0.0 THEN
        rN := 0.0;
    END_IF;
    rT := tOperH;
    rA := rA0 + rN;
    rB := rB0 + rT;

    IF rB > DL_EPS THEN
        rLambdaPost := rA / rB * DL_M;
        IF rA > DL_EPS THEN
            rMtbfPostH := rB / rA;
        ELSE
            rMtbfPostH := 0.0;
        END_IF;
        rShiftPct := (rLambdaPost - rLambdaPrior) / rLambdaPrior * DL_SHF;
        bPriorUnsuitable := ABS(rShiftPct) > (DL_SHT * DL_SHF);
    END_IF;
END_IF;

FC_DL_DiagFailureRateFieldUpdate := rLambdaPost;
END_FUNCTION
