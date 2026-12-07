(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaAsepticMediaFillAcceptance
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药·无菌灌装（培养基模拟灌装）
 * 功能 (Function)       :
 *   培养基模拟灌装（Media Fill）的接受判据：用 Wilson 得分区间求污染率上置信限，
 *   与允许上限比较，而非只看"污染支数 = 0"。
 *   ① 零污染不等于零风险：3,000 支无污染只说明污染率上界在 0.1% 量级（90% 单侧），
 *      要证明 ≤0.01% 需要更大样本；本件把"样本量 → 上界"的算术显式化，
 *      避免用 500 支的零污染去背书整条线；
 *   ② 用 Wilson 区间而不是正态近似：污染数少（0、1、2）时正态近似会给出负下界甚至
 *      0 上界，Wilson 在极端比例下仍可用；
 *   ③ 污染支数 >0 时不再套用"零污染"判据，直接按上界与限值比较并给出 bAccept，
 *      由 QA 决定是否需要调查（本件不代替偏差处理）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 EU GMP Annex 1（2022）
 *                         第 9.28~9.33 节（模拟灌装频次与接受标准）、PDA TR22
 *                         （Process Simulation for Aseptically Filled Products）
 *                         第 5 章；区间算法依据 Wilson (1927) Score Interval
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/DINT
 * 接口约定 (Contract)   : nFilled ≥ nContaminated ≥ 0；rZ 为单侧分位（90%→1.282，95%→1.645）
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nFilled        : DINT ｜ 灌装总支数（>0，常规 5,000~10,000）
// [IN ] nContaminated  : DINT ｜ 污染支数（≤ nFilled）
// [IN ] rZ             : REAL ｜ 单侧分位系数（0.5..4.0，常规 1.645）
// [IN ] rMaxRatePct    : REAL ｜ 允许污染率上限（%），常规 0.1
// [OUT] rPointPct      : REAL ｜ 点估计污染率（%）
// [OUT] rUpperPct      : REAL ｜ Wilson 上置信限（%）
// [OUT] bAccept        : BOOL ｜ 上界 ≤ 限值（且污染数未超样本的 1%）
// [OUT] bZeroGrowth    : BOOL ｜ 零污染
// [OUT] bSampleWarn    : BOOL ｜ 样本量不足以支撑 0.1% 上界（< 2,990 支）
// [OUT] bBad           : BOOL ｜ 计数越界 / 分位系数越界
// [RET] 成功           : BOOL
// 计算口径 / formula: U = (p + z²/2n + z·√(p(1−p)/n + z²/4n²)) / (1 + z²/n)
// 调用示例 / usage:
//   bOk := FC_DL_PharmaAsepticMediaFillAcceptance(nFilled := 6000, nContaminated := 0,
//            rZ := 1.645, rMaxRatePct := 0.1, rPointPct => rP, rUpperPct => rU,
//            bAccept => bA, bZeroGrowth => bZ0, bSampleWarn => bSw, bBad => bB);
// 扫描周期 / scan:  每批模拟灌装结束后算一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；需平台实现 SQRT
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaAsepticMediaFillAcceptance : BOOL
VAR_INPUT
    nFilled       : DINT;   // 总支数 / Filled vials
    nContaminated : DINT;   // 污染支数 / Contaminated
    rZ            : REAL;   // 分位系数 / Z factor
    rMaxRatePct   : REAL;   // 允许上限 / Max rate percent
END_VAR
VAR_OUTPUT
    rPointPct     : REAL;   // 点估计 / Point estimate
    rUpperPct     : REAL;   // 上置信限 / Upper bound
    bAccept       : BOOL;   // 接受 / Accept
    bZeroGrowth   : BOOL;   // 零污染 / Zero growth
    bSampleWarn   : BOOL;   // 样本不足 / Sample warning
    bBad          : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rN            : REAL;   // 样本量实数 / N as real
    rP            : REAL;   // 比例 / Proportion
    rZ2           : REAL;   // z²
    rDen          : REAL;   // 分母 / Denominator
    rCenter       : REAL;   // 中心 / Center
    rHalf         : REAL;   // 半宽 / Half width
    rInner        : REAL;   // 根号内 / Radicand
    rUpper        : REAL;   // 上界（比例）/ Upper as ratio
END_VAR
VAR CONSTANT
    DL_Z_MIN      : REAL := 0.5;     // 分位下限 / Z low
    DL_Z_MAX      : REAL := 4.0;     // 分位上限 / Z high
    DL_SAMPLE_MIN : DINT := 2990;    // 0.1% 上界所需样本 / Sample for 0.1%
    DL_RATE_CAP   : REAL := 1.0;     // 污染率硬上限 / Hard cap percent
END_VAR

FC_DL_PharmaAsepticMediaFillAcceptance := FALSE;
rPointPct := 0.0; rUpperPct := 0.0;
bAccept := FALSE; bZeroGrowth := FALSE; bSampleWarn := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF nFilled <= 0 THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nContaminated < 0) OR (nContaminated > nFilled) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (rZ < DL_Z_MIN) OR (rZ > DL_Z_MAX) THEN
    bBad := TRUE; RETURN;
END_IF;
IF rMaxRatePct <= 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;

rN := INT_TO_REAL(DINT_TO_INT(nFilled));
IF rN <= 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;
rP := INT_TO_REAL(DINT_TO_INT(nContaminated)) / rN;
rPointPct := rP * 100.0;
bZeroGrowth := (nContaminated = 0);

// 段 2｜Wilson 上置信限
rZ2 := rZ * rZ;
rDen := 1.0 + rZ2 / rN;
rCenter := (rP + rZ2 / (2.0 * rN)) / rDen;
rInner := rP * (1.0 - rP) / rN + rZ2 / (4.0 * rN * rN);
IF rInner < 0.0 THEN
    rInner := 0.0;       // 浮点噪声保护，避免 SQRT 负数
END_IF;
rHalf := rZ * SQRT(rInner) / rDen;
rUpper := rCenter + rHalf;
IF rUpper > 1.0 THEN
    rUpper := 1.0;
END_IF;
rUpperPct := rUpper * 100.0;

// 段 3｜判据：上界 ≤ 限值，且污染率不得突破 1% 硬顶（超出即整批失败）
bAccept := (rUpperPct <= rMaxRatePct) AND (rPointPct <= DL_RATE_CAP);
bSampleWarn := (nFilled < DL_SAMPLE_MIN);

FC_DL_PharmaAsepticMediaFillAcceptance := TRUE;
END_FUNCTION
