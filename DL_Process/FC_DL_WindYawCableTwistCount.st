(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindYawCableTwistCount
 * 类型 (Type)           : FC（风电：扭缆累计角度与解缆判据）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       : 机舱单向持续偏航会把动力电缆拧成麻花，扭到极限就是
 *                         断缆事故。保护逻辑不能用"角度绝对值"，因为偏航是双向
 *                         的：必须先带符号累计，再分别判正/负两个方向的余量，
 *                         并在到达极限前强制只允许反向解缆（禁止继续同向）。
 *                         本件输出累计角、双向余量、解缆方向、以及"禁止同向"
 *                         互锁位，供偏航控制与安全链共同使用。
 *                         现场价值：这是风电最常见的机械保护之一，做错方向判定
 *                         会直接导致断缆。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据偏航扭缆保护（带符号累计 +
 *                         双向限位 + 解缆互锁）与 GB/T 18451.1 安全要求独立
 *                         实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 输入上一周期累计角与本周期的偏航位移（带符号），
 *                         输出新累计角。rTwistLimitDeg 为单方向允许的最大
 *                         扭转角（如 3 圈 = 1080）。到达 rUntwistTrigDeg 即
 *                         触发解缆，解缆方向恒与累计方向相反。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTwistPrevDeg  : REAL ｜ 上周期累计扭角（°，带符号）
// [IN   ] rYawDeltaDeg   : REAL ｜ 本周期偏航位移（°，带符号，正=顺时针）
// [IN   ] rTwistLimitDeg : REAL ｜ 单方向极限（°），建议 1080（3 圈）
// [IN   ] rUntwistTrigDeg: REAL ｜ 解缆触发角（°），建议 900
// [OUT  ] rTwistNowDeg   : REAL ｜ 本周期累计扭角（°）
// [OUT  ] rMarginPosDeg  : REAL ｜ 顺时针方向剩余余量（°）
// [OUT  ] rMarginNegDeg  : REAL ｜ 逆时针方向剩余余量（°）
// [OUT  ] nUntwistDir    : INT  ｜ 解缆方向 +1/−1，0 = 无需解缆
// [OUT  ] bNeedUntwist   : BOOL ｜ 需解缆
// [OUT  ] bBlockCw       : BOOL ｜ 禁止顺时针继续偏航（互锁）
// [OUT  ] bBlockCcw      : BOOL ｜ 禁止逆时针继续偏航（互锁）
// [OUT  ] bValid         : BOOL ｜ 入参可用
// 调用示例 / usage: nRc := FC_DL_WindYawCableTwistCount(rTwistPrevDeg := 870.0,
//     rYawDeltaDeg := 4.5, rTwistLimitDeg := 1080.0,
//     rUntwistTrigDeg := 900.0, rTwistNowDeg => rNow,
//     rMarginPosDeg => rMp, rMarginNegDeg => rMn, nUntwistDir => nDir,
//     bNeedUntwist => bUn, bBlockCw => bBCw, bBlockCcw => bBCcw, bValid => bOk);
// 扫描周期 / scan:   纯函数（状态由调用方持有并回灌）；随偏航控制周期（0.1~1s）
//                    调用；偏航位移可由编码器差分或电机运行标志估算
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_WindYawCableTwistCount : INT
VAR_INPUT
    rTwistPrevDeg   : REAL;
    rYawDeltaDeg    : REAL;
    rTwistLimitDeg  : REAL;
    rUntwistTrigDeg : REAL;
END_VAR
VAR_OUTPUT
    rTwistNowDeg  : REAL;
    rMarginPosDeg : REAL;
    rMarginNegDeg : REAL;
    nUntwistDir   : INT;
    bNeedUntwist  : BOOL;
    bBlockCw      : BOOL;
    bBlockCcw     : BOOL;
    bValid        : BOOL;
END_VAR
VAR
    rNow : REAL;
END_VAR

FC_DL_WindYawCableTwistCount := 0;
rTwistNowDeg := 0.0;
rMarginPosDeg := 0.0;
rMarginNegDeg := 0.0;
nUntwistDir := 0;
bNeedUntwist := FALSE;
bBlockCw := FALSE;
bBlockCcw := FALSE;
bValid := FALSE;

IF (rTwistLimitDeg > 10.0) AND (rUntwistTrigDeg > 0.0)
   AND (rUntwistTrigDeg < rTwistLimitDeg)
   AND (ABS(rTwistPrevDeg) <= rTwistLimitDeg) THEN

    (* 1) 带符号累计；越限即钳位（累计口径异常时不允许继续放大） *)
    rNow := rTwistPrevDeg + rYawDeltaDeg;
    IF rNow > rTwistLimitDeg THEN
        rNow := rTwistLimitDeg;
        FC_DL_WindYawCableTwistCount := 2;
    ELSIF rNow < (0.0 - rTwistLimitDeg) THEN
        rNow := 0.0 - rTwistLimitDeg;
        FC_DL_WindYawCableTwistCount := 2;
    END_IF
    rTwistNowDeg := rNow;

    (* 2) 双向余量 *)
    rMarginPosDeg := rTwistLimitDeg - rNow;
    rMarginNegDeg := rNow + rTwistLimitDeg;

    (* 3) 解缆判据：按绝对值与触发角比 *)
    IF rNow >= rUntwistTrigDeg THEN
        bNeedUntwist := TRUE;
        nUntwistDir := -1;
    ELSIF rNow <= (0.0 - rUntwistTrigDeg) THEN
        bNeedUntwist := TRUE;
        nUntwistDir := 1;
    END_IF

    (* 4) 互锁：余量不足 5% 即禁止该方向继续偏航（解缆方向不受限） *)
    IF rMarginPosDeg < (rTwistLimitDeg * 0.05) THEN
        bBlockCw := TRUE;
    END_IF
    IF rMarginNegDeg < (rTwistLimitDeg * 0.05) THEN
        bBlockCcw := TRUE;
    END_IF
    bValid := TRUE;
ELSE
    FC_DL_WindYawCableTwistCount := 1;
END_IF

END_FUNCTION
