(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoundryCoreBakeCycle
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造（型砂·熔炼·浇注）
 * 功能 (Function)       :
 *   砂芯烘干制度：升温段按砂芯热量除以烘炉有效功率算，保温段按壁厚给持温时间
 *      （经验 1.2 min/mm，厚壁芯靠传热控制而不是靠总热量），两段相加为总在炉时间。
 *      出口再按残水率 0.3 % 判是否真的烘透——芯子没烘透的典型表现是浇注时"呛火"、
 *      铸件内壁气孔成片，事后从铸件上根本看不出是烘干问题。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 2684（铸造用砂试验方法）、JB/T 9221（铸造用膨润土）、GB/T 5611 铸造术语、ASM Handbook Vol.15 Casting、中频感应炉厂家手册（熔炼电耗）第 3 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入砂芯质量、壁厚、烘炉功率、热效率、残水率；输出升温/保温/总时间与残水判据
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fCoreMassKg    : REAL                     ｜ 单件砂芯质量 kg
// [IN  ] fThickMm       : REAL                     ｜ 最大壁厚 mm
// [IN  ] fOvenKw        : REAL                     ｜ 烘炉有效功率 kW
// [IN  ] fEff           : REAL                     ｜ 热效率 0.2..0.9
// [IN  ] fWaterPct      : REAL                     ｜ 出芯残水 %
// [OUT ] fHeatH         : REAL                     ｜ 升温时间 h
// [OUT ] fHoldMin       : REAL                     ｜ 保温时间 min
// [OUT ] fTotalMin      : REAL                     ｜ 总在炉时间 min
// [OUT ] bWaterOk       : BOOL                     ｜ 残水合格
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fEnergyKwh     : REAL                     ｜ 砂芯吸热 kWh
// 计算口径 / formula:
//   E = m×1.0×(200−25)/3600 kWh；t升 = E/(P×η) h；t保 = 1.2×壁厚 min；总 = 60×t升 + t保
// 调用示例 / usage:
//   r := FC_DL_FoundryCoreBakeCycle(fCoreMassKg := 8.0, fThickMm := 40.0, fOvenKw := 12.0,
//                fEff := 0.5, fWaterPct := 0.2, fHeatH => 0.0648,
//                fHoldMin => 48.0, fTotalMin => 51.8889, bWaterOk => TRUE,
//                bOk => TRUE);
//   // 升温 0.065 h（3.9 min）+ 持温 48 min = 51.9 min；残水 0.2 % 合格 → fHeatH=0.0648；fHoldMin=48.0；fTotalMin=51.8889；bWaterOk=TRUE；bOk=TRUE
// 扫描周期 / scan:  每炉砂芯装炉前计算一次，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoundryCoreBakeCycle : BOOL
VAR_INPUT
    fCoreMassKg    : REAL                      ;  // 单件砂芯质量 kg / Core mass
    fThickMm       : REAL                      ;  // 最大壁厚 mm / Max thickness
    fOvenKw        : REAL                      ;  // 烘炉有效功率 kW / Oven power
    fEff           : REAL                      ;  // 热效率 0.2..0.9 / Efficiency
    fWaterPct      : REAL                      ;  // 出芯残水 % / Residual water
END_VAR
VAR_OUTPUT
    fHeatH         : REAL                      ;  // 升温时间 h / Heat hours
    fHoldMin       : REAL                      ;  // 保温时间 min / Hold minutes
    fTotalMin      : REAL                      ;  // 总在炉时间 min / Total minutes
    bWaterOk       : BOOL                      ;  // 残水合格 / Water ok
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fEnergyKwh     : REAL                      ;  // 砂芯吸热 kWh / Energy
END_VAR
VAR CONSTANT
    DL_FD_CORE_CP             : REAL     := 1.00             ;  // 砂芯比热 kJ/(kg·K) / Core cp
    DL_FD_BAKE_T              : REAL     := 200.0            ;  // 烘干温度 °C / Bake temp
    DL_FD_HOLD_K              : REAL     := 1.20             ;  // 持温系数 min/mm / Hold coefficient
    DL_FD_WATER_MAX           : REAL     := 0.30             ;  // 残水上限 % / Water max
END_VAR
(* 段 0：出口预置 *)
FC_DL_FoundryCoreBakeCycle := FALSE;
fHeatH := 0.0; fHoldMin := 0.0; fTotalMin := 0.0; bWaterOk := FALSE; bOk := FALSE;

(* 段 1：域闸 *)
IF fCoreMassKg <= 0.0 THEN RETURN; END_IF;
IF fThickMm <= 0.0 THEN RETURN; END_IF;
IF fOvenKw <= 0.0 THEN RETURN; END_IF;
IF (fEff < 0.2) OR (fEff > 0.9) THEN RETURN; END_IF;
IF (fWaterPct < 0.0) OR (fWaterPct > 20.0) THEN RETURN; END_IF;

(* 段 2：吸热与升温时间（25 °C 入炉，200 °C 出） *)
fEnergyKwh := fCoreMassKg * DL_FD_CORE_CP * (DL_FD_BAKE_T - 25.0) / 3600.0;
fHeatH := fEnergyKwh / (fOvenKw * fEff);

(* 段 3：保温（传热控制项）+ 总时间 *)
fHoldMin := DL_FD_HOLD_K * fThickMm;
fTotalMin := fHeatH * 60.0 + fHoldMin;

(* 段 4：残水判据 *)
bWaterOk := fWaterPct <= DL_FD_WATER_MAX;
bOk := TRUE;
FC_DL_FoundryCoreBakeCycle := bWaterOk;
END_FUNCTION
