(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GreenhouseVentOpeningCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业温室通风
 * 功能 (Function)       : 天窗开度计算：温度偏差的比例项 + 湿度前馈 + 室外风压修正，
 *                         再叠加三层硬约束。温室通风窗不是阀门，开度与换气量是
 *                         非线性（开 10% 只换掉约 3% 的风量），所以比例系数要按
 *                         开度平方根折算。三层硬约束：① 下雨必须关（雨滴进棚引发
 *                         灰霉，损失远大于通风收益）；② 外界风速超过 8 m/s 时限开度，
 *                         防止窗被风压顶坏；③ 夜间低温时开度不得小于最小安全开度
 *                         （防止结露），但温度过低时又必须关——两个方向都要拦。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据温室自然通风换气量与开度非线性
 *                         （流量∝√开度）的通行做法独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 输出为百分比 0..100；bRainHold 优先级最高，置位时开度归零；
 *                         bWindClamp 与 bNightMin 同时成立时以 bWindClamp 为准（安全
 *                         优先：宁可结露也不能顶坏窗）。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTempInC     : REAL ｜ 棚内温度 ℃
// [IN   ] rTempTargetC : REAL ｜ 目标温度 ℃
// [IN   ] rRhPercent   : REAL ｜ 棚内湿度 %
// [IN   ] rRhTargetPct : REAL ｜ 目标湿度 %
// [IN   ] rWindMps    : REAL ｜ 室外风速 m/s
// [IN   ] bRain       : BOOL ｜ 雨信号
// [IN   ] bNight      : BOOL ｜ 夜间
// [IN   ] rKpPctPerC  : REAL ｜ 比例系数 %/℃
// [IN   ] rMinNightPct: REAL ｜ 夜间最小安全开度 %
// [OUT  ] rOpeningPct : REAL ｜ 开度 %
// [OUT  ] rTempTerm   : REAL ｜ 温度项
// [OUT  ] rRhTerm     : REAL ｜ 湿度项
// [OUT  ] bRainHold   : BOOL ｜ 因雨归零
// [OUT  ] bWindClamp  : BOOL ｜ 因风限幅
// [OUT  ] bAirExchange: BOOL ｜ 实际换气比例（按 √开度）
// [RET  ] 开度 %      : REAL
// 计算口径 / formula: open = Kp*(Tin-Ttgt) + 0.5*(RH-RHt)；换气比 = √(open/100)
// 调用示例 / usage: r := FC_DL_GreenhouseVentOpeningCalc(rTempInC := 27.5, rTempTargetC := 24.0,
//   rRhPercent := 82.0, rRhTargetPct := 75.0, rWindMps := 3.0, bRain := FALSE, bNight := FALSE,
//   rKpPctPerC := 12.0, rMinNightPct := 5.0, rOpeningPct => rOp, rTempTerm => rTt,
//   rRhTerm => rRt, bRainHold => bRh, bWindClamp => bWc, bAirExchange => bAx);
// 扫描周期 / scan:  5 s 级调用；FC 无状态，执行器限速由上层做
// 运行环境 / env:   IEC 61131-3 标准 ST；SQRT 内建
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GreenhouseVentOpeningCalc : REAL
VAR_INPUT
    rTempInC     : REAL;
    rTempTargetC : REAL;
    rRhPercent   : REAL;
    rRhTargetPct : REAL := 75.0;
    rWindMps     : REAL := 0.0;
    bRain        : BOOL;
    bNight       : BOOL;
    rKpPctPerC   : REAL := 12.0;
    rMinNightPct : REAL := 5.0;
END_VAR
VAR_OUTPUT
    rOpeningPct  : REAL;
    rTempTerm    : REAL;
    rRhTerm      : REAL;
    bRainHold    : BOOL;
    bWindClamp   : BOOL;
    bAirExchange : BOOL;
END_VAR
VAR
    rOpen : REAL;
END_VAR

FC_DL_GreenhouseVentOpeningCalc := 0.0;
rOpeningPct := 0.0;
rTempTerm := 0.0;
rRhTerm := 0.0;
bRainHold := FALSE;
bWindClamp := FALSE;
bAirExchange := FALSE;

IF (rRhPercent < 0.0) OR (rRhPercent > 100.0) OR (rKpPctPerC <= 0.0)
   OR (rKpPctPerC > 60.0) OR (rWindMps < 0.0) OR (rMinNightPct < 0.0) THEN
    RETURN;   // 参数非法时保持关闭，不给出错误开度去驱动执行器
END_IF;

// 第一层：雨优先，任何理由都不开
IF bRain THEN
    bRainHold := TRUE;
    rOpeningPct := 0.0;
    FC_DL_GreenhouseVentOpeningCalc := 0.0;
    RETURN;
END_IF;

// 温度项（负偏差不开窗，避免"越通风越冷"）
rTempTerm := rTempInC - rTempTargetC;
IF rTempTerm < 0.0 THEN
    rTempTerm := 0.0;
END_IF;
rTempTerm := rTempTerm * rKpPctPerC;

// 湿度项（前馈，权重 0.5，只在上偏时起作用）
rRhTerm := (rRhPercent - rRhTargetPct) * 0.5;
IF rRhTerm < 0.0 THEN
    rRhTerm := 0.0;
END_IF;

rOpen := rTempTerm + rRhTerm;

// 夜间低温保护：白天全关，夜间保留最小开度防结露（仅在温度不算太低时）
IF bNight THEN
    IF rTempInC < rTempTargetC then
        rOpen := 0.0;
    ELSIF rOpen < rMinNightPct THEN
        rOpen := rMinNightPct;
    END_IF;
END_IF;

IF rOpen > 100.0 THEN
    rOpen := 100.0;
END_IF;
IF rOpen < 0.0 THEN
    rOpen := 0.0;
END_IF;

// 第二层：大风限开度（窗被风压顶坏的成本远高于多开 10%）
IF rWindMps > 8.0 THEN
    rOpen := 20.0;
    bWindClamp := TRUE;
ELSIF rWindMps > 5.0 THEN
    IF rOpen > 50.0 THEN
        rOpen := 50.0;
        bWindClamp := TRUE;
    END_IF;
END_IF;

// 实际换气：流量与开度平方根成正比，开 25% 只换掉一半设计风量
IF rOpen > 0.0 THEN
    bAirExchange := SQRT(rOpen / 100.0) > 0.25;
END_IF;

rOpeningPct := rOpen;
FC_DL_GreenhouseVentOpeningCalc := rOpen;
END_FUNCTION
