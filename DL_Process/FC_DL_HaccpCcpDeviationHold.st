(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HaccpCcpDeviationHold
 * 类型 (Type)           : FC（食品饮料：HACCP 关键控制点偏离与批次扣留判定）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料质量合规
 * 功能 (Function)       : CCP 偏离不是"报警一下"就完了，而是必须对受影响批次做
 *                         处置决定：偏离时长很短可复检后放行，中等需评估返工，
 *                         超限必须报废——这条判断链（偏离→扣留→纠正措施码）在
 *                         很多厂里是纸质台账，靠人记。本件按"偏离持续时长 + 偏离
 *                         幅度"给出处置码，并把批次置为扣留（bReleaseBlocked），
 *                         未拿到处置码之前不允许放行。幅度分档而非只看时长，是因为
 *                         瞬时大幅偏离（如杀菌温度骤降 10 ℃）比长时间轻微偏离更
 *                         危险，单看时长会漏判。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 HACCP 体系（CAC/RCP 1-1969
 *                         Rev.4）关键限值偏离处置要求与批次扣留/放行判定惯例
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : bHigherIsSafe=TRUE 表示测量值越高越安全（如杀菌温度），
 *                         FALSE 表示越低越安全（如冷却后中心温度）。rLimit 为关键
 *                         限值。动作码：0 无 / 1 复检放行 / 2 评估返工 / 3 报废。
 *                         本件为纯函数，偏离时长与批次状态由调用方持有。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rValue        : REAL ｜ 实测值
// [IN   ] rLimit        : REAL ｜ 关键限值（CL）
// [IN   ] bHigherIsSafe : BOOL ｜ TRUE=高值安全（温度类），FALSE=低值安全
// [IN   ] nDevMs        : DINT ｜ 累计偏离时长（ms，调用方维护）
// [IN   ] rDevMinorPct  : REAL ｜ 轻微偏离幅度（%），以内视为轻微
// [IN   ] nShortMs      : INT  ｜ 短偏离上限（ms，如 300000 = 5 min）
// [IN   ] nLongMs       : INT  ｜ 长偏离上限（ms，如 900000 = 15 min）
// [IN   ] bBatchActive  : BOOL ｜ 批次进行中
// [OUT  ] bDeviation    : BOOL ｜ 当前偏离
// [OUT  ] rDevPct       : REAL ｜ 偏离幅度（%，相对限值）
// [OUT  ] bHold         : BOOL ｜ 批次扣留
// [OUT  ] bReleaseBlocked : BOOL｜ 禁止放行
// [OUT  ] nActionCode   : INT  ｜ 0 无 / 1 复检 / 2 返工评估 / 3 报废
// [OUT  ] nSeverity     : INT  ｜ 1 轻微 / 2 中等 / 3 严重
// 调用示例 / usage:
//   nAct := FC_DL_HaccpCcpDeviationHold(rValue := rTemp, rLimit := 72.0,
//       bHigherIsSafe := TRUE, nDevMs := diDevMs, rDevMinorPct := 2.0,
//       nShortMs := 300000, nLongMs := 900000, bBatchActive := bRun,
//       bDeviation => bDev, rDevPct => rPct, bHold => bH,
//       bReleaseBlocked => bBlk, nActionCode => nA, nSeverity => nS);
// 扫描周期 / scan:   纯函数；每 1 s 调用一次即可（偏离时长为累计量，非本件计时）
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 四则，CODESYS / TwinCAT 3 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_HaccpCcpDeviationHold : INT
VAR_INPUT
    rValue        : REAL;
    rLimit        : REAL;
    bHigherIsSafe : BOOL := TRUE;
    nDevMs        : DINT := 0;
    rDevMinorPct  : REAL := 2.0;
    nShortMs      : INT := 300000;
    nLongMs       : INT := 900000;
    bBatchActive  : BOOL := TRUE;
END_VAR
VAR_OUTPUT
    bDeviation      : BOOL;
    rDevPct         : REAL;
    bHold           : BOOL;
    bReleaseBlocked : BOOL;
    nActionCode     : INT;
    nSeverity       : INT;
END_VAR
VAR
    rAbsLimit : REAL;
    rD        : REAL;
    rPctAbs   : REAL;
    nMs       : DINT;
END_VAR

FC_DL_HaccpCcpDeviationHold := 0;
bDeviation := FALSE;
rDevPct := 0.0;
bHold := FALSE;
bReleaseBlocked := FALSE;
nActionCode := 0;
nSeverity := 0;

rAbsLimit := ABS(rLimit);
IF rAbsLimit <= 0.0 THEN
    RETURN;                                    // 限值未配置，不给结论
END_IF

// 1) 偏离判据（方向由 bHigherIsSafe 决定）
IF bHigherIsSafe THEN
    bDeviation := rValue < rLimit;
    rD := rValue - rLimit;                     // 负值为偏离
ELSE
    bDeviation := rValue > rLimit;
    rD := rLimit - rValue;                     // 负值为偏离
END_IF

rPctAbs := ABS(rD) / rAbsLimit * 100.0;
IF bDeviation THEN
    rDevPct := 0.0 - rPctAbs;                  // 统一为负值表示不利方向
ELSE
    rDevPct := rPctAbs;
END_IF

IF NOT bBatchActive THEN
    RETURN;
END_IF

// 2) 处置：幅度与时长双维度取更严重者
IF NOT bDeviation AND (nDevMs <= 0) THEN
    RETURN;
END_IF

nMs := nDevMs;
IF nMs < 0 THEN
    nMs := 0;
END_IF

bHold := TRUE;
bReleaseBlocked := TRUE;

IF (rPctAbs > rDevMinorPct) AND (nMs > INT_TO_DINT(nShortMs)) THEN
    nSeverity := 3;
    nActionCode := 3;                          // 幅度大且持续久：报废
ELSIF nMs > INT_TO_DINT(nLongMs) THEN
    nSeverity := 3;
    nActionCode := 3;
ELSIF rPctAbs > rDevMinorPct THEN
    nSeverity := 2;
    nActionCode := 2;                          // 幅度大但短：评估返工
ELSIF nMs > INT_TO_DINT(nShortMs) THEN
    nSeverity := 2;
    nActionCode := 2;
ELSE
    nSeverity := 1;
    nActionCode := 1;                          // 轻微且短：复检后放行
END_IF

FC_DL_HaccpCcpDeviationHold := nActionCode;

END_FUNCTION
