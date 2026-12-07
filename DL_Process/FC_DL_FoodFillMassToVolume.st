(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoodFillMassToVolume
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料·灌装计量
 * 功能 (Function)       :
 *   灌装按称重反算容积：净重除以该温度下的密度得体积，密度按体膨胀系数线性折算。
 *   乳品 4 °C 与 20 °C 密度差约 4 kg/m³，500 mL 瓶上是 1.9 mL 偏差，
 *   刚好压在 GB 定量包装 1% 负偏差边缘，所以温度补偿不能省。
 *   fFillPct 是相对标称容积的百分比，>101% 判溢装（多灌既是成本也是封口污染源）。
 *   只做换算与判定，不做剔除；剔除动作由灌装阀控制器按 bOverfill 执行。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 12693（乳制品良好生产规范）、GB 4789（微生物检验）、GB 14881（食品生产通用卫生规范）、3-A Sanitary Standards（美国乳品卫生标准）、EHEDG Guideline Doc.8/20（无菌灌装与清洗）、ISO 22000 / HACCP、ICUMSA GS4/3-13（折光锤度换算）、GB/T 18455 与 GB 50072（冷库与工艺管道）；GB 7718（预包装食品标签）、JJF 1070（净含量计量检验规则）、乳品密度温度系数 0.0003/°C（20 °C 基准，IDF 手册）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；密度或温度越界返回 FALSE，输出保持 0，不给出合格判定
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fMass_g       : REAL                     ｜ 净重 g（去皮后）
// [IN  ] fDensity20    : REAL                     ｜ 20 °C 密度 kg/m³（乳 1030，糖水按 Brix 查表）
// [IN  ] fTempC        : REAL                     ｜ 料液温度 °C
// [IN  ] fBeta_perC    : REAL                     ｜ 体膨胀系数 1/°C（乳 0.0003）
// [IN  ] fNomVol_ml    : REAL                     ｜ 标称容积 mL
// [OUT ] fVol_ml       : REAL                     ｜ 实测容积 mL
// [OUT ] fFillPct      : REAL                     ｜ 相对标称容积 %
// [OUT ] bOverfill     : BOOL                     ｜ 超过 101%（溢装）
// [OUT ] bUnderfill    : BOOL                     ｜ 低于 99%（欠装，JJF 1070 负偏差线）
// 计算口径 / formula: ρ(T)=ρ20×(1−β×(T−20))；V_ml = m_g/ρ(T)×1000
// 调用示例 / usage:
//   bOk := FC_DL_FoodFillMassToVolume(fMass_g := 512.0, fDensity20 := 1030.0,
//            fTempC := 6.0, fBeta_perC := 0.0003, fNomVol_ml := 500.0,
//            fVol_ml => fV, fFillPct => fPct, bOverfill => bOver, bUnderfill => bUnder);
//   // ρ(6 °C) = 1030×(1−0.0003×(6−20)) = 1034.3；V = 512/1034.3×1000 = 495.0 mL
//   // 495.0/500 = 99.0% —— 若按 20 °C 密度算会得 497.1 mL（99.4%），差 2.1 mL 掩盖了欠装
// 扫描周期 / scan:  每瓶灌装完成后调用一次（事件驱动），或按 50~100 ms 批量调用
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoodFillMassToVolume : BOOL
VAR_INPUT
    fMass_g        : REAL;
    fDensity20     : REAL;
    fTempC         : REAL;
    fBeta_perC     : REAL;
    fNomVol_ml     : REAL;
END_VAR
VAR_OUTPUT
    fVol_ml        : REAL;
    fFillPct       : REAL;
    bOverfill      : BOOL;
    bUnderfill     : BOOL;
END_VAR
VAR
    fRhoT          : REAL;
    fVolMl         : REAL;
END_VAR
FC_DL_FoodFillMassToVolume := FALSE;
fVol_ml := 0.0; fFillPct := 0.0; bOverfill := FALSE; bUnderfill := FALSE;

// 段 1｜输入域
IF (fMass_g <= 0.0) OR (fDensity20 < 900.0) OR (fDensity20 > 1400.0) THEN
    RETURN;
END_IF;
IF (fTempC < -5.0) OR (fTempC > 90.0) OR (fNomVol_ml <= 0.0) THEN
    RETURN;
END_IF;

// 段 2｜密度温度折算
fRhoT := fDensity20 * (1.0 - fBeta_perC * (fTempC - 20.0));
IF fRhoT < 800.0 THEN
    fRhoT := 800.0;
END_IF;

// 段 3｜容积与填充率
fVolMl := fMass_g / fRhoT * 1000.0;
fVol_ml := fVolMl;
fFillPct := fVolMl / fNomVol_ml * 100.0;

// 段 4｜溢装/欠装分开判：溢装是成本与封口污染，欠装是计量法规
IF fFillPct > 101.0 THEN
    bOverfill := TRUE;
END_IF;
IF fFillPct < 99.0 THEN
    bUnderfill := TRUE;
END_IF;
FC_DL_FoodFillMassToVolume := TRUE;
END_FUNCTION
