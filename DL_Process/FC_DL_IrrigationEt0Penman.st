(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IrrigationEt0Penman
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业水肥灌溉
 * 功能 (Function)       : 按 FAO-56 Penman-Monteith 算参考作物蒸散 ET0（mm/d）。
 *                         这是灌溉决策的基准量：先算气象需求，再乘作物系数 Kc 才是
 *                         实际耗水。现场少算的不是公式而是两个细节：① 净辐射 Rn 与
 *                         土壤热通量 G 的差值，日尺度 G≈0 但小时尺度不可省；② 风速
 *                         必须归一化到 2 m 高，杯式风速计装在 3 m 杆上直接用会让 ET0
 *                         高估 10%~15%，一个生长季下来就是过量灌溉。本件把 Δ、γ、
 *                         分母都输出，便于与气象站读数对账。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 FAO Irrigation and Drainage
 *                         Paper 56 第 3 章式 6/13/8 独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : rn 为净辐射 MJ/(m2·d)，可为负（夜间）；rWindMps 为 2 m
 *                         高风速；分母趋零时置 bBad 并返回 0，不做除法保护性钳位
 *                         伪装成有效结果。ET0 上限按 25 mm/d 截断并置 bClipped。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTempC     : REAL ｜ 日均气温 ℃
// [IN   ] rRhPercent : REAL ｜ 平均相对湿度 %
// [IN   ] rnMj       : REAL ｜ 净辐射 MJ/(m2·d)
// [IN   ] rSoilG     : REAL ｜ 土壤热通量 MJ/(m2·d)（日尺度给 0）
// [IN   ] rWindMps   : REAL ｜ 2 m 高风速 m/s
// [OUT  ] rEt0Mm     : REAL ｜ 参考蒸散 mm/d
// [OUT  ] rDelta     : REAL ｜ 饱和水汽压曲线斜率 kPa/℃
// [OUT  ] rGamma     : REAL ｜ 湿度计常数 kPa/℃
// [OUT  ] rVpdKpa    : REAL ｜ 水汽压差 kPa
// [OUT  ] rDenom     : REAL ｜ 分母（排查用）
// [OUT  ] bClipped   : BOOL ｜ 结果被上限截断
// [OUT  ] bBad       : BOOL ｜ 参数非法或分母异常
// [RET  ] ET0 mm/d   : REAL
// 计算口径 / formula: ET0 = [0.408Δ(Rn-G) + γ·900/(T+273)·u2·(es-ea)] / [Δ+γ(1+0.34u2)]
//                     Δ = 4098·es/(T+237.3)^2；γ = 0.0665
// 调用示例 / usage: r := FC_DL_IrrigationEt0Penman(rTempC := 22.0, rRhPercent := 65.0,
//   rnMj := 14.5, rSoilG := 0.0, rWindMps := 2.0, rEt0Mm => rEt0, rDelta => rDl,
//   rGamma => rGm, rVpdKpa => rV, rDenom => rDn, bClipped => bCl, bBad => bBd);
// 扫描周期 / scan:  日尺度或小时尺度调用；纯代数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；EXPT/EXP 内建
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_IrrigationEt0Penman : REAL
VAR_INPUT
    rTempC     : REAL;
    rRhPercent : REAL;
    rnMj       : REAL;
    rSoilG     : REAL := 0.0;
    rWindMps   : REAL := 2.0;
END_VAR
VAR_OUTPUT
    rEt0Mm  : REAL;
    rDelta  : REAL;
    rGamma  : REAL;
    rVpdKpa : REAL;
    rDenom  : REAL;
    bClipped : BOOL;
    bBad    : BOOL;
END_VAR
VAR
    rEs     : REAL;
    rEa     : REAL;
    rNum    : REAL;
    rT273   : REAL;
END_VAR

FC_DL_IrrigationEt0Penman := 0.0;
rEt0Mm := 0.0;
rDelta := 0.0;
rGamma := 0.0;
rVpdKpa := 0.0;
rDenom := 0.0;
bClipped := FALSE;
bBad := FALSE;

IF (rRhPercent < 0.0) OR (rRhPercent > 100.0) OR (rTempC < -40.0) OR (rTempC > 60.0)
   OR (rWindMps < 0.0) OR (rWindMps > 30.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rT273 := rTempC + 273.0;   // 动力学项按 FAO-56 用 T+273（斜率项另用 T+237.3）
rEs := 0.6108 * EXP(17.27 * rTempC / (rTempC + 237.3));
rEa := rEs * rRhPercent / 100.0;
rVpdKpa := rEs - rEa;
IF rVpdKpa < 0.0 THEN
    rVpdKpa := 0.0;
END_IF;

rDelta := 4098.0 * rEs / ((rTempC + 237.3) * (rTempC + 237.3));
rGamma := 0.0665;

rNum := 0.408 * rDelta * (rnMj - rSoilG)
        + rGamma * 900.0 / rT273 * rWindMps * rVpdKpa;
rDenom := rDelta + rGamma * (1.0 + 0.34 * rWindMps);

IF rDenom <= 0.000001 THEN
    bBad := TRUE;
    RETURN;
END_IF;

rEt0Mm := rNum / rDenom;
IF rEt0Mm < 0.0 THEN
    rEt0Mm := 0.0;      // 净辐射为负的极夜条件，蒸散按 0 计
END_IF;
IF rEt0Mm > 25.0 THEN
    rEt0Mm := 25.0;
    bClipped := TRUE;
END_IF;

FC_DL_IrrigationEt0Penman := rEt0Mm;
END_FUNCTION
