(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Co2EnrichmentDose
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业温室
 * 功能 (Function)       : CO2 施放量核算。温室补碳的成本几乎全在"漏气"上：把浓度从
 *                         400 提到 800 ppm，真正被作物吸收的不足三成，其余随换气排出。
 *                         所以用量必须是"提升需求 + 维持需求"两段：提升段按温室体积算
 *                         一次性注入，维持段按换气次数×体积×浓度差算持续流量。三个
 *                         陷阱：① 换气开着时补碳等于往窗外吹钱，必须先判通风窗开度；
 *                         ② 夏季高温高光时作物气孔关闭，补碳无效；③ 浓度超过 1200 ppm
 *                         对人有害，必须硬上限并联锁。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据温室 CO2 质量平衡（注入-换气-
 *                         光合）与农业安全浓度限值独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 浓度 ppm、体积 m3、换气次数 次/h、流量 m3/h；CO2 密度按
 *                         1.96 kg/m3 折算质量。超 1200 ppm 置 bTooHigh 并给 0 流量。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rPpmActual  : REAL ｜ 当前浓度 ppm
// [IN   ] rPpmTarget  : REAL ｜ 目标浓度 ppm
// [IN   ] rPpmOutside : REAL ｜ 外界本底 ppm（一般 420）
// [IN   ] rVolumeM3   : REAL ｜ 温室体积 m3
// [IN   ] rAirChangeH : REAL ｜ 换气次数 次/h
// [IN   ] rVentOpenPct: REAL ｜ 通风窗开度 %
// [IN   ] rLeafActive : REAL ｜ 光合活跃度 0..1（气孔状态，上层由温光估算）
// [OUT  ] rBoostM3    : REAL ｜ 提升段一次注入量 m3
// [OUT  ] rMaintM3h   : REAL ｜ 维持段流量 m3/h
// [OUT  ] rLossM3h    : REAL ｜ 换气损失 m3/h
// [OUT  ] rMassKgH    : REAL ｜ 维持段质量流量 kg/h
// [OUT  ] bVentBlock  : BOOL ｜ 通风过大，禁止补碳
// [OUT  ] bTooHigh    : BOOL ｜ 已超安全上限
// [OUT  ] bBad        : BOOL ｜ 参数非法
// [RET  ] 维持流量 m3/h: REAL
// 计算口径 / formula: boost = V*(Ct-Ca)/1e6；loss = 换气*V*(Ct-Co)/1e6；m = 1.96*m3
// 调用示例 / usage: r := FC_DL_Co2EnrichmentDose(rPpmActual := 420.0, rPpmTarget := 800.0,
//   rPpmOutside := 420.0, rVolumeM3 := 2400.0, rAirChangeH := 0.5, rVentOpenPct := 10.0,
//   rLeafActive := 0.9, rBoostM3 => rB, rMaintM3h => rM, rLossM3h => rL, rMassKgH => rKg,
//   bVentBlock => bVb, bTooHigh => bTh, bBad => bBd);
// 扫描周期 / scan:  30 s 级调用；FC 无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 运算
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Co2EnrichmentDose : REAL
VAR_INPUT
    rPpmActual   : REAL;
    rPpmTarget   : REAL;
    rPpmOutside  : REAL := 420.0;
    rVolumeM3    : REAL;
    rAirChangeH  : REAL := 0.5;
    rVentOpenPct : REAL := 0.0;
    rLeafActive  : REAL := 1.0;
END_VAR
VAR_OUTPUT
    rBoostM3  : REAL;
    rMaintM3h : REAL;
    rLossM3h  : REAL;
    rMassKgH  : REAL;
    bVentBlock : BOOL;
    bTooHigh   : BOOL;
    bBad       : BOOL;
END_VAR
VAR
    rDelta : REAL;
END_VAR

FC_DL_Co2EnrichmentDose := 0.0;
rBoostM3 := 0.0;
rMaintM3h := 0.0;
rLossM3h := 0.0;
rMassKgH := 0.0;
bVentBlock := FALSE;
bTooHigh := FALSE;
bBad := FALSE;

IF (rPpmActual < 200.0) OR (rPpmActual > 5000.0) OR (rPpmTarget < 300.0)
   OR (rVolumeM3 <= 0.0) OR (rAirChangeH < 0.0) OR (rVentOpenPct < 0.0)
   OR (rVentOpenPct > 100.0) OR (rLeafActive < 0.0) OR (rLeafActive > 1.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 安全上限优先于一切
IF rPpmActual >= 1200.0 THEN
    bTooHigh := TRUE;
    RETURN;
END_IF;

// 通风窗开度 > 25% 时补碳无效（换气次数会随开度上升，这里用开度做保守门限）
IF rVentOpenPct > 25.0 THEN
    bVentBlock := TRUE;
    rBoostM3 := 0.0;
    rMaintM3h := 0.0;
    RETURN;
END_IF;

rDelta := rPpmTarget - rPpmActual;
IF rDelta < 0.0 THEN
    rDelta := 0.0;   // 已高于目标：不补，也不排（排碳靠换气）
END_IF;

rBoostM3 := rVolumeM3 * rDelta / 1000000.0;

// 维持段：抵消换气把浓度拉到外界本底的通量，再乘光合活跃度
rLossM3h := rAirChangeH * rVolumeM3 * (rPpmTarget - rPpmOutside) / 1000000.0;
IF rLossM3h < 0.0 THEN
    rLossM3h := 0.0;
END_IF;
rMaintM3h := rLossM3h * rLeafActive;

rMassKgH := rMaintM3h * 1.96;

FC_DL_Co2EnrichmentDose := rMaintM3h;
END_FUNCTION
