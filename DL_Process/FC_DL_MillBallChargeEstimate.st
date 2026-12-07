(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MillBallChargeEstimate
 * 类型 (Type)           : FC（矿山：磨机充填率与装球量估算）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山选矿磨矿
 * 功能 (Function)       : 球磨机装球量直接影响磨矿效率与电耗：装少了磨不细、装多了
 *                         闷磨且衬板磨损快。装球量不能在线称，行业惯用"功率法"：
 *                         磨机功率与筒内物料（含钢球）质量近似成正比，由空载功率与
 *                         额定功率线性插出充填率。本件把功率折算成充填率与装球量
 *                         （按堆积密度换算），并给出"欠装/过装"判定。注意：功率还
 *                         受矿浆浓度影响，故同时要求调用方传入装载率是否稳定，否则
 *                         只报数值不报结论——这是把功率法当精密计量的反面教材。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据球磨机功率-充填率线性近似
 *                         （空载功率法）与钢球堆积密度定义独立实现；未复制源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 充填率为"钢球占筒体有效容积的百分比"（常见 30~45%）。
 *                         rBulkDensityT 为含空隙的钢球堆积密度（约 4.6~5.0 t/m³）。
 *                         bStable=FALSE 时 bLowCharge/bHighCharge 不置位。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rPowerKw      : REAL ｜ 磨机运行功率（kW）
// [IN   ] rNoLoadKw     : REAL ｜ 空载功率（kW，无球无料时的稳态功率）
// [IN   ] rRatedKw      : REAL ｜ 额定（满装）功率（kW）
// [IN   ] rMaxFillPct   : REAL ｜ 额定功率对应的充填率（%，如 45）
// [IN   ] rMillVolM3    : REAL ｜ 筒体有效容积（m³）
// [IN   ] rBulkDensityT : REAL ｜ 钢球堆积密度（t/m³）
// [IN   ] rLowPct       : REAL ｜ 欠装门槛（%，如 28）
// [IN   ] rHighPct      : REAL ｜ 过装门槛（%，如 46）
// [IN   ] bStable       : BOOL ｜ 装载/浓度稳定（否则只报数值）
// [OUT  ] rFillPct      : REAL ｜ 估算充填率（%）
// [OUT  ] rBallT        : REAL ｜ 估算装球量（t）
// [OUT  ] rPowerUtilPct : REAL ｜ 功率利用率（%）
// [OUT  ] bLowCharge    : BOOL ｜ 欠装
// [OUT  ] bHighCharge   : BOOL ｜ 过装
// [OUT  ] bParamOk      : BOOL ｜ 参数合法
// 调用示例 / usage:
//   rFill := FC_DL_MillBallChargeEstimate(rPowerKw := rP, rNoLoadKw := 180.0,
//       rRatedKw := 1250.0, rMaxFillPct := 45.0, rMillVolM3 := 78.0,
//       rBulkDensityT := 4.8, rLowPct := 28.0, rHighPct := 46.0,
//       bStable := bStableLoad, rFillPct => rF, rBallT => rT,
//       rPowerUtilPct => rU, bLowCharge => bL, bHighCharge => bH,
//       bParamOk => bP);
// 扫描周期 / scan:   纯函数；用 5 min 平均功率调用，瞬时功率波动达 ±10%
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 四则，跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_MillBallChargeEstimate : REAL
VAR_INPUT
    rPowerKw      : REAL;
    rNoLoadKw     : REAL := 180.0;
    rRatedKw      : REAL := 1250.0;
    rMaxFillPct   : REAL := 45.0;
    rMillVolM3    : REAL := 78.0;
    rBulkDensityT : REAL := 4.8;
    rLowPct       : REAL := 28.0;
    rHighPct      : REAL := 46.0;
    bStable       : BOOL := TRUE;
END_VAR
VAR_OUTPUT
    rFillPct      : REAL;
    rBallT        : REAL;
    rPowerUtilPct : REAL;
    bLowCharge    : BOOL;
    bHighCharge   : BOOL;
    bParamOk      : BOOL;
END_VAR
VAR
    rSpan : REAL;
    rFrac : REAL;
END_VAR

FC_DL_MillBallChargeEstimate := 0.0;
rFillPct := 0.0;
rBallT := 0.0;
rPowerUtilPct := 0.0;
bLowCharge := FALSE;
bHighCharge := FALSE;
bParamOk := (rRatedKw > rNoLoadKw) AND (rMaxFillPct > 0.0);

IF NOT bParamOk THEN
    RETURN;
END_IF

rSpan := rRatedKw - rNoLoadKw;
rFrac := (rPowerKw - rNoLoadKw) / rSpan;

// 低于空载功率只能是仪表/停机状态，不给负充填率
IF rFrac < 0.0 THEN
    rFrac := 0.0;
END_IF
// 允许短时超额定（过装），但充填率封顶在 1.15 倍额定对应值，避免离谱外推
IF rFrac > 1.15 THEN
    rFrac := 1.15;
END_IF

rFillPct := rFrac * rMaxFillPct;
IF rFillPct > 100.0 THEN
    rFillPct := 100.0;
END_IF

IF (rMillVolM3 > 0.0) AND (rBulkDensityT > 0.0) THEN
    rBallT := rMillVolM3 * (rFillPct / 100.0) * rBulkDensityT;
END_IF

rPowerUtilPct := rPowerKw / rRatedKw * 100.0;

// 只在装载稳定时下结论：矿浆浓度变化同样会改变功率，此时结论不可靠
IF bStable THEN
    bLowCharge := rFillPct < rLowPct;
    bHighCharge := rFillPct > rHighPct;
END_IF

FC_DL_MillBallChargeEstimate := rFillPct;

END_FUNCTION
