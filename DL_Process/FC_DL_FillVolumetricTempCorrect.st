(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FillVolumetricTempCorrect
 * 类型 (Type)           : FC（食品饮料：容积式灌装量的温度基准换算）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料灌装
 * 功能 (Function)       : 容积式灌装机计量的是"当前温度下的体积"，而标签标称的是
 *                         20 ℃ 基准体积。饮料（尤其含糖、含醇）体积膨胀系数在
 *                         2×10⁻⁴ ~ 7×10⁻⁴ /K 量级，品温从 6 ℃ 升到 25 ℃ 时，
 *                         一瓶 500 mL 的"实际装量"会差 2~6 mL，足以让净含量抽检
 *                         在负偏差侧踩线。本件按 V20 = Vt / (1 + β·(T−20)) 换算，
 *                         并给出折算偏差与是否超出允许品温窗，供灌装温度联锁使用。
 *                         注：分母形式而非乘 (1−β·ΔT)，避免大温差下把偏差放大。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 7718 预包装食品标签
 *                         （净含量以 20 ℃ 为基准）与液体体膨胀系数定义独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 输入体积与输出体积单位一致（mL 或 L 均可，只要不混用）；
 *                         rBeta 必须为正，非正时按 0 处理并在 bParamOk 置 FALSE。
 *                         bTempOutOfWindow 仅提示品温偏离，不代表装量不合格。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rVolMeas     : REAL ｜ 当前温度下的实测体积
// [IN   ] rTempC       : REAL ｜ 品温（℃）
// [IN   ] rBeta        : REAL ｜ 体膨胀系数（1/K）
// [IN   ] rTempLo      : REAL ｜ 允许品温下限（℃）
// [IN   ] rTempHi      : REAL ｜ 允许品温上限（℃）
// [IN   ] rTargetVol   : REAL ｜ 标称体积（同单位），0 表示不判偏差
// [IN   ] rTolPct      : REAL ｜ 允许偏差（%）
// [OUT  ] rVol20       : REAL ｜ 折算到 20 ℃ 的体积
// [OUT  ] rCorrVol     : REAL ｜ 折算修正量（V20 − Vt，可正可负）
// [OUT  ] rDevPct      : REAL ｜ 相对标称的偏差（%），无标称时为 0
// [OUT  ] bTempOutOfWindow : BOOL ｜ 品温超出允许窗
// [OUT  ] bVolOk       : BOOL ｜ 折算体积在公差内
// [OUT  ] bParamOk     : BOOL ｜ 参数合法（rBeta>0 且 rTolPct≥0）
// 调用示例 / usage:
//   rV20 := FC_DL_FillVolumetricTempCorrect(rVolMeas := rFillMl, rTempC := rProdTemp,
//       rBeta := 0.00042, rTempLo := 4.0, rTempHi := 25.0, rTargetVol := 500.0,
//       rTolPct := 1.0, rVol20 => rV20, rCorrVol => rCorr, rDevPct => rDev,
//       bTempOutOfWindow => bTw, bVolOk => bOk, bParamOk => bP);
// 扫描周期 / scan:   纯函数；每瓶灌装完成后调用一次（或按瓶流节拍调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 四则，CODESYS / TwinCAT 3 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_FillVolumetricTempCorrect : REAL
VAR_INPUT
    rVolMeas   : REAL;
    rTempC     : REAL;
    rBeta      : REAL := 0.00042;
    rTempLo    : REAL := 4.0;
    rTempHi    : REAL := 25.0;
    rTargetVol : REAL := 0.0;
    rTolPct    : REAL := 1.0;
END_VAR
VAR_OUTPUT
    rVol20           : REAL;
    rCorrVol         : REAL;
    rDevPct          : REAL;
    bTempOutOfWindow : BOOL;
    bVolOk           : BOOL;
    bParamOk         : BOOL;
END_VAR
VAR
    rB    : REAL;
    rDen  : REAL;
    rAbsD : REAL;
END_VAR

FC_DL_FillVolumetricTempCorrect := 0.0;
rVol20 := 0.0;
rCorrVol := 0.0;
rDevPct := 0.0;
bTempOutOfWindow := FALSE;
bVolOk := FALSE;
bParamOk := (rBeta > 0.0) AND (rTolPct >= 0.0);

IF NOT bParamOk THEN
    RETURN;
END_IF

// 体膨胀系数非法时按 0 处理，保证不因配置错误把体积算成负值
rB := rBeta;
IF rB < 0.0 THEN
    rB := 0.0;
END_IF

rDen := 1.0 + rB * (rTempC - 20.0);
IF rDen <= 0.0 THEN
    rDen := 1.0;
END_IF

rVol20 := rVolMeas / rDen;
rCorrVol := rVol20 - rVolMeas;

IF rTargetVol > 0.0 THEN
    rDevPct := (rVol20 - rTargetVol) / rTargetVol * 100.0;
    rAbsD := ABS(rDevPct);
    bVolOk := rAbsD <= rTolPct;
ELSE
    bVolOk := TRUE;
END_IF

bTempOutOfWindow := (rTempC < rTempLo) OR (rTempC > rTempHi);
FC_DL_FillVolumetricTempCorrect := rVol20;

END_FUNCTION
