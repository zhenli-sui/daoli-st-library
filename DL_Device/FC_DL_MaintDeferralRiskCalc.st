(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintDeferralRiskCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（维护延期风险）
 * 功能 (Function)       :
 *   维护延期风险指数与「最多还能拖几天」的量化：劣化速率 × 已拖延天数 × 后果等级
 *   ÷ 检出能力，折成 0~100 的风险预算占用。维修计划会上一句「这台再等等」，
 *   需要的是一个能被驳倒的数字，而不是一句「我觉得还行」。
 *   公式刻意做得可解释：四项都是现场能填的，改一个数就能看出风险怎么变。
 *   注意：检出因子越大（越容易被发现）风险越低——这是有争议的取舍，已在头注写明。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 55000 资产管理（风险-based
 *                         维护决策）、IEC 60300-3-11 以可靠性为中心的维修（RCM 的
 *                         后果×概率框架）、ISO 14224 设备可靠性数据（劣化与失效模式）；
 *                         评分模型为本件自定工程口径，非标准强制公式
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL/INT 运算
 * 接口约定 (Contract)   : 后果等级 1~4（1 轻微/2 影响单机/3 停线/4 安全环境）；
 *                         检出因子 0.5~2.0（越小越难发现，风险越高）；
 *                         风险预算固定 100 分；允许延期天数 = 预算 ÷ 每日风险消耗
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   日耗 = 劣化速率[%/天] × 后果等级 ÷ 检出因子
//   risk = min(100, 已延期天数 × 日耗)
//   maxDays = 100 ÷ 日耗                 （风险预算用尽前还能拖的天数）
//   判据：risk >= 100 → 必须本周期处理；>= 70 → 排入下一窗口；否则可继续观察
// 调用示例 / usage:
//   rRisk := FC_DL_MaintDeferralRiskCalc(nDaysDeferred := 18, rDegradePerDayPct := 0.6,
//              nConsequence := 3, rDetectFactor := 1.0, rDailyCost => rCost,
//              rRiskIndex => rR, nMaxDeferDays => nMax, nAction => nAct, bOverdue => bOd);
// 扫描周期 / 1 h（维护计划评审节奏，小时级刷新足够）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸；权重与预算需按本厂口径标定）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MaintDeferralRiskCalc : REAL
VAR_INPUT
    nDaysDeferred     : INT;    // 已延期天数
    rDegradePerDayPct : REAL;   // 劣化速率 [%/天]（由趋势斜率折算）
    nConsequence      : INT;    // 后果等级 1~4
    rDetectFactor     : REAL;   // 检出因子 0.5~2.0（越大越容易被发现）
END_VAR
VAR_OUTPUT
    rDailyCost    : REAL;  // 每日风险消耗 [分/天]
    rRiskIndex    : REAL;  // 风险指数 0~100
    nMaxDeferDays : INT;   // 预算内允许的最大延期天数
    nAction       : INT;   // 0 继续观察 ｜ 1 排入下一窗口 ｜ 2 本周期必须处理
    bOverdue      : BOOL;  // TRUE = 预算耗尽
END_VAR
VAR CONSTANT
    DL_BUDGET : REAL := 100.0;
    DL_L1     : REAL := 70.0;
    DL_DFMIN  : REAL := 0.5;
    DL_DFMAX  : REAL := 2.0;
    DL_EPS    : REAL := 0.0001;
    DL_MAXD   : REAL := 3650.0;   // 允许天数上限，防出现天文数字
END_VAR
VAR
    rCons : REAL;
    rDet  : REAL;
    rRate : REAL;
    rDays : REAL;
END_VAR

// 段 1｜预置
rDailyCost := 0.0;
rRiskIndex := 0.0;
nMaxDeferDays := 0;
nAction := 0;
bOverdue := FALSE;

// 段 2｜输入钳位（后果等级与检出因子都按工程范围裁剪，避免 0 作分母）
IF nConsequence < 1 THEN
    rCons := 1.0;
ELSIF nConsequence > 4 THEN
    rCons := 4.0;
ELSE
    rCons := INT_TO_REAL(nConsequence);
END_IF;
rDet := LIMIT(DL_DFMIN, rDetectFactor, DL_DFMAX);
IF rDegradePerDayPct < 0.0 THEN
    rRate := 0.0;
ELSE
    rRate := rDegradePerDayPct;
END_IF;

// 段 3｜日耗与风险
IF rDet > DL_EPS THEN
    rDailyCost := rRate * rCons / rDet;
END_IF;

IF rDailyCost > DL_EPS THEN
    rDays := INT_TO_REAL(nDaysDeferred);
    IF rDays < 0.0 THEN
        rDays := 0.0;
    END_IF;
    rRiskIndex := rDays * rDailyCost;
    IF rRiskIndex > DL_BUDGET THEN
        rRiskIndex := DL_BUDGET;
    END_IF;

    rRiskIndex := rRiskIndex;
    rRate := DL_BUDGET / rDailyCost;   // 复用局部变量存允许天数
    IF rRate > DL_MAXD THEN
        rRate := DL_MAXD;
    END_IF;
    nMaxDeferDays := REAL_TO_INT(rRate);
ELSE
    // 无劣化或劣化为 0：无期限可延（但仍需按计划窗口复核）
    nMaxDeferDays := 365;
END_IF;

// 段 4｜分级
IF rRiskIndex >= DL_BUDGET THEN
    nAction := 2;
    bOverdue := TRUE;
ELSIF rRiskIndex >= DL_L1 THEN
    nAction := 1;
ELSE
    nAction := 0;
END_IF;

FC_DL_MaintDeferralRiskCalc := rRiskIndex;
END_FUNCTION
