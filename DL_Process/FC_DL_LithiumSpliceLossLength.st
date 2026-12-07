(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumSpliceLossLength
 * 类型 (Type)           : FC（锂电涂布：接带与升降速段损失长度核算）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电
 * 功能 (Function)       : 卷材接带时产线必须降速，接带段本身是废料，降速与
 *                         再升速的过渡段面密度也常不合格。良品率若只扣"接带
 *                         长度"，会系统性高估 2~4 个百分点。本件按运动学精确
 *                         计算降速段与升速段的"少走长度"（相对恒速基准），
 *                         加上接带段长度，得出每卷的真实损失长度与良品长度。
 *                         现场价值：良品长度口径可直接用于 OEE 与成本核算，
 *                         不再依赖班末人工估扣。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据匀变速直线运动位移公式
 *                         （损失 = t × Δv / 2）与卷材接带工艺规程独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 速度 m/min，时间 s（内部换算为 m）；接带次数为整卷
 *                         累计。降速段损失按 (v0−vLow)×tDec/2 计，升速段同理。
 *                         未计接带后的首件剔除长度，调用方可另加。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rRollLength  : REAL ｜ 整卷总长度（m）
// [IN   ] nSpliceCount : INT  ｜ 接带次数（0~20）
// [IN   ] rSpliceLen   : REAL ｜ 单次接带段长度（m），典型 0.8~2.0
// [IN   ] rSpeedHigh   : REAL ｜ 正常车速（m/min）
// [IN   ] rSpeedLow    : REAL ｜ 接带低速（m/min）
// [IN   ] rTDecel      : REAL ｜ 降速时间（s）
// [IN   ] rTAccel      : REAL ｜ 升速时间（s）
// [OUT  ] rLossLength  : REAL ｜ 损失总长度（m）
// [OUT  ] rGoodLength  : REAL ｜ 良品长度（m）
// [OUT  ] rYieldPct    : REAL ｜ 长度良品率（%）
// [OUT  ] bValid       : BOOL ｜ 入参可用
// 调用示例 / usage: nRc := FC_DL_LithiumSpliceLossLength(rRollLength := 4200.0,
//     nSpliceCount := 3, rSpliceLen := 1.2, rSpeedHigh := 60.0,
//     rSpeedLow := 12.0, rTDecel := 8.0, rTAccel := 12.0,
//     rLossLength => rLoss, rGoodLength => rGood, rYieldPct => rY, bValid => bOk);
// 扫描周期 / scan:   纯函数；换卷时结算一次，或每 1s 跟随累计长度刷新
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_LithiumSpliceLossLength : INT
VAR_INPUT
    rRollLength  : REAL;
    nSpliceCount : INT;
    rSpliceLen   : REAL;
    rSpeedHigh   : REAL;
    rSpeedLow    : REAL;
    rTDecel      : REAL;
    rTAccel      : REAL;
END_VAR
VAR_OUTPUT
    rLossLength : REAL;
    rGoodLength : REAL;
    rYieldPct   : REAL;
    bValid      : BOOL;
END_VAR
VAR
    rRampLossM  : REAL;
    rSpliceLoss : REAL;
    rDeltaV     : REAL;
    nCnt        : INT;
END_VAR

FC_DL_LithiumSpliceLossLength := 0;
rLossLength := 0.0;
rGoodLength := 0.0;
rYieldPct := 0.0;
bValid := FALSE;

IF (rRollLength > 0.0) AND (nSpliceCount >= 0) AND (nSpliceCount <= 20)
   AND (rSpliceLen >= 0.0) AND (rSpeedHigh > 0.0)
   AND (rSpeedLow >= 0.0) AND (rSpeedLow < rSpeedHigh)
   AND (rTDecel >= 0.0) AND (rTAccel >= 0.0) THEN

    nCnt := nSpliceCount;

    (* 1) 每次接带的升降速损失：Δv(m/min) → m/s，损失位移 = t × Δv/2 *)
    rDeltaV := (rSpeedHigh - rSpeedLow) / 60.0;
    rRampLossM := rDeltaV * (rTDecel + rTAccel) / 2.0;

    (* 2) 接带段本身为废料 *)
    rSpliceLoss := rSpliceLen;

    (* 3) 累计损失与良品长度 *)
    rLossLength := INT_TO_REAL(nCnt) * (rRampLossM + rSpliceLoss);

    IF rLossLength > rRollLength THEN
        (* 损失大于整卷：累计口径错配，不给良品率 *)
        rLossLength := rRollLength;
        rGoodLength := 0.0;
        rYieldPct := 0.0;
        FC_DL_LithiumSpliceLossLength := 2;
    ELSE
        rGoodLength := rRollLength - rLossLength;
        rYieldPct := rGoodLength / rRollLength * 100.0;
    END_IF
    bValid := TRUE;
ELSE
    FC_DL_LithiumSpliceLossLength := 1;
END_IF

END_FUNCTION
