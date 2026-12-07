(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimLineChangeoverLoss
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真（换型损失）
 * 功能 (Function)       : 换型产能损失核算与 SMED 改善量化。换型总时间按内部/外部
 *                         拆开——内部占用设备、外部可与生产并行；只有内部时间才折算
 *                         成产能损失件数。这是 SMED 的唯一正确度量：把外部作业也算进
 *                         损失会高估改善空间，只算总时间则无法区分改善手段。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Shingo SMED 内外部作业定义与
 *                         《生产系统建模与仿真》换型损失口径；公式与拆分规则独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 时间 min，节拍 s，批量件数；损失件数为实数（可含小数储备）。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rInternalMin : REAL ｜ 内部换型时间 min（设备停机）
// [IN   ] rExternalMin : REAL ｜ 外部换型时间 min（并行准备）
// [IN   ] rTactS       : REAL ｜ 节拍 s
// [IN   ] nBatchQty    : INT  ｜ 换后批量 件
// [IN   ] rTargetMin   : REAL ｜ 目标内部换型 min
// [OUT  ] rLossPcs     : REAL ｜ 产能损失 件
// [OUT  ] rLossPct     : REAL ｜ 占批量 %
// [OUT  ] rAvailPct    : REAL ｜ 批量可用率 %
// [OUT  ] nLevel       : INT  ｜ 0 达标 1 超目标 2 超目标一倍
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 损失件数   : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula: 损失=内部时间·60/节拍 [件]；占批量=损失/批量·100；
//                     可用率=批量/(批量+损失)·100
// 调用示例 / usage:
//   rL := FC_DL_SimLineChangeoverLoss(rInternalMin := 24.0, rExternalMin := 18.0,
//           rTactS := 45.0, nBatchQty := 800, rTargetMin := 20.0,
//           rLossPcs => rL, rLossPct => rP, rAvailPct => rA, nLevel => nLv, bBad => bB);
// 扫描周期 / 1 s 周期（换型计时来自设备状态字）
// 运行环境 / env:   IEC 61131-3 标准 ST；外部时间只做展示，不进损失算式
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimLineChangeoverLoss : REAL
VAR_INPUT
    rInternalMin : REAL;   // 内部时间 [min] / Internal changeover [min]
    rExternalMin : REAL;   // 外部时间 [min] / External changeover [min]
    rTactS       : REAL;   // 节拍 [s] / Cycle time [s]
    nBatchQty    : INT;    // 批量 [件] / Batch size [-]
    rTargetMin   : REAL;   // 目标内部 [min] / Target internal [min]
END_VAR
VAR_OUTPUT
    rLossPcs     : REAL;   // 损失 [件] / Lost pieces [-]
    rLossPct     : REAL;   // 损失占比 [%] / Loss ratio [%]
    rAvailPct    : REAL;   // 可用率 [%] / Availability in batch [%]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rBatchR      : REAL;   // 批量实数化 [-] / Batch as real [-]
    rRatio       : REAL;   // 内部/目标 [-] / Internal over target [-]
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;
    DL_EPS : REAL := 1.0E-6;
END_VAR

// 段 1｜预置
FC_DL_SimLineChangeoverLoss := -1.0;
rLossPcs := 0.0;
rLossPct := 0.0;
rAvailPct := 0.0;
nLevel := 0;
bBad := FALSE;
rBatchR := 0.0;
rRatio := 0.0;

// 段 2｜非有限拦截
IF NOT (rInternalMin > -DL_BIG AND rInternalMin < DL_BIG)
   OR NOT (rExternalMin > -DL_BIG AND rExternalMin < DL_BIG)
   OR NOT (rTactS > -DL_BIG AND rTactS < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rTargetMin > -DL_BIG AND rTargetMin < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：节拍与目标为正，内部时间非负，批量正
IF rTactS <= DL_EPS OR rTargetMin <= DL_EPS OR nBatchQty <= 0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rInternalMin < 0.0 OR rExternalMin < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜内部时间折损失件数（外部时间不计）
rLossPcs := (rInternalMin * 60.0) / rTactS;
rBatchR := INT_TO_REAL(nBatchQty);
rLossPct := (rLossPcs / rBatchR) * 100.0;
rAvailPct := (rBatchR / (rBatchR + rLossPcs)) * 100.0;
IF NOT (rAvailPct > -DL_BIG AND rAvailPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 5｜分级：以内部时间为准（SMED 改善只压内部）
rRatio := rInternalMin / rTargetMin;
IF rRatio >= 2.0 THEN
    nLevel := 2;
ELSIF rRatio > 1.0 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_SimLineChangeoverLoss := rLossPcs;
END_FUNCTION
