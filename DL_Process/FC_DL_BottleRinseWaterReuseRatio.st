(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BottleRinseWaterReuseRatio
 * 类型 (Type)           : FC（食品饮料：冲瓶水回用率与补水核算）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料灌装
 * 功能 (Function)       : 冲瓶水是灌装线最容易被忽视的水耗点：末道冲瓶水水质远高于
 *                         前道需求，直接排掉很浪费。本件按"回用量 / 总用量"算回用率、
 *                         折出单瓶水耗，并给出与全新鲜水基准相比的节水量。同时设
 *                         回用率上限：回用率越高，微生物与有机物累积风险越大，
 *                         超过上限必须补新鲜水稀释（不是限制回用，而是要求配套
 *                         的 COD/菌落监测合格才允许继续提高）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据饮料行业冲瓶水梯级回用
 *                         （末道水回用于前道）通行做法与单瓶水耗统计口径独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 流量单位 L/h；瓶速 瓶/h。rReuseLph 不得大于总用量，
 *                         超出时按总用量截断并置 bParamSuspect（多为流量计接反）。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rReuseLph   : REAL ｜ 回用水流量（L/h）
// [IN   ] rFreshLph   : REAL ｜ 新鲜水补水量（L/h）
// [IN   ] rMaxRatioPct : REAL｜ 允许最大回用率（%，超限需稀释）
// [IN   ] rBottleRate : REAL ｜ 瓶速（瓶/h）
// [OUT  ] rRatioPct   : REAL ｜ 回用率（%）
// [OUT  ] rTotalLph   : REAL ｜ 总用水（L/h）
// [OUT  ] rPerBottleMl : REAL｜ 单瓶水耗（mL/瓶）
// [OUT  ] rSavingPct  : REAL ｜ 相对全新鲜水基准的节水率（%）
// [OUT  ] rDiluteLph  : REAL ｜ 为把回用率降到上限所需的最小新鲜水（L/h）
// [OUT  ] bOverLimit  : BOOL ｜ 回用率超上限
// [OUT  ] bParamSuspect : BOOL｜ 参数可疑（回用量大于总量）
// 调用示例 / usage:
//   rRatio := FC_DL_BottleRinseWaterReuseRatio(rReuseLph := rReuse,
//       rFreshLph := rFresh, rMaxRatioPct := 70.0, rBottleRate := 24000.0,
//       rRatioPct => rR, rTotalLph => rT, rPerBottleMl => rMl,
//       rSavingPct => rSv, rDiluteLph => rDil, bOverLimit => bOL,
//       bParamSuspect => bPS);
// 扫描周期 / scan:   纯函数；每班统计或按 1 min 滑窗汇总后调用
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 四则，CODESYS / TwinCAT 3 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_BottleRinseWaterReuseRatio : REAL
VAR_INPUT
    rReuseLph    : REAL;
    rFreshLph    : REAL;
    rMaxRatioPct : REAL := 70.0;
    rBottleRate  : REAL := 0.0;
END_VAR
VAR_OUTPUT
    rRatioPct     : REAL;
    rTotalLph     : REAL;
    rPerBottleMl  : REAL;
    rSavingPct    : REAL;
    rDiluteLph    : REAL;
    bOverLimit    : BOOL;
    bParamSuspect : BOOL;
END_VAR
VAR
    rReuse : REAL;
    rFresh : REAL;
    rMax   : REAL;
END_VAR

FC_DL_BottleRinseWaterReuseRatio := 0.0;
rRatioPct := 0.0;
rTotalLph := 0.0;
rPerBottleMl := 0.0;
rSavingPct := 0.0;
rDiluteLph := 0.0;
bOverLimit := FALSE;
bParamSuspect := FALSE;

rReuse := rReuseLph;
rFresh := rFreshLph;
IF rReuse < 0.0 THEN
    rReuse := 0.0;
END_IF
IF rFresh < 0.0 THEN
    rFresh := 0.0;
END_IF

rTotalLph := rReuse + rFresh;
IF rTotalLph <= 0.0 THEN
    RETURN;
END_IF

// 回用量大于总用量只能是流量计接线/量程问题，按上限截断后如实标记
IF rReuse > rTotalLph THEN
    bParamSuspect := TRUE;
    rReuse := rTotalLph;
END_IF

rRatioPct := rReuse / rTotalLph * 100.0;
rSavingPct := rRatioPct;                       // 基准：全部用新鲜水

IF rBottleRate > 0.0 THEN
    rPerBottleMl := rTotalLph * 1000.0 / rBottleRate;
END_IF

rMax := rMaxRatioPct;
IF rMax < 0.0 THEN
    rMax := 0.0;
ELSIF rMax > 100.0 THEN
    rMax := 100.0;
END_IF
bOverLimit := rRatioPct > rMax;

// 把回用率降到上限所需的总水量：reuse/(reuse+fresh') <= max/100
IF bOverLimit AND rMax < 100.0 THEN
    rDiluteLph := rReuse * 100.0 / rMax - rTotalLph;
    IF rDiluteLph < 0.0 THEN
        rDiluteLph := 0.0;
    END_IF
END_IF

FC_DL_BottleRinseWaterReuseRatio := rRatioPct;

END_FUNCTION
