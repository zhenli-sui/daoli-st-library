(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdChainRefrigerantCharge
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·冷链与冷库
 * 功能 (Function)       :
 *   系统冷媒充注量核算：液体管段按满液体积×液态密度计，蒸发器按容积×充液率×
 *      两相平均密度计，两项相加。用途有两个——大修后按此值复核实际加注量（加多了
 *      会抬高冷凝压力、加少了过热度失控），以及作为泄漏率年化百分比的分母。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook Refrigeration（冷库负荷与门洞渗透）、GB 50072 冷库设计规范、IARW 冷库运营指南、ISO 22005 食品链追溯、IEC 60068-2-38 温湿循环（温度完整性）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入液管容积与密度、蒸发器容积与充液率与两相密度；输出两项质量与总充注量
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fLiqVolL       : REAL                     ｜ 液管容积 L
// [IN  ] fLiqDensityKgL : REAL                     ｜ 液态密度 kg/L
// [IN  ] fEvapVolL      : REAL                     ｜ 蒸发器容积 L
// [IN  ] fFillRatio     : REAL                     ｜ 充液率 0..1
// [IN  ] fEvapDensityKgL : REAL                     ｜ 两相密度 kg/L
// [OUT ] fLiqKg         : REAL                     ｜ 液管段质量 kg
// [OUT ] fEvapKg        : REAL                     ｜ 蒸发器段质量 kg
// [OUT ] fChargeKg      : REAL                     ｜ 总充注 kg
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fA             : REAL                     ｜ 液管项
// [LOC ] fB             : REAL                     ｜ 蒸发器项
// 计算口径 / formula:
//   充注 = 液管 L×ρ液 + 蒸发器 L×充液率×ρ两相
// 调用示例 / usage:
//   r := FC_DL_ColdChainRefrigerantCharge(fLiqVolL := 40.0, fLiqDensityKgL := 1.2, fEvapVolL := 120.0,
//                fFillRatio := 0.25, fEvapDensityKgL := 0.05, fLiqKg => 48.0,
//                fEvapKg => 1.5, fChargeKg => 49.5, bOk => TRUE);
//   // 液管 48 kg + 蒸发器 1.5 kg = 49.5 kg → fLiqKg=48.0；fEvapKg=1.5；fChargeKg=49.5；bOk=TRUE
// 扫描周期 / scan:  系统设计或大修加注时调用，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ColdChainRefrigerantCharge : BOOL
VAR_INPUT
    fLiqVolL       : REAL                      ;  // 液管容积 L / Liquid volume
    fLiqDensityKgL : REAL                      ;  // 液态密度 kg/L / Liquid density
    fEvapVolL      : REAL                      ;  // 蒸发器容积 L / Evaporator volume
    fFillRatio     : REAL                      ;  // 充液率 0..1 / Fill ratio
    fEvapDensityKgL: REAL                      ;  // 两相密度 kg/L / Two-phase density
END_VAR
VAR_OUTPUT
    fLiqKg         : REAL                      ;  // 液管段质量 kg / Liquid kg
    fEvapKg        : REAL                      ;  // 蒸发器段质量 kg / Evaporator kg
    fChargeKg      : REAL                      ;  // 总充注 kg / Charge
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fA             : REAL                      ;  // 液管项 / Term A
    fB             : REAL                      ;  // 蒸发器项 / Term B
END_VAR
VAR CONSTANT
    DL_CC_RHO_MAX             : REAL     := 2.0              ;  // 密度上限 kg/L / Density cap
    DL_CC_CHARGE_MAX          : REAL     := 5000.0           ;  // 充注量上限 kg / Charge cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_ColdChainRefrigerantCharge := FALSE;
fLiqKg := 0.0; fEvapKg := 0.0; fChargeKg := 0.0; bOk := FALSE;

(* 段 1：域闸 *)
IF fLiqVolL < 0.0 THEN RETURN; END_IF;
IF fEvapVolL < 0.0 THEN RETURN; END_IF;
IF (fLiqDensityKgL <= 0.0) OR (fLiqDensityKgL > DL_CC_RHO_MAX) THEN RETURN; END_IF;
IF (fEvapDensityKgL <= 0.0) OR (fEvapDensityKgL > DL_CC_RHO_MAX) THEN RETURN; END_IF;
IF (fFillRatio < 0.0) OR (fFillRatio > 1.0) THEN RETURN; END_IF;
IF (fLiqVolL + fEvapVolL) <= 0.0 THEN RETURN; END_IF;

(* 段 2：两项质量 *)
fA := fLiqVolL * fLiqDensityKgL;
fB := fEvapVolL * fFillRatio * fEvapDensityKgL;
fLiqKg := fA;
fEvapKg := fB;

(* 段 3：合计（上限保护，防参数错导致天量充注） *)
fChargeKg := fA + fB;
IF fChargeKg > DL_CC_CHARGE_MAX THEN RETURN; END_IF;

bOk := TRUE;
FC_DL_ColdChainRefrigerantCharge := bOk;
END_FUNCTION
