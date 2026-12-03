(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumWebTensionDrop
 * 类型 (Type)           : FC（锂电涂布：辊间张力衰减与打滑判定）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电
 * 功能 (Function)       : 极片经过包角辊后张力必然衰减（欧拉摩擦），衰减量随
 *                         包角、摩擦系数与来料张力变化。现场常见"张力设定够、
 *                         但末辊张力不足导致跑偏/褶皱"，根因就是没算这段衰减。
 *                         本件按欧拉公式 T2 = T1 × e^(−µθ) 计算理论出口张力，
 *                         与实测比较，超差判打滑（辊面污染/张力辊失修）。
 *                         现场价值：把"跑偏就加张力"的粗放处理，改成定位到
 *                         具体辊的打滑判定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据欧拉带传动摩擦公式
 *                         （Capstan equation）与卷材张力控制通用手册独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 包角按弧度（度 × π/180 由调用方或本件换算）；
 *                         摩擦系数 0.05~0.40；实测衰减超过理论值 rSlipRatio 倍
 *                         判打滑。张力单位 N，任意一致单位皆可（比值判据）。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTensionIn  : REAL ｜ 入口张力（N）
// [IN   ] rWrapAngleDeg: REAL ｜ 包角（度），典型 30~180
// [IN   ] rFrictionMu : REAL ｜ 辊面-极片摩擦系数，典型 0.10~0.25
// [IN   ] rTensionOut : REAL ｜ 出口实测张力（N）
// [IN   ] rSlipRatio  : REAL ｜ 打滑判据倍数，建议 1.30
// [OUT  ] rTensionTheory : REAL ｜ 理论出口张力（N）
// [OUT  ] rDropPct      : REAL ｜ 实测衰减百分比（%）
// [OUT  ] rTheoryDropPct: REAL ｜ 理论衰减百分比（%）
// [OUT  ] bSlip        : BOOL ｜ 实测衰减显著大于理论（疑似打滑）
// [OUT  ] bValid       : BOOL ｜ 入参可用
// 调用示例 / usage: nRc := FC_DL_LithiumWebTensionDrop(rTensionIn := 320.0,
//     rWrapAngleDeg := 120.0, rFrictionMu := 0.16, rTensionOut := 268.0,
//     rSlipRatio := 1.30, rTensionTheory => rTh, rDropPct => rDrop,
//     rTheoryDropPct => rThDrop, bSlip => bSlip, bValid => bOk);
//   IF bOk AND bSlip THEN 报"包角辊打滑，检查辊面清洁与张力辊气压" END_IF
// 扫描周期 / scan:   纯函数；随张力采样（10~50ms 亦可）调用，仅 1 次 EXPT
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_LithiumWebTensionDrop : INT
VAR_INPUT
    rTensionIn    : REAL;
    rWrapAngleDeg : REAL;
    rFrictionMu   : REAL;
    rTensionOut   : REAL;
    rSlipRatio    : REAL;
END_VAR
VAR_OUTPUT
    rTensionTheory : REAL;
    rDropPct       : REAL;
    rTheoryDropPct : REAL;
    bSlip          : BOOL;
    bValid         : BOOL;
END_VAR
VAR
    rTheta : REAL;
    rExp   : REAL;
    rRatio : REAL;
END_VAR

FC_DL_LithiumWebTensionDrop := 0;
rTensionTheory := 0.0;
rDropPct := 0.0;
rTheoryDropPct := 0.0;
bSlip := FALSE;
bValid := FALSE;

IF (rTensionIn > 0.5) AND (rWrapAngleDeg > 0.0) AND (rWrapAngleDeg <= 200.0)
   AND (rFrictionMu >= 0.0) AND (rFrictionMu < 1.0) AND (rTensionOut >= 0.0) THEN

    (* 1) 度 → 弧度；欧拉公式 T2 = T1 × e^(−µθ) *)
    rTheta := rWrapAngleDeg * 0.0174532925;
    rExp := EXPT(2.718281828, (0.0 - rFrictionMu) * rTheta);
    rTensionTheory := rTensionIn * rExp;

    (* 2) 实测与理论衰减百分比 *)
    rDropPct := (rTensionIn - rTensionOut) / rTensionIn * 100.0;
    rTheoryDropPct := (1.0 - rExp) * 100.0;

    (* 3) 打滑判据：实测出口明显低于理论出口（即衰减更大） *)
    IF rTensionTheory > 0.001 THEN
        rRatio := rTensionOut / rTensionTheory;
        IF rRatio < (1.0 / rSlipRatio) THEN
            bSlip := TRUE;
        END_IF
        bValid := TRUE;
    END_IF
ELSE
    FC_DL_LithiumWebTensionDrop := 1;
END_IF

END_FUNCTION
