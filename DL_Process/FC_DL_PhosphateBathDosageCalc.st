(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PhosphateBathDosageCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车涂装前处理
 * 功能 (Function)       : 磷化槽的游离酸/总酸比与补加量核算。磷化膜质量取决于两个
 *                         酸度的比值而不是绝对值：游离酸（FA）低则成膜慢、膜薄发花，
 *                         FA 高则腐蚀基材、膜疏松。总酸（TA）反映槽液浓度，随处理
 *                         面积消耗。现场三条守则写进公式：① 补加按"消耗量×处理面积"
 *                         算总酸补充，不按时间补；② FA 单独用中和剂调，与 TA 补加
 *                         分开加，一次加两种药会互相抵消；③ 温度低于下限时补加是
 *                         浪费（反应几乎停止），必须先升温。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据锌系磷化槽 FA/TA 点数滴定与
 *                         按处理面积补加药剂（点·m² 折算）的通行工艺独立实现；未复制源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 酸度以"点"（滴定毫升数）计；槽容 m³，药剂浓度 g/L。
 *                         bTooCold 时不给补加量（返回 0），避免低温无效加药。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rFaPoint     : REAL ｜ 游离酸点数
// [IN   ] rTaPoint     : REAL ｜ 总酸点数
// [IN   ] rFaTarget    : REAL ｜ 游离酸目标点
// [IN   ] rTaTarget    : REAL ｜ 总酸目标点
// [IN   ] rBathM3      : REAL ｜ 槽液容积 m³
// [IN   ] rAreaM2      : REAL ｜ 本周期处理面积 m²
// [IN   ] rTaPerM2     : REAL ｜ 每 m² 总酸消耗（点·m³/m² 折算系数）
// [IN   ] rTempC       : REAL ｜ 槽温 ℃
// [IN   ] rTempMinC    : REAL ｜ 工艺温度下限 ℃
// [IN   ] rConcGL      : REAL ｜ 补加药剂浓度 g/L
// [OUT  ] rFaTaRatio   : REAL ｜ 游离酸/总酸比
// [OUT  ] rTaDoseKg    : REAL ｜ 总酸补加量 kg
// [OUT  ] rNeutralKg   : REAL ｜ 中和剂（降 FA）用量 kg
// [OUT  ] rAccelKg     : REAL ｜ 促进剂用量 kg
// [OUT  ] bFaHigh      : BOOL ｜ FA 偏高需中和
// [OUT  ] bFaLow       : BOOL ｜ FA 偏低需补酸
// [OUT  ] bRatioWarn   : BOOL ｜ FA/TA 比越窗（0.06~0.12）
// [OUT  ] bTooCold     : BOOL ｜ 温度不足，暂不补加
// [OUT  ] bBad         : BOOL ｜ 参数非法
// [RET  ] 总酸补加 kg  : REAL
// 计算口径 / formula: ratio = FA/TA；TA 补加 = (TAt-TAa)*槽容*浓度/1000
//                     FA 中和 = (FAa-FAt)*槽容*中和当量/1000
// 调用示例 / usage: r := FC_DL_PhosphateBathDosageCalc(rFaPoint := 0.9, rTaPoint := 22.0,
//   rFaTarget := 0.7, rTaTarget := 24.0, rBathM3 := 30.0, rAreaM2 := 850.0,
//   rTaPerM2 := 0.0004, rTempC := 48.0, rTempMinC := 45.0, rConcGL := 180.0,
//   rFaTaRatio => rRt, rTaDoseKg => rTa, rNeutralKg => rNu, rAccelKg => rAc,
//   bFaHigh => bFh, bFaLow => bFl, bRatioWarn => bRw, bTooCold => bTc, bBad => bBd);
// 扫描周期 / scan:  每班或每 2 h 一次；FC 无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 运算
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PhosphateBathDosageCalc : REAL
VAR_INPUT
    rFaPoint   : REAL;
    rTaPoint   : REAL;
    rFaTarget  : REAL := 0.7;
    rTaTarget  : REAL := 24.0;
    rBathM3    : REAL := 30.0;
    rAreaM2    : REAL := 0.0;
    rTaPerM2   : REAL := 0.0004;
    rTempC     : REAL := 50.0;
    rTempMinC  : REAL := 45.0;
    rConcGL    : REAL := 180.0;
END_VAR
VAR_OUTPUT
    rFaTaRatio : REAL;
    rTaDoseKg  : REAL;
    rNeutralKg : REAL;
    rAccelKg   : REAL;
    bFaHigh    : BOOL;
    bFaLow     : BOOL;
    bRatioWarn : BOOL;
    bTooCold   : BOOL;
    bBad       : BOOL;
END_VAR
VAR
    rTaNeed : REAL;
    rAreaDeficit : REAL;
END_VAR

FC_DL_PhosphateBathDosageCalc := 0.0;
rFaTaRatio := 0.0;
rTaDoseKg := 0.0;
rNeutralKg := 0.0;
rAccelKg := 0.0;
bFaHigh := FALSE;
bFaLow := FALSE;
bRatioWarn := FALSE;
bTooCold := FALSE;
bBad := FALSE;

IF (rTaPoint <= 0.0) OR (rFaPoint < 0.0) OR (rBathM3 <= 0.0) OR (rConcGL <= 0.0)
   OR (rFaTarget <= 0.0) OR (rTaTarget <= 0.0) OR (rAreaM2 < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rFaTaRatio := rFaPoint / rTaPoint;
bRatioWarn := (rFaTaRatio < 0.06) OR (rFaTaRatio > 0.12);

IF rTempC < rTempMinC THEN
    bTooCold := TRUE;      // 低温加药几乎不反应，只白耗药剂
    FC_DL_PhosphateBathDosageCalc := 0.0;
    RETURN;
END_IF;

// 总酸补加：既补本周期处理面积消耗，也补与目标的差值（取大者，避免重复计）
rAreaDeficit := rAreaM2 * rTaPerM2;
rTaNeed := rTaTarget - rTaPoint;
IF rTaNeed < rAreaDeficit THEN
    rTaNeed := rAreaDeficit;
END_IF;
IF rTaNeed > 0.0 THEN
    rTaDoseKg := rTaNeed * rBathM3 * rConcGL / 1000.0;
END_IF;

// 游离酸单独调
IF rFaPoint > rFaTarget + 0.05 THEN
    bFaHigh := TRUE;
    rNeutralKg := (rFaPoint - rFaTarget) * rBathM3 * 12.0 / 1000.0;
ELSIF rFaPoint < rFaTarget - 0.05 THEN
    bFaLow := TRUE;
END_IF;

// 促进剂按处理面积补（与酸度无关，按 m² 消耗）
IF rAreaM2 > 0.0 THEN
    rAccelKg := rAreaM2 * 0.0012;
END_IF;

FC_DL_PhosphateBathDosageCalc := rTaDoseKg;
END_FUNCTION
