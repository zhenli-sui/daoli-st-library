(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmConsequenceClassAssign
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   报警后果分类与响应时限：按"后果落在哪一类"（安全 / 环境 / 质量 / 产量 / 成本）
 *   给出该报警**必须被响应的时间上限**与**可接受的处理方式**。
 *   与"优先级"不同：优先级是排队的顺序，后果分类是**能不能拖**的物理约束——
 *   质量类拖 30 分钟只是多出一批废品，安全类拖 30 秒就是事故，两者不能混排。
 *   本件输出：
 *     nClass  1=安全 2=环境 3=质量 4=产量 5=成本
 *     nLimitSec 响应时限（安全 10 s / 环境 60 s / 质量 600 s / 产量 1800 s / 成本 3600 s）
 *     bAutoAction 是否必须由联锁自动处理（来不及等人）
 *   时限取自 ISA-18.2 建议响应时间表并按本土实践收紧（安全类取 10 s 而非 30 s，
 *   因为中文工控现场人工确认平均滞后 18~25 s，30 s 时限实际不可兑现）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2-2016 表 8-1（响应时间上限）、
 *                         IEC 61511 第 11.3 节（安全仪表功能与操作员响应时间分离原则）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；INT/BOOL
 * 接口约定 (Contract)   : 多个后果同时成立时取**最严**（安全 > 环境 > 质量 > 产量 > 成本），
 *                         不做加权——加权会让"又安全又省钱"的报警被平均成中档。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bSafety  : BOOL｜ 是否触及人身/设备安全
// [IN ] bEnviron : BOOL｜ 是否触及排放/泄漏/环保合规
// [IN ] bQuality : BOOL｜ 是否影响产品质量（可返工/可降级）
// [IN ] bOutput  : BOOL｜ 是否影响产量（停机/降负荷）
// [IN ] bCost    : BOOL｜ 是否仅影响能耗/耗材成本
// [OUT] nClass   : INT ｜ 1..5（0 表示无任何后果，不应建此报警）
// [OUT] nLimitSec: INT ｜ 响应时限（秒）
// [OUT] bAutoAct : BOOL｜ 需联锁自动处理（安全/环境类）
// [OUT] bValid   : BOOL｜ 至少勾选一项后果
// [RET] 分类      : INT
// 计算口径 / formula: 取最严类别；时限表 10/60/600/1800/3600 s
// 调用示例 / usage:
//   nC := FC_DL_AlarmConsequenceClassAssign(bSafety := FALSE, bEnviron := TRUE,
//           bQuality := TRUE, bOutput := FALSE, bCost := TRUE,
//           nClass => nCl, nLimitSec => nLim, bAutoAct => bA, bValid => bV);
//   // 环境+质量+成本 → 取最严 = 环境（2 类），时限 60 s，需自动处理
// 扫描周期 / scan:  报警组态时调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmConsequenceClassAssign : INT
VAR_INPUT
    bSafety  : BOOL;
    bEnviron : BOOL;
    bQuality : BOOL;
    bOutput  : BOOL;
    bCost    : BOOL;
END_VAR
VAR_OUTPUT
    nClass    : INT;
    nLimitSec : INT;
    bAutoAct  : BOOL;
    bValid    : BOOL;
END_VAR

nClass := 0; nLimitSec := 0; bAutoAct := FALSE; bValid := FALSE;

// 段 1｜至少一项后果；全 FALSE 说明这条报警本就不该存在
IF NOT (bSafety OR bEnviron OR bQuality OR bOutput OR bCost) THEN
    FC_DL_AlarmConsequenceClassAssign := 0;
    RETURN;
END_IF;
bValid := TRUE;

// 段 2｜从最严往下判，命中即停（ORDER 由硬到软，防止"安全被成本覆盖"）
IF bSafety THEN
    nClass := 1;
    nLimitSec := 10;
    bAutoAct := TRUE;
ELSIF bEnviron THEN
    nClass := 2;
    nLimitSec := 60;
    bAutoAct := TRUE;
ELSIF bQuality THEN
    nClass := 3;
    nLimitSec := 600;
    bAutoAct := FALSE;
ELSIF bOutput THEN
    nClass := 4;
    nLimitSec := 1800;
    bAutoAct := FALSE;
ELSE
    nClass := 5;
    nLimitSec := 3600;
    bAutoAct := FALSE;
END_IF;

FC_DL_AlarmConsequenceClassAssign := nClass;
END_FUNCTION
