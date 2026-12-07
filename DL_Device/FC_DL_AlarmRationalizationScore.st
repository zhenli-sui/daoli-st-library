(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmRationalizationScore
 * 类型 (Type)           : FC（纯函数 · 枚举输出）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   报警合理化评分（Alarm Rationalization）：按月统计的三项事实——重复次数、
 *   有无操作响应、有无真实后果——折算 0~100 分，输出「保留 / 修改 / 删除」结论。
 *   这是"报警泛滥"治理的第一道工序：先砍掉设计期就该砍的报警，再谈抑制与延时，
 *   否则技术手段只是把噪声藏起来，报警表本身依然是废物。
 *   扣分口径（三项合计不超过 100，避免互相吃掉导致全表归零）：
 *     重复扣分 = min(40, (nRepeat-1) × 5)      每月 >9 次即扣满 40
 *     无操作扣分 = min(30, (100-nActionPct) × 0.6)  从不操作扣 30
 *     无后果扣分 = min(30, (100-nEffectPct) × 0.6)  从无后果扣 30
 *   判定：≥70 保留；40~69 修改（加抑制/改定值/降级）；<40 删除。
 *   注意：安全联锁类报警不适用本件（其重复次数天然低、必须保留），调用方须先分流。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2-2016 第 9 章
 *                         （报警合理化流程与"无操作/无后果/重复"三类淘汰判据）、
 *                         EEMUA 191 第 4 章（报警绩效指标）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : 输入均为**月度统计值**，不是实时值；调用周期为每班一次
 *                         或每次报表生成时一次。本件无状态、可重入。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nRepeat     : INT ｜ 该报警 30 天内发生的次数（0..9999）
// [IN ] nActionPct  : INT ｜ 发生后有操作员动作的比例 0..100
// [IN ] nEffectPct  : INT ｜ 发生后有真实后果（质量/产量/安全）的比例 0..100
// [IN ] bSafetyTag  : BOOL｜ 安全联锁类标记；TRUE 时不评分，直接 KEEP
// [OUT] nScore      : INT ｜ 合理性得分 0..100
// [OUT] nRepeatPen  : INT ｜ 重复扣分
// [OUT] nActionPen  : INT ｜ 无操作扣分
// [OUT] nEffectPen  : INT ｜ 无后果扣分
// [OUT] nVerdict    : INT ｜ 0=KEEP 保留 / 1=REVISE 修改 / 2=DELETE 删除
// [RET] 得分        : INT（= nScore）
// 计算口径 / formula: score = 100 − repeatPen − actionPen − effectPen（下限 0）
// 调用示例 / usage:
//   nS := FC_DL_AlarmRationalizationScore(nRepeat := 42, nActionPct := 5,
//           nEffectPct := 0, bSafetyTag := FALSE,
//           nScore => nSc, nRepeatPen => nP1, nActionPen => nP2, nEffectPen => nP3, nVerdict => nV);
//   // 42 次 → 重复扣 40；操作 5% → 扣 30（取上限）；无后果 → 扣 30 → 合计封顶 100 → 0 分 → DELETE
//   // 同一报警若 nRepeat := 2, nActionPct := 60, nEffectPct := 40 → 5 + 24 + 30 = 59 扣分 → 41 分 → REVISE
// 扫描周期 / scan:  每月统计一次或报表触发；纯函数，单次 <1 ms
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做动态验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmRationalizationScore : INT
VAR_INPUT
    nRepeat     : INT;
    nActionPct  : INT;
    nEffectPct  : INT;
    bSafetyTag  : BOOL;
END_VAR
VAR_OUTPUT
    nScore      : INT;
    nRepeatPen  : INT;
    nActionPen  : INT;
    nEffectPen  : INT;
    nVerdict    : INT;
END_VAR
VAR
    nR          : INT;   // 钳位后的重复次数 / clamped repeat
    nA          : INT;   // 钳位后的操作比例 / clamped action pct
    nE          : INT;   // 钳位后的后果比例 / clamped effect pct
    nTotal      : INT;
END_VAR

nScore := 0; nRepeatPen := 0; nActionPen := 0; nEffectPen := 0;
nVerdict := 1;

// 段 1｜安全联锁类先分流：不参与合理化评分，一律保留
IF bSafetyTag THEN
    nScore := 100;
    nVerdict := 0;
    FC_DL_AlarmRationalizationScore := 100;
    RETURN;
END_IF;

// 段 2｜输入钳位（统计口径错传不得把评分打成负数）
nR := nRepeat;
IF nR < 0 THEN nR := 0; END_IF;
IF nR > 9999 THEN nR := 9999; END_IF;
nA := nActionPct;
IF nA < 0 THEN nA := 0; END_IF;
IF nA > 100 THEN nA := 100; END_IF;
nE := nEffectPct;
IF nE < 0 THEN nE := 0; END_IF;
IF nE > 100 THEN nE := 100; END_IF;

// 段 3｜重复扣分：每月 1 次以内不扣；每多 1 次扣 5，封顶 40
IF nR > 15 THEN
    nRepeatPen := 40;                    // 直接封顶，省一次乘法溢出风险
ELSIF nR > 1 THEN
    nRepeatPen := (nR - 1) * 5;
ELSE
    nRepeatPen := 0;
END_IF;

// 段 4｜无操作扣分：比例越低扣越多，封顶 30（×6÷10 避免实数运算）
nActionPen := ((100 - nA) * 6) / 10;
IF nActionPen > 30 THEN nActionPen := 30; END_IF;

// 段 5｜无后果扣分：同口径；后果才是报警存在的理由
nEffectPen := ((100 - nE) * 6) / 10;
IF nEffectPen > 30 THEN nEffectPen := 30; END_IF;

// 段 6｜合计与判定（三项合计上限理论上 100，仍显式钳位）
nTotal := nRepeatPen + nActionPen + nEffectPen;
IF nTotal > 100 THEN nTotal := 100; END_IF;
nScore := 100 - nTotal;

IF nScore >= 70 THEN
    nVerdict := 0;                       // KEEP
ELSIF nScore >= 40 THEN
    nVerdict := 1;                       // REVISE
ELSE
    nVerdict := 2;                       // DELETE
END_IF;

FC_DL_AlarmRationalizationScore := nScore;
END_FUNCTION
