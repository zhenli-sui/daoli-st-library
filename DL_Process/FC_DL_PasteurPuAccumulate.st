(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PasteurPuAccumulate
 * 类型 (Type)           : FC（食品饮料：巴氏杀菌 PU 值累积与欠杀判定）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料杀菌
 * 功能 (Function)       : 巴氏杀菌的杀菌效果不是"温度到了就行"，而是温度与时间的
 *                         积分：PU = Σ Δt(min) × 1.393^(T−60)。63 ℃ 保温 30 min
 *                         与 72 ℃ 保温 15 s 可以等价，全靠这条式子换算。本件按
 *                         周期累加瞬时 PU，输出累计值、瞬时速率与是否达到目标，
 *                         并在温度跌破下限时把该段计为"零贡献"（不给负值，也不
 *                         假装还在杀菌）。累计值需在批次开始时复位，跨批次不清零
 *                         是现场最常见的记录失真来源，故 bReset 为显式输入。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据巴氏杀菌单位（PU，以 60 ℃、
 *                         z=7.14 K 为基准）定义与乳品/饮料杀菌工艺通行算法独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : rPuTotal 由调用方以 IN_OUT 持有并跨周期累积（本件为 FC，
 *                         不持有内部状态）；nCycleMs 必须等于实际调用周期。
 *                         温度低于 rTempFloor 时本周期 PU 记 0，不记负值。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTempC       : REAL ｜ 当前杀菌温度（℃）
// [IN   ] nCycleMs     : INT  ｜ 调用周期（ms）
// [IN   ] rPuTarget    : REAL ｜ 目标 PU（如 15 PU 为常见最低要求）
// [IN   ] rTempFloor   : REAL ｜ 计效温度下限（℃），低于此值不计杀菌效果
// [IN   ] bRunning     : BOOL ｜ 产线在过料（FALSE 时不计时）
// [IN   ] bReset       : BOOL ｜ 批次开始复位累计
// [IN_OUT] rPuTotal    : REAL ｜ 累计 PU（调用方持有）
// [OUT  ] rPuCycle     : REAL ｜ 本周期贡献的 PU
// [OUT  ] rRatePuMin   : REAL ｜ 瞬时杀菌速率（PU/min）
// [OUT  ] bAchieved    : BOOL ｜ 累计已达目标
// [OUT  ] bUnderTemp   : BOOL ｜ 温度低于计效下限（欠杀风险）
// [OUT  ] rProgressPct : REAL ｜ 完成度（%，封顶 100）
// 调用示例 / usage:
//   rPu := FC_DL_PasteurPuAccumulate(rTempC := rHoldTemp, nCycleMs := 1000,
//       rPuTarget := 15.0, rTempFloor := 60.0, bRunning := bProductFlow,
//       bReset := bBatchStart, rPuTotal := rPuAcc, rPuCycle => rC,
//       rRatePuMin => rR, bAchieved => bOk, bUnderTemp => bUT,
//       rProgressPct => rP);
// 扫描周期 / scan:   每周期调用一次；PU 与周期严格成正比，周期变更须复核
// 运行环境 / env:   IEC 61131-3 标准 ST；需 EXPT，CODESYS / TwinCAT 3 均支持
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_PasteurPuAccumulate : REAL
VAR_INPUT
    rTempC     : REAL;
    nCycleMs   : INT := 1000;
    rPuTarget  : REAL := 15.0;
    rTempFloor : REAL := 60.0;
    bRunning   : BOOL := TRUE;
    bReset     : BOOL := FALSE;
END_VAR
VAR_IN_OUT
    rPuTotal : REAL;
END_VAR
VAR_OUTPUT
    rPuCycle     : REAL;
    rRatePuMin   : REAL;
    bAchieved    : BOOL;
    bUnderTemp   : BOOL;
    rProgressPct : REAL;
END_VAR
VAR
    rMin : REAL;
    rF   : REAL;
END_VAR

FC_DL_PasteurPuAccumulate := 0.0;
rPuCycle := 0.0;
rRatePuMin := 0.0;
bAchieved := FALSE;
bUnderTemp := FALSE;
rProgressPct := 0.0;

IF bReset THEN
    rPuTotal := 0.0;
END_IF
IF rPuTotal < 0.0 THEN
    rPuTotal := 0.0;
END_IF
IF (nCycleMs < 1) OR (rPuTarget <= 0.0) THEN
    RETURN;
END_IF

bUnderTemp := rTempC < rTempFloor;

IF bRunning AND NOT bUnderTemp THEN
    rMin := INT_TO_REAL(nCycleMs) / 60000.0;
    // 致死率：以 60 ℃ 为基准、z = 7.14 K 的等价关系折算到 1.393 底
    rF := EXPT(1.393, rTempC - 60.0);
    rPuCycle := rMin * rF;
    rPuTotal := rPuTotal + rPuCycle;
    rRatePuMin := rF;
END_IF

bAchieved := rPuTotal >= rPuTarget;
rProgressPct := rPuTotal / rPuTarget * 100.0;
IF rProgressPct > 100.0 THEN
    rProgressPct := 100.0;
END_IF

FC_DL_PasteurPuAccumulate := rPuTotal;

END_FUNCTION
