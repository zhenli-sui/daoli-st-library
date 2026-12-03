(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimLineOutputForecast
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真（班次产量预测）
 * 功能 (Function)       : 班次剩余产量预测与缺口判定。剩余时间按实测节拍与可用率
 *                         折算件数，加已完成量得预测产出，再与计划量比得缺口。用实测
 *                         节拍而非理论节拍：理论值只适用于刚换型时，运行一段后必须用
 *                         实际节拍，否则预测永远乐观。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《生产计划与控制》剩余能力折算
 *                         与 VDI 3633 仿真输出口径；可用率修正为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 时间 min，节拍 s，可用率百分数，件数整数。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rRemainMin : REAL ｜ 班次剩余时间 min
// [IN   ] rCtS       : REAL ｜ 实测节拍 s
// [IN   ] rAvailPct  : REAL ｜ 预计可用率 %（含换型/故障预留）
// [IN   ] nDone      : INT  ｜ 已完成 件
// [IN   ] nPlan      : INT  ｜ 计划 件
// [OUT  ] rForecast  : REAL ｜ 预测总产出 件
// [OUT  ] rGapPcs    : REAL ｜ 缺口 件（负=超出计划）
// [OUT  ] rAchPct    : REAL ｜ 预计达成率 %
// [OUT  ] nLevel     : INT  ｜ 0 可达 1 临界(±3%) 2 不可达
// [OUT  ] bBad       : BOOL ｜ 入参非法
// [RET  ] 预测产出  : REAL ｜ 件，非法时返回 -1.0
// 计算口径 / formula: 预测=已完成 + 剩余·60/节拍·可用率；缺口=计划−预测；达成=预测/计划
// 调用示例 / usage:
//   rF := FC_DL_SimLineOutputForecast(rRemainMin := 185.0, rCtS := 46.5, rAvailPct := 88.0,
//           nDone := 312, nPlan := 560,
//           rForecast => rF, rGapPcs => rG, rAchPct => rAc, nLevel => nLv, bBad => bB);
// 扫描周期 / 10 s 周期（班中滚动刷新）
// 运行环境 / env:   IEC 61131-3 标准 ST；节拍须为同产品实测值，换型后须清零重算
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimLineOutputForecast : REAL
VAR_INPUT
    rRemainMin : REAL;   // 剩余时间 [min] / Remaining time [min]
    rCtS       : REAL;   // 实测节拍 [s] / Actual cycle time [s]
    rAvailPct  : REAL;   // 可用率 [%] / Availability [%]
    nDone      : INT;    // 已完成 [件] / Completed [-]
    nPlan      : INT;    // 计划 [件] / Planned [-]
END_VAR
VAR_OUTPUT
    rForecast  : REAL;   // 预测 [件] / Forecast [-]
    rGapPcs    : REAL;   // 缺口 [件] / Gap [-]
    rAchPct    : REAL;   // 达成率 [%] / Achievement [%]
    nLevel     : INT;    // 等级 / Level
    bBad       : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rRemainPcs : REAL;   // 剩余可产 [件] / Remaining capacity [-]
    rPlanR     : REAL;   // 计划实数化 [-] / Plan as real [-]
    rGapPct    : REAL;   // 缺口占比 [-] / Gap ratio [-]
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;
    DL_EPS : REAL := 1.0E-6;
END_VAR

// 段 1｜预置
FC_DL_SimLineOutputForecast := -1.0;
rForecast := 0.0;
rGapPcs := 0.0;
rAchPct := 0.0;
nLevel := 0;
bBad := FALSE;
rRemainPcs := 0.0;
rPlanR := 0.0;
rGapPct := 0.0;

// 段 2｜非有限拦截
IF NOT (rRemainMin > -DL_BIG AND rRemainMin < DL_BIG)
   OR NOT (rCtS > -DL_BIG AND rCtS < DL_BIG)
   OR NOT (rAvailPct > -DL_BIG AND rAvailPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：节拍为正，剩余时间非负，可用率 (0,100]，计划为正
IF rCtS <= DL_EPS OR rRemainMin < 0.0 OR nPlan <= 0 OR nDone < 0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rAvailPct <= 0.0 OR rAvailPct > 100.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜剩余可产与预测
rRemainPcs := (rRemainMin * 60.0 / rCtS) * (rAvailPct / 100.0);
rForecast := INT_TO_REAL(nDone) + rRemainPcs;
IF NOT (rForecast > -DL_BIG AND rForecast < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 5｜缺口与达成率
rPlanR := INT_TO_REAL(nPlan);
rGapPcs := rPlanR - rForecast;
rAchPct := (rForecast / rPlanR) * 100.0;

// 段 6｜分级：缺口绝对值 3% 内为临界，超出为不可达
rGapPct := rGapPcs / rPlanR;
IF rGapPct > 0.03 THEN
    nLevel := 2;
ELSIF rGapPct > -0.03 THEN
    nLevel := 1;
ELSE
    nLevel := 0;   // 超出计划 3% 以上，明确可达
END_IF;

FC_DL_SimLineOutputForecast := rForecast;
END_FUNCTION
