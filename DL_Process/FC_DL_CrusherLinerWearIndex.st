(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrusherLinerWearIndex
 * 类型 (Type)           : FC（矿山：破碎机衬板磨损指数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山选矿破碎
 * 功能 (Function)       : 衬板磨损没有直接传感器，只能从"同样排矿口设定下，产品
 *                         越来越粗"反推：新衬板时 P80 是 38 mm，磨薄之后同样设定
 *                         下 P80 变成 46 mm，说明实际破碎腔在变大。本件按 P80 相对
 *                         基线的偏移算磨损指数，并单独给出排矿口实际偏差（设定值与
 *                         实测值之差）——两者必须一起看：P80 变粗但排矿口没变，
 *                         说明是衬板磨损；排矿口本身跑了，那要先修执行机构，不能
 *                         误判成该换衬板（换完还是粗，白花几十万）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据圆锥破碎机衬板磨损与
 *                         排矿口（CSS）—产品粒度（P80）关系、以及"先校执行机构
 *                         再判衬板"的现场诊断次序独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 粒度单位 mm。rP80Base 必须是"新衬板 + 同一 CSS"下的
 *                         实测值，否则指数无意义。bGapSuspect=TRUE 时磨损结论不可信。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rP80Now     : REAL ｜ 当前产品 P80（mm）
// [IN   ] rP80Base    : REAL ｜ 新衬板同 CSS 下 P80（mm）
// [IN   ] rCssSetMm   : REAL ｜ 排矿口设定（mm）
// [IN   ] rCssActMm   : REAL ｜ 排矿口实测（mm）
// [IN   ] rGapTolMm   : REAL ｜ 排矿口允许偏差（mm）
// [IN   ] rWearWarnPct : REAL｜ 磨损预警指数（%，如 12）
// [IN   ] rWearMaxPct : REAL ｜ 磨损到限指数（%，如 25）
// [OUT  ] rWearPct    : REAL ｜ 磨损指数（%，P80 相对基线的增幅）
// [OUT  ] rGapDriftMm : REAL ｜ 排矿口偏差（实测 − 设定）
// [OUT  ] rSizeRatio  : REAL ｜ P80 比值（当前/基线）
// [OUT  ] nLevel      : INT  ｜ 0 正常 / 1 预警 / 2 到限更换
// [OUT  ] bGapSuspect : BOOL ｜ 排矿口偏差超限（结论不可信）
// 调用示例 / usage:
//   nLv := FC_DL_CrusherLinerWearIndex(rP80Now := rP80, rP80Base := 38.0,
//       rCssSetMm := 32.0, rCssActMm := rCssAct, rGapTolMm := 1.5,
//       rWearWarnPct := 12.0, rWearMaxPct := 25.0, rWearPct => rW,
//       rGapDriftMm => rG, rSizeRatio => rR, nLevel => rLv,
//       bGapSuspect => bGs);
// 扫描周期 / scan:   纯函数；每班取样一次（粒度分析本身是离线/在线分析仪低频数据）
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 四则，跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_CrusherLinerWearIndex : INT
VAR_INPUT
    rP80Now     : REAL;
    rP80Base    : REAL;
    rCssSetMm   : REAL;
    rCssActMm   : REAL;
    rGapTolMm   : REAL := 1.5;
    rWearWarnPct : REAL := 12.0;
    rWearMaxPct : REAL := 25.0;
END_VAR
VAR_OUTPUT
    rWearPct    : REAL;
    rGapDriftMm : REAL;
    rSizeRatio  : REAL;
    nLevel      : INT;
    bGapSuspect : BOOL;
END_VAR

FC_DL_CrusherLinerWearIndex := 0;
rWearPct := 0.0;
rGapDriftMm := 0.0;
rSizeRatio := 1.0;
nLevel := 0;
bGapSuspect := FALSE;

// 排矿口偏差先算：执行机构跑了的话，后面的磨损结论不可信
rGapDriftMm := rCssActMm - rCssSetMm;
IF ABS(rGapDriftMm) > ABS(rGapTolMm) THEN
    bGapSuspect := TRUE;
END_IF

IF rP80Base <= 0.0 THEN
    RETURN;
END_IF

rSizeRatio := rP80Now / rP80Base;
rWearPct := (rSizeRatio - 1.0) * 100.0;
IF rWearPct < 0.0 THEN
    rWearPct := 0.0;                           // 产品反而变细：另有原因（给料变化）
END_IF

// 排矿口可疑时只报数值，不升级到更换建议
IF bGapSuspect THEN
    nLevel := 0;
    RETURN;
END_IF

IF rWearPct >= rWearMaxPct THEN
    nLevel := 2;
ELSIF rWearPct >= rWearWarnPct THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF

FC_DL_CrusherLinerWearIndex := nLevel;

END_FUNCTION
