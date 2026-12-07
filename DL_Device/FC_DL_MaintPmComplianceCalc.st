(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintPmComplianceCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（PM 计划合规率）
 * 功能 (Function)       :
 *   预防性维护（PM）计划完成率与漏项辨识：按计划项数、按期完成数、逾期数、漏做数
 *   算出合规率，并单独指出「逾期但还没做」的项数。
 *   为什么要把「逾期」和「漏做」分开：逾期迟早会做，漏做是永远不会做——
 *   台账里漏一行，那台设备就再也没有 PM 了，下次出现只在故障单上。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 55001 资产管理（维护计划执行
 *                         与绩效评价）、EN 13306 维修术语（计划维修 vs 未执行）、
 *                         IEC 60300-3-1 维修管理；指标口径自定并明确
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL/INT 运算
 * 接口约定 (Contract)   : 三类计数之和可以小于计划项数（剩余 = 未到期），合规率只在
 *                         「应完成 = 按期 + 逾期 + 漏做」上计算，避免月初分母虚高；
 *                         判据：合规率 >= 95% 优秀，>= 85% 合格，< 85% 整改
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   应完成 = nOnTime + nOverdue + nMissed
//   compliance% = nOnTime / 应完成 × 100
//   漏项率% = (nOverdue + nMissed) / 应完成 × 100
// 调用示例 / usage:
//   rC := FC_DL_MaintPmComplianceCalc(nOnTime := 118, nOverdue := 7, nMissed := 3,
//           nPlanned := 150, rCompliancePct => rCp, rGapPct => rG,
//           nVerdict => nV, bMissedAlert => bMA);
// 扫描周期 / 1 h（月度报表，小时级刷新）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_MaintPmComplianceCalc : REAL
VAR_INPUT
    nOnTime  : INT;  // 按期完成项数
    nOverdue : INT;  // 逾期未完成项数
    nMissed  : INT;  // 漏做项数（记录中缺失）
    nPlanned : INT;  // 本期计划项数
END_VAR
VAR_OUTPUT
    rCompliancePct : REAL;   // 合规率 [%]
    rGapPct        : REAL;   // 未达标比例 [%]
    nDueCount      : INT;    // 应完成项数
    nVerdict       : INT;    // 0 整改 ｜ 1 合格 ｜ 2 优秀
    bMissedAlert   : BOOL;   // TRUE = 存在漏做项（需查台账）
END_VAR
VAR CONSTANT
    DL_OK   : REAL := 95.0;
    DL_MID  : REAL := 85.0;
    DL_100  : REAL := 100.0;
    DL_EPS  : REAL := 0.0001;
END_VAR
VAR
    nDue : INT;
END_VAR

// 段 1｜预置
rCompliancePct := 0.0;
rGapPct := 0.0;
nDueCount := 0;
nVerdict := 0;
bMissedAlert := nMissed > 0;

// 段 2｜应完成项数（负计数按 0 处理，防台账负值污染分母）
nDue := 0;
IF nOnTime > 0 THEN
    nDue := nDue + nOnTime;
END_IF;
IF nOverdue > 0 THEN
    nDue := nDue + nOverdue;
END_IF;
IF nMissed > 0 THEN
    nDue := nDue + nMissed;
END_IF;
nDueCount := nDue;

// 段 3｜合规率
IF nDue > 0 THEN
    rCompliancePct := INT_TO_REAL(nOnTime) / INT_TO_REAL(nDue) * DL_100;
    rGapPct := DL_100 - rCompliancePct;
    IF rCompliancePct >= DL_OK THEN
        nVerdict := 2;
    ELSIF rCompliancePct >= DL_MID THEN
        nVerdict := 1;
    ELSE
        nVerdict := 0;
    END_IF;
ELSE
    // 本期无应完成项：无数据不是优秀，判 1 并让上层按「无样本」解释
    rCompliancePct := 0.0;
    nVerdict := 1;
END_IF;

FC_DL_MaintPmComplianceCalc := rCompliancePct;
END_FUNCTION
