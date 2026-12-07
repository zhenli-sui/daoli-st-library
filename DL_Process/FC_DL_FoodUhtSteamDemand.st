(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoodUhtSteamDemand
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料·UHT
 * 功能 (Function)       :
 *   UHT 间接加热蒸汽消耗：Q = ṁ·cp·ΔT，再按汽化潜热与换热效率折蒸汽量。
 *   回收段按百分比折净热负荷——UHT 的回收率通常 60%~85%，忽略它会把蒸汽量算高一倍。
 *   冷凝水量与蒸汽量按 1:1 给（间接加热无混合），这是核算凝水回收泵的依据。
 *   cp 与潜热都做成输入：乳 3.93 kJ/(kg·K)、果汁 3.85，潜热随蒸汽压力变（8 bar 约 2048 kJ/kg），
 *   写死一个数会在换产品、换汽压时系统性偏 3%~5%。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 12693（乳制品良好生产规范）、GB 4789（微生物检验）、GB 14881（食品生产通用卫生规范）、3-A Sanitary Standards（美国乳品卫生标准）、EHEDG Guideline Doc.8/20（无菌灌装与清洗）、ISO 22000 / HACCP、ICUMSA GS4/3-13（折光锤度换算）、GB/T 18455 与 GB 50072（冷库与工艺管道）；GB 12693、UHT 工艺（137~142 °C / 2~4 s）、蒸汽表（IAPWS-IF97）、换热器热平衡
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；流量为 0、效率越界或温差为负返回 FALSE
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fFlow_kgh     : REAL                     ｜ 物料流量 kg/h
// [IN  ] fTin          : REAL                     ｜ 进口温度 °C
// [IN  ] fTout         : REAL                     ｜ 出口（杀菌）温度 °C
// [IN  ] fCp           : REAL                     ｜ 比热 kJ/(kg·K)（乳 3.93）
// [IN  ] fHfg          : REAL                     ｜ 蒸汽汽化潜热 kJ/kg（8 bar 约 2048）
// [IN  ] fEff          : REAL                     ｜ 换热效率 0.5~1.0（典型 0.92）
// [IN  ] fRecoveryPct  : REAL                     ｜ 热回收率 %（0~90）
// [OUT ] fHeat_kW      : REAL                     ｜ 净热负荷 kW
// [OUT ] fSteam_kgh    : REAL                     ｜ 蒸汽消耗 kg/h
// [OUT ] fCondensate_kgh : REAL                     ｜ 冷凝水 kg/h
// 计算口径 / formula: Q=ṁ/3600×cp×ΔT×(1−rec/100)；steam=Q×3600/(hfg×η)
// 调用示例 / usage:
//   bOk := FC_DL_FoodUhtSteamDemand(fFlow_kgh := 5000.0, fTin := 65.0, fTout := 137.0,
//            fCp := 3.93, fHfg := 2048.0, fEff := 0.92, fRecoveryPct := 75.0,
//            fHeat_kW => fQ, fSteam_kgh => fS, fCondensate_kgh => fC);
//   // ΔT=72 K：Q = 5000/3600×3.93×72×0.25 = 98.3 kW；蒸汽 = 98.3×3600/(2048×0.92) = 187.8 kg/h
//   // 不做回收会算成 751 kg/h —— 差 4 倍，锅炉容量选型直接错
// 扫描周期 / scan:  每周期调用（1 s 级）或每批次核算一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoodUhtSteamDemand : BOOL
VAR_INPUT
    fFlow_kgh      : REAL;
    fTin           : REAL;
    fTout          : REAL;
    fCp            : REAL;
    fHfg           : REAL;
    fEff           : REAL;
    fRecoveryPct   : REAL;
END_VAR
VAR_OUTPUT
    fHeat_kW       : REAL;
    fSteam_kgh     : REAL;
    fCondensate_kgh : REAL;
END_VAR
VAR
    fDt            : REAL;
    fRec           : REAL;
END_VAR
FC_DL_FoodUhtSteamDemand := FALSE;
fHeat_kW := 0.0; fSteam_kgh := 0.0; fCondensate_kgh := 0.0;

// 段 1｜输入域
IF (fFlow_kgh <= 0.0) OR (fCp <= 0.0) OR (fHfg <= 0.0) THEN
    RETURN;
END_IF;
IF (fEff <= 0.0) OR (fEff > 1.0) THEN
    RETURN;
END_IF;
IF (fRecoveryPct < 0.0) OR (fRecoveryPct >= 95.0) THEN
    RETURN;
END_IF;
fDt := fTout - fTin;
IF fDt <= 0.0 THEN
    RETURN;
END_IF;

// 段 2｜净热负荷：回收率按百分比折，不做回收会高估数倍
fRec := 1.0 - fRecoveryPct / 100.0;
fHeat_kW := fFlow_kgh / 3600.0 * fCp * fDt * fRec;
IF fHeat_kW > 1.0E5 THEN
    fHeat_kW := 1.0E5;
END_IF;

// 段 3｜蒸汽与凝水（间接加热，凝水按 1:1）
fSteam_kgh := fHeat_kW * 3600.0 / (fHfg * fEff);
fCondensate_kgh := fSteam_kgh;
FC_DL_FoodUhtSteamDemand := TRUE;
END_FUNCTION
