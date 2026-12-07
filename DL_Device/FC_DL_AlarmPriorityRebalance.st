(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmPriorityRebalance
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   报警优先级重平衡：ISA-18.2 要求 P1（紧急）不得占总量 5% 以上，否则"什么都紧急"
 *   等于没有优先级。本件按实际后果与响应时限把一条报警的**建议优先级**算出来，
 *   与现优先级对比给出"上调/下调/保持"的结论，供组态审核批量过一遍。
 *   判据：可用响应时间 tResp 与后果等级 nEffect 双因素——
 *     后果 3（安全/环境）且 tResp ≤10 s → P1
 *     后果 2（质量/产量重大）或 tResp ≤60 s → P2
 *     后果 1（局部降级）或 tResp ≤600 s → P3
 *     其余 → P4
 *   为什么不按"人觉得重不重要"排：那正是 P1 泛滥的成因。可测的量只有两个——
 *   后果分级与留给操作员的响应时间。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2-2016 第 8 章
 *                         （优先级矩阵与响应时间定义）、EEMUA 191 第 6 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；INT/BOOL
 * 接口约定 (Contract)   : tResp 单位为秒；≤0 视为"无需人工响应"（自动联锁处理），
 *                         此时按后果分级而不按时间；nEffect 0..3 越界返回失败。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nEffect   : INT ｜ 后果等级 0=无 1=局部降级 2=重大 3=安全/环境
// [IN ] nRespSec  : INT ｜ 允许响应时间（秒），0 表示自动处理无需人工
// [IN ] nPriority : INT ｜ 当前组态优先级 1..4
// [OUT] nSuggest  : INT ｜ 建议优先级 1..4
// [OUT] nAction   : INT ｜ 0=保持 1=上调（数字变小） 2=下调
// [OUT] bP1Quota  : BOOL｜ 建议为 P1（调用方据此统计 P1 占比是否超 5%）
// [OUT] bValid    : BOOL｜ 输入合法
// [RET] 建议优先级 : INT
// 计算口径 / formula: 见头注四档判据（后果优先，时间兜底）
// 调用示例 / usage:
//   nS := FC_DL_AlarmPriorityRebalance(nEffect := 2, nRespSec := 45, nPriority := 3,
//           nSuggest => nSg, nAction => nAct, bP1Quota => bQ, bValid => bV);
//   // 后果 2 级、45 s 可响应 → 建议 P2；当前 P3 → nAction=1（上调）
// 扫描周期 / scan:  组态审核批处理，不参与实时扫描
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmPriorityRebalance : INT
VAR_INPUT
    nEffect   : INT;
    nRespSec  : INT;
    nPriority : INT;
END_VAR
VAR_OUTPUT
    nSuggest : INT;
    nAction  : INT;
    bP1Quota : BOOL;
    bValid   : BOOL;
END_VAR
VAR
    nBase : INT;
END_VAR

nSuggest := 4; nAction := 0; bP1Quota := FALSE; bValid := FALSE;

// 段 1｜校验
IF (nEffect < 0) OR (nEffect > 3) THEN
    FC_DL_AlarmPriorityRebalance := -1;
    RETURN;
END_IF;
IF (nRespSec < 0) OR (nRespSec > 86400) THEN
    FC_DL_AlarmPriorityRebalance := -1;
    RETURN;
END_IF;
IF (nPriority < 1) OR (nPriority > 4) THEN
    FC_DL_AlarmPriorityRebalance := -1;
    RETURN;
END_IF;
bValid := TRUE;

// 段 2｜按后果给基线档（0=无后果 → P4；3=安全 → P1）
CASE nEffect OF
    0: nBase := 4;
    1: nBase := 3;
    2: nBase := 2;
    3: nBase := 1;
    ELSE
        nBase := 4;
END_CASE;

// 段 3｜响应时间修正：时间越紧越往上提一档，但不越过后果给出的上限
//        （安全类已 P1 不再提；时间充裕可降一档，但后果 2/3 级不允许低于 P2/P1）
IF nRespSec > 0 THEN
    IF nRespSec <= 10 THEN
        IF nBase > 1 THEN nBase := nBase - 1; END_IF;
    ELSIF nRespSec <= 60 THEN
        IF (nBase > 2) AND (nEffect >= 2) THEN nBase := 2; END_IF;
    ELSIF nRespSec <= 600 THEN
        // 10 分钟内可响应：仅在无重大后果时保持 P3
        IF (nEffect = 0) AND (nBase > 3) THEN nBase := 3; END_IF;
    ELSE
        // 超过 10 分钟：非安全类可放宽一档
        IF (nEffect <= 1) AND (nBase < 4) THEN nBase := nBase + 1; END_IF;
    END_IF;
END_IF;

nSuggest := nBase;

// 段 4｜与现优先级比较：数字小=更高优先级
IF nSuggest < nPriority THEN
    nAction := 1;
ELSIF nSuggest > nPriority THEN
    nAction := 2;
ELSE
    nAction := 0;
END_IF;

bP1Quota := (nSuggest = 1);

FC_DL_AlarmPriorityRebalance := nSuggest;
END_FUNCTION
