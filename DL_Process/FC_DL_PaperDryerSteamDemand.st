(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperDryerSteamDemand
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（干燥蒸汽）
 * 功能 (Function)       : 干燥部蒸发水量与蒸汽需求核算。以绝干产量与进出干燥部干度
 *                         做质量平衡求蒸发水量，再按汽水比折算蒸汽流量与热负荷。
 *                         干度倒挂（出口比入口湿）是仪表错，必须拒绝而不是给负数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《制浆造纸手册》第五册干燥章
 *                         质量平衡与 TAPPI TIP 0404-30 干燥能耗口径（1.2~1.5 kg 蒸汽
 *                         /kg 水）；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 产量 t/h 绝干，干度百分数（开区间）；蒸汽 kg/h，热负荷 kW。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rProdTph    : REAL ｜ 绝干产量 t/h
// [IN   ] rInDryPct   : REAL ｜ 进干燥部干度 %
// [IN   ] rOutDryPct  : REAL ｜ 出干燥部干度 %
// [IN   ] rSteamRatio : REAL ｜ 汽水比 kg 蒸汽/kg 水（典型 1.2~1.5）
// [IN   ] rLatentKjKg : REAL ｜ 有效汽化潜热 kJ/kg（含不凝气修正，典型 2250）
// [OUT  ] rEvapKgH    : REAL ｜ 蒸发水量 kg/h
// [OUT  ] rSteamKgH   : REAL ｜ 蒸汽需求 kg/h
// [OUT  ] rHeatKw     : REAL ｜ 热负荷 kW
// [OUT  ] nLevel      : INT  ｜ 0 正常 1 汽水比偏高 2 严重偏高
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] 蒸汽       : REAL ｜ t/h，非法时返回 -1.0
// 计算口径 / formula: 蒸发=D·(100/出干度 − 100/进干度) [kg/h]；
//                     蒸汽=蒸发·汽水比；热负荷=蒸发·潜热/3600 [kW]
// 调用示例 / usage:
//   rS := FC_DL_PaperDryerSteamDemand(rProdTph := 18.5, rInDryPct := 42.0,
//           rOutDryPct := 92.0, rSteamRatio := 1.35, rLatentKjKg := 2250.0,
//           rEvapKgH => rEv, rSteamKgH => rSt, rHeatKw => rQ, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  1 s 周期（随产量与干度刷新）
// 运行环境 / env:   IEC 61131-3 标准 ST；质量平衡按绝干基，水分按液态水计
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperDryerSteamDemand : REAL
VAR_INPUT
    rProdTph    : REAL;   // 绝干产量 [t/h] / Bone-dry production [t/h]
    rInDryPct   : REAL;   // 进部干度 [%] / Inlet dryness [%]
    rOutDryPct  : REAL;   // 出部干度 [%] / Outlet dryness [%]
    rSteamRatio : REAL;   // 汽水比 [kg/kg] / Steam-to-water ratio [kg/kg]
    rLatentKjKg : REAL;   // 有效潜热 [kJ/kg] / Effective latent heat [kJ/kg]
END_VAR
VAR_OUTPUT
    rEvapKgH    : REAL;   // 蒸发水量 [kg/h] / Evaporation rate [kg/h]
    rSteamKgH   : REAL;   // 蒸汽需求 [kg/h] / Steam demand [kg/h]
    rHeatKw     : REAL;   // 热负荷 [kW] / Heat load [kW]
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rBoneDryKgH : REAL;   // 绝干质量流 [kg/h] / Bone-dry mass flow [kg/h]
    rSteamTph   : REAL;   // 蒸汽 [t/h] / Steam [t/h]
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_PaperDryerSteamDemand := -1.0;
rEvapKgH := 0.0;
rSteamKgH := 0.0;
rHeatKw := 0.0;
nLevel := 0;
bBad := FALSE;
rBoneDryKgH := 0.0;
rSteamTph := 0.0;

// 段 2｜非有限拦截
IF NOT (rProdTph > -DL_BIG AND rProdTph < DL_BIG)
   OR NOT (rInDryPct > -DL_BIG AND rInDryPct < DL_BIG)
   OR NOT (rOutDryPct > -DL_BIG AND rOutDryPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rSteamRatio > -DL_BIG AND rSteamRatio < DL_BIG)
   OR NOT (rLatentKjKg > -DL_BIG AND rLatentKjKg < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸
IF rProdTph <= 0.0 OR rSteamRatio <= 0.0 OR rLatentKjKg <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rInDryPct <= 0.0 OR rInDryPct >= 100.0 OR rOutDryPct <= 0.0 OR rOutDryPct >= 100.0 THEN
    bBad := TRUE;   // 干度必须开区间：100% 干度对应零水量，公式分母发散
    RETURN;
END_IF;
IF rOutDryPct <= rInDryPct THEN
    bBad := TRUE;   // 干度不倒挂：出口必须更干，否则是仪表接反或加湿工况
    RETURN;
END_IF;

// 段 4｜蒸发水量（绝干基质量平衡）
rBoneDryKgH := rProdTph * 1000.0;
rEvapKgH := rBoneDryKgH * ((100.0 / rOutDryPct) - (100.0 / rInDryPct));

// 段 5｜蒸汽与热负荷
rSteamKgH := rEvapKgH * rSteamRatio;
rHeatKw := (rEvapKgH * rLatentKjKg) / 3600.0;
IF NOT (rSteamKgH > -DL_BIG AND rSteamKgH < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 6｜汽水比分级（高于 1.45 预警、高于 1.60 超限；低值代表换热好，不报警）
IF rSteamRatio >= 1.60 THEN
    nLevel := 2;
ELSIF rSteamRatio >= 1.45 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

rSteamTph := rSteamKgH / 1000.0;
FC_DL_PaperDryerSteamDemand := rSteamTph;
END_FUNCTION
