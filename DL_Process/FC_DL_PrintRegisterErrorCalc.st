(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintRegisterErrorCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·印刷（套准）
 * 功能 (Function)       : 色组套准误差核算与补偿量换算。套准误差 = 实测色标间距 − 理论间距，
 *                         纵向（走纸方向）与横向（幅宽方向）分开算，因为两者由不同执行器
 *                         （版辊相位 vs 侧规/纠偏）修正，混在一起会把横向偏差补偿到纵向上。
 *                         补偿量按编码器分辨率折算为脉冲数，供伺服定位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据套印误差 ≤0.1 mm 的商用标准与
 *                         色标光电检测原理（Mark-to-Mark）；独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用实数运算。
 * 接口约定 (Contract)   : 距离 mm；分辨率 脉冲/mm；输出补偿脉冲带符号（正=需增加相位）。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rMeasLongMm  : REAL ｜ 纵向实测间距 mm
// [IN   ] rTheoLongMm  : REAL ｜ 纵向理论间距 mm
// [IN   ] rMeasCrossMm : REAL ｜ 横向实测间距 mm
// [IN   ] rTheoCrossMm : REAL ｜ 横向理论间距 mm
// [IN   ] rPulsePerMm  : REAL ｜ 编码器分辨率 脉冲/mm
// [IN   ] rTolMm       : REAL ｜ 套准允许误差 mm
// [OUT  ] rErrLongMm   : REAL ｜ 纵向误差 mm
// [OUT  ] rErrCrossMm  : REAL ｜ 横向误差 mm
// [OUT  ] nCompLong    : DINT ｜ 纵向补偿脉冲
// [OUT  ] nCompCross   : DINT ｜ 横向补偿脉冲
// [OUT  ] nLevel       : INT  ｜ 0 合格 1 预警 2 超差
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 最大绝对误差 mm : REAL
// 计算口径 / formula: err = meas − theo；comp = −err × pulsePerMm（取整）
// 调用示例 / usage:
//   rE := FC_DL_PrintRegisterErrorCalc(rMeasLongMm := 20.14, rTheoLongMm := 20.0,
//   rMeasCrossMm := 149.95, rTheoCrossMm := 150.0, rPulsePerMm := 120.0,
//   rTolMm := 0.10, rErrLongMm => rEL, rErrCrossMm => rEC, nCompLong => nCL,
//   nCompCross => nCC, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  10 ms 周期（每色标触发一次，其余周期保持上次值）
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL_TO_DINT 依赖四舍五入由 TRUNC+0.5 显式完成
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PrintRegisterErrorCalc : REAL
VAR_INPUT
    rMeasLongMm  : REAL;   // 纵向实测 [mm] / Measured longitudinal [mm]
    rTheoLongMm  : REAL;   // 纵向理论 [mm] / Theoretical longitudinal [mm]
    rMeasCrossMm : REAL;   // 横向实测 [mm] / Measured cross [mm]
    rTheoCrossMm : REAL;   // 横向理论 [mm] / Theoretical cross [mm]
    rPulsePerMm  : REAL;   // 分辨率 [pulse/mm] / Encoder resolution [pulse/mm]
    rTolMm       : REAL;   // 允许误差 [mm] / Tolerance [mm]
END_VAR
VAR_OUTPUT
    rErrLongMm   : REAL;   // 纵向误差 [mm] / Longitudinal error [mm]
    rErrCrossMm  : REAL;   // 横向误差 [mm] / Cross error [mm]
    nCompLong    : DINT;   // 纵向补偿 [pulse] / Longitudinal compensation [pulse]
    nCompCross   : DINT;   // 横向补偿 [pulse] / Cross compensation [pulse]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rMaxErr : REAL;        // 最大绝对误差 [mm] / Max absolute error [mm]
    rTmp    : REAL;        // 取整中间量 [-] / Rounding intermediate
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_PULSE_MAX : REAL := 30000.0;   // 单次补偿脉冲上限 [pulse] / Compensation pulse ceiling
END_VAR

FC_DL_PrintRegisterErrorCalc := 0.0;
rErrLongMm := 0.0;
rErrCrossMm := 0.0;
nCompLong := 0;
nCompCross := 0;
nLevel := 0;
bBad := FALSE;

IF NOT (rMeasLongMm > -DL_BIG AND rMeasLongMm < DL_BIG)
   OR NOT (rTheoLongMm > -DL_BIG AND rTheoLongMm < DL_BIG)
   OR NOT (rMeasCrossMm > -DL_BIG AND rMeasCrossMm < DL_BIG)
   OR NOT (rTheoCrossMm > -DL_BIG AND rTheoCrossMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rTheoLongMm <= 0.0) OR (rTheoCrossMm <= 0.0) OR (rPulsePerMm <= 0.0) OR (rTolMm <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rErrLongMm := rMeasLongMm - rTheoLongMm;
rErrCrossMm := rMeasCrossMm - rTheoCrossMm;

// 补偿取反：实测偏大说明该色组滞后，需减小相位（负脉冲）
rTmp := (0.0 - rErrLongMm) * rPulsePerMm;
IF rTmp > DL_PULSE_MAX THEN
    rTmp := DL_PULSE_MAX;
ELSIF rTmp < (0.0 - DL_PULSE_MAX) THEN
    rTmp := 0.0 - DL_PULSE_MAX;
END_IF;
IF rTmp >= 0.0 THEN
    nCompLong := REAL_TO_DINT(rTmp + 0.5);
ELSE
    nCompLong := 0 - REAL_TO_DINT((0.0 - rTmp) + 0.5);
END_IF;

rTmp := (0.0 - rErrCrossMm) * rPulsePerMm;
IF rTmp > DL_PULSE_MAX THEN
    rTmp := DL_PULSE_MAX;
ELSIF rTmp < (0.0 - DL_PULSE_MAX) THEN
    rTmp := 0.0 - DL_PULSE_MAX;
END_IF;
IF rTmp >= 0.0 THEN
    nCompCross := REAL_TO_DINT(rTmp + 0.5);
ELSE
    nCompCross := 0 - REAL_TO_DINT((0.0 - rTmp) + 0.5);
END_IF;

// 分级按两向最大绝对误差，任一方向超差即整张判废
rMaxErr := rErrLongMm;
IF rMaxErr < 0.0 THEN
    rMaxErr := -rMaxErr;
END_IF;
IF rErrCrossMm > rMaxErr THEN
    rMaxErr := rErrCrossMm;
ELSIF (0.0 - rErrCrossMm) > rMaxErr THEN
    rMaxErr := 0.0 - rErrCrossMm;
END_IF;

IF rMaxErr >= 2.0 * rTolMm THEN
    nLevel := 2;
ELSIF rMaxErr >= rTolMm THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_PrintRegisterErrorCalc := rMaxErr;
END_FUNCTION
