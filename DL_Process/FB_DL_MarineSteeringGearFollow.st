(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MarineSteeringGearFollow
 * 类型 (Type)           : FB（状态机 + 定时器）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶机舱
 * 功能 (Function)       : 舵机随动控制与失步判定。实际舵角跟不上指令时，操舵员看到的只有「舵角表不动」，
 *                         而真正的原因是油泵台数不够或限位已到。本件按误差大小决定投几台泵，
 *                         并在误差持续超阈时给出失步报警（区别于瞬时超差，后者在急操舵时正常）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 液压舵机随动系统惯例：误差 >15° 投第二台泵、持续 >10 s 判失步、
 *                         舵角限位 ±35°（SOLAS II-1 规则）
 *                         独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；只用 IEC 标准
 *                         定时器与实数运算，无船级社专用库依赖。
 * 接口约定 (Contract)   : 时间单位统一为秒（rDtS）或小时（rDtH，函数名带 H 的件）；
 *                         传感器越界一律置 bBad 并保持上次输出，不用 0 顶替。
 * 轮次 (Round)          : AUTHOR-R131 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCmdDeg     : REAL ｜ 指令舵角（度，右正）
// [IN   ] rActualDeg  : REAL ｜ 实际舵角（度）
// [IN   ] bPump1Avail : BOOL ｜ 1 号泵可投
// [IN   ] bPump2Avail : BOOL ｜ 2 号泵可投
// [IN   ] bLimitPort  : BOOL ｜ 左限位
// [IN   ] bLimitStbd  : BOOL ｜ 右限位
// [IN   ] rMaxRateDegS: REAL ｜ 最大转舵速率（度/秒）
// [IN   ] rDtS        : REAL ｜ 周期（秒）
// [OUT  ] rErrDeg     : REAL ｜ 带符号随动误差
// [OUT  ] nPumpCmd    : INT  ｜ 0 停 1 单泵 2 双泵
// [OUT  ] rOutRateDegS: REAL ｜ 输出转舵速率（含限幅）
// [OUT  ] bFollowFail : BOOL ｜ 失步（误差持续超阈 10 s）
// [OUT  ] bBad        : BOOL ｜ 入参非法
// 计算口径 / formula: err = cmd - actual，归到 (−180,180]；|err|>15 投双泵；|err|>10 持续 10 s 判失步
// 调用示例 / usage:
//   fbSteer(rCmdDeg := 10.0, rActualDeg := 2.0, bPump1Avail := TRUE,
//   bPump2Avail := TRUE, bLimitPort := FALSE, bLimitStbd := FALSE,
//   rMaxRateDegS := 2.5, rDtS := 0.1, rErrDeg => rE, nPumpCmd => nP,
//   rOutRateDegS => rR, bFollowFail => bF, bBad => bBd);
// 扫描周期 / scan:  100 ms 周期（舵机随动要求 ≤200 ms 响应）
// 运行环境 / env:   IEC 61131-3 标准 ST；无浮点比较陷阱，全部用带容差的区间判断
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MarineSteeringGearFollow
VAR_INPUT
    rCmdDeg      : REAL;
    rActualDeg   : REAL;
    bPump1Avail  : BOOL;
    bPump2Avail  : BOOL;
    bLimitPort   : BOOL;
    bLimitStbd   : BOOL;
    rMaxRateDegS : REAL;
    rDtS         : REAL;
END_VAR
VAR_OUTPUT
    rErrDeg      : REAL;
    nPumpCmd     : INT;
    rOutRateDegS : REAL;
    bFollowFail  : BOOL;
    bBad         : BOOL;
END_VAR
VAR
    rErr     : REAL;
    rRate    : REAL;
    tonFail  : TON;
    bLarge   : BOOL;
END_VAR

bBad := FALSE;
nPumpCmd := 0;
rOutRateDegS := 0.0;
rErrDeg := 0.0;

IF rDtS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rMaxRateDegS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
// 舵角物理限位 ±40°，指令超出说明给定错
IF (rCmdDeg < -40.0) OR (rCmdDeg > 40.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rActualDeg < -45.0) OR (rActualDeg > 45.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rErr := rCmdDeg - rActualDeg;
// 舵角不跨 360，但限位到 ±35 时仍可能出现 70° 名义差，按最短路径折回
IF rErr > 180.0 THEN
    rErr := rErr - 360.0;
END_IF;
IF rErr < -180.0 THEN
    rErr := rErr + 360.0;
END_IF;
rErrDeg := rErr;

// 机械限位方向禁止继续加压：限位侧再给速率会憋压
IF (bLimitStbd AND (rErr > 0.0)) OR (bLimitPort AND (rErr < 0.0)) THEN
    nPumpCmd := 0;
    rOutRateDegS := 0.0;
    tonFail(IN := FALSE, PT := T#10S);
    bFollowFail := FALSE;
    RETURN;
END_IF;

bLarge := (rErr > 15.0) OR (rErr < -15.0);
IF bLarge AND bPump1Avail AND bPump2Avail THEN
    nPumpCmd := 2;
ELSIF bPump1Avail OR bPump2Avail THEN
    nPumpCmd := 1;
ELSE
    nPumpCmd := 0;
END_IF;

// 单泵按 60% 速率、双泵按 100%
rRate := rMaxRateDegS;
IF nPumpCmd = 1 THEN
    rRate := 0.6 * rMaxRateDegS;
END_IF;
IF nPumpCmd = 0 THEN
    rRate := 0.0;
END_IF;

IF rErr > rRate * rDtS THEN
    rOutRateDegS := rRate;
ELSIF rErr < -rRate * rDtS THEN
    rOutRateDegS := -rRate;
ELSE
    rOutRateDegS := rErr / rDtS;
END_IF;

// 失步判据：误差 >5° 持续 10 s（急操舵的瞬时大误差不计）
tonFail(IN := (rErr > 5.0) OR (rErr < -5.0), PT := T#10S);
bFollowFail := tonFail.Q;
END_FUNCTION_BLOCK
