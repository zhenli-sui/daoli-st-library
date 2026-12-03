(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintDryerSolventBalance
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·印刷（干燥与残留溶剂）
 * 功能 (Function)       : 干燥器溶剂平衡与残留溶剂率。进入干燥箱的溶剂 = 油墨带入量，
 *                         排出 = 排风带走量，差额即残留在墨膜中的量。残留率 = 残留/带入，
 *                         是食品包装软包装的强制限值（GB/T 10004 溶剂残留 ≤5 mg/m²）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 10004 溶剂残留总量限值
 *                         （≤5 mg/m²）与干燥箱溶剂质量平衡；独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用实数运算。
 * 接口约定 (Contract)   : 面密度 mg/m²；风量 m³/h；浓度 g/m³；输出残留 mg/m² 与残留率 %。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rInkSolventGsm : REAL ｜ 油墨带入溶剂 mg/m²
// [IN   ] rExhaustM3h    : REAL ｜ 排风量 m³/h
// [IN   ] rExhaustConcGm3: REAL ｜ 排风溶剂浓度 g/m³
// [IN   ] rSpeedMpm      : REAL ｜ 车速 m/min
// [IN   ] rWidthM        : REAL ｜ 幅宽 m
// [IN   ] rLimitMgm2     : REAL ｜ 残留限值 mg/m²
// [OUT  ] rEvapGsm       : REAL ｜ 已蒸发量 mg/m²
// [OUT  ] rResidualGsm   : REAL ｜ 残留量 mg/m²
// [OUT  ] rResidualPct   : REAL ｜ 残留率 %
// [OUT  ] nLevel         : INT  ｜ 0 合格 1 接近限值 2 超限
// [OUT  ] bBad           : BOOL ｜ 入参非法
// [RET  ] 残留 mg/m²     : REAL
// 计算口径 / formula: evap = Q·C/ (v·W·60) ×1000（g/h → mg/m²）；res = in − evap
// 调用示例 / usage:
//   rR := FC_DL_PrintDryerSolventBalance(rInkSolventGsm := 800.0, rExhaustM3h := 6000.0,
//   rExhaustConcGm3 := 0.09, rSpeedMpm := 120.0, rWidthM := 1.3, rLimitMgm2 := 5.0,
//   rEvapGsm => rE, rResidualGsm => rR, rResidualPct => rP, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  1 s 周期；按当前工况瞬时核算
// 运行环境 / env:   IEC 61131-3 标准 ST；面积产能分母已做正定与零闸
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PrintDryerSolventBalance : REAL
VAR_INPUT
    rInkSolventGsm  : REAL;   // 带入溶剂 [mg/m2] / Solvent input [mg/m2]
    rExhaustM3h     : REAL;   // 排风量 [m3/h] / Exhaust flow [m3/h]
    rExhaustConcGm3 : REAL;   // 排风浓度 [g/m3] / Exhaust concentration [g/m3]
    rSpeedMpm       : REAL;   // 车速 [m/min] / Line speed [m/min]
    rWidthM         : REAL;   // 幅宽 [m] / Web width [m]
    rLimitMgm2      : REAL;   // 残留限值 [mg/m2] / Residual limit [mg/m2]
END_VAR
VAR_OUTPUT
    rEvapGsm      : REAL;   // 蒸发量 [mg/m2] / Evaporated [mg/m2]
    rResidualGsm  : REAL;   // 残留量 [mg/m2] / Residual [mg/m2]
    rResidualPct  : REAL;   // 残留率 [%] / Residual ratio [%]
    nLevel        : INT;    // 等级 / Level
    bBad          : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rAreaM2h : REAL;        // 每小时产量面积 [m2/h] / Area throughput [m2/h]
    rEvapGh  : REAL;        // 每小时蒸发 [g/h] / Evaporation [g/h]
END_VAR
VAR CONSTANT
    DL_EPS : REAL := 1.0E-9;   // 分母零闸 [-] / Division-zero gate
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
END_VAR

FC_DL_PrintDryerSolventBalance := 0.0;
rEvapGsm := 0.0;
rResidualGsm := 0.0;
rResidualPct := 0.0;
nLevel := 0;
bBad := FALSE;

IF NOT (rInkSolventGsm > -DL_BIG AND rInkSolventGsm < DL_BIG)
   OR NOT (rExhaustM3h > -DL_BIG AND rExhaustM3h < DL_BIG)
   OR NOT (rExhaustConcGm3 > -DL_BIG AND rExhaustConcGm3 < DL_BIG)
   OR NOT (rSpeedMpm > -DL_BIG AND rSpeedMpm < DL_BIG)
   OR NOT (rWidthM > -DL_BIG AND rWidthM < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF (rInkSolventGsm <= 0.0) OR (rSpeedMpm <= DL_EPS) OR (rWidthM <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rExhaustM3h < 0.0) OR (rExhaustConcGm3 < 0.0) OR (rLimitMgm2 <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 每小时处理的面积：v(m/min)·W(m)·60 = m²/h
rAreaM2h := rSpeedMpm * rWidthM * 60.0;
IF rAreaM2h <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;

rEvapGh := rExhaustM3h * rExhaustConcGm3;        // m³/h × g/m³ = g/h
rEvapGsm := rEvapGh / rAreaM2h * 1000.0;         // g/h ÷ m²/h × 1000 = mg/m²

rResidualGsm := rInkSolventGsm - rEvapGsm;
// 蒸发量大于带入量说明排风浓度测点含其他来源（清洗溶剂），残留按 0 记并置报警
IF rResidualGsm < 0.0 THEN
    rResidualGsm := 0.0;
    nLevel := 2;
END_IF;

rResidualPct := rResidualGsm / rInkSolventGsm * 100.0;

IF nLevel < 2 THEN
    IF rResidualGsm >= rLimitMgm2 THEN
        nLevel := 2;
    ELSIF rResidualGsm >= 0.8 * rLimitMgm2 THEN
        nLevel := 1;
    ELSE
        nLevel := 0;
    END_IF;
END_IF;

FC_DL_PrintDryerSolventBalance := rResidualGsm;
END_FUNCTION
