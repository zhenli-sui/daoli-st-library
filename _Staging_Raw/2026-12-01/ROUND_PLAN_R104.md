# ROUND_PLAN_R104 · 班次 SH-R104 · LINE-A WS-01-PLAN

- 工单 WO-R104｜目标 **44 件**：C4 复杂 **8** + 简单 **36**｜registry 基线 **2,329 件**
- 节拍目标：S3 写盘 44 件 / 单批 5 族连号（F1 序号1-10 起，同族连号便于一次批量调用）
- 生成器与校验脚本：`_Staging_Raw/2026-12-01/_gen_r104_targets.py`（可复跑）

## 一、五族清单（序号｜文件名｜类型｜一句话功能｜档）

### F1 硫酸/硝酸生产 → DL_Process（10 件 / C4×2）
| # | 文件 | 型 | 功能 | 档 |
|---|---|---|---|---|
| 1 | FB_DL_SulfuricContactTowerSeq | FB | 接触法转化器分段温控与转化段切换状态机（afBedTemp/fSo2Inlet/fO2Ratio → bBedReady/fBedTrimOut/eState） | C4 |
| 2 | FC_DL_SulfuricConversionRateCalc | FC | SO2 分段平衡转化率与平衡限幅（afBedTemp/fSo2In/fO2In → fConvRate/fEquilLimit） | 简单 |
| 3 | FB_DL_SulfuricAbsorptionAcidLoopSeq | FB | 吸收塔循环酸浓度调节与串酸切换（fAcidStrength/fAcidTemp → fMakeupValveOut/eState） | 简单 |
| 4 | FC_DL_SulfuricAcidDilutionCalc | FC | 浓酸稀释加水量与混合温升平衡（fAcidMass/C1/C2/T0 → fWaterAdd/fTmixEst） | 简单 |
| 5 | FC_DL_SulfuricAcidDensityConcCalc | FC | 硫酸浓度-密度-冰点三元换算 20C 基准（fDensity/fTemp → fConcPct/fFreezeC） | 简单 |
| 6 | FB_DL_NitricAbsorberTraySeq | FB | 硝酸吸收塔塔板冷却水与液位分段时序（afTrayLevel/fCwTemp → fCwValveOut/bTrayOk） | 简单 |
| 7 | FC_DL_NitricAbsorptionYieldCalc | FC | 硝酸吸收率与 NOx 出口平衡（fNoxIn/fNoxOut → fAbsYield/fNo2Share） | 简单 |
| 8 | FB_DL_NitricTailGasScrSeq | FB | 尾气 SCR 脱硝喷氨-吹扫-温窗联锁（fNoxOut/fFlueTemp → fNh3ValveOut/bScrPermit） | C4 |
| 9 | FC_DL_NitricAmmoniaSlipCalc | FC | 氨逃逸与喷氨摩尔比 NSR（fNoxIn/fNh3Dosed → fNsr/fSlipPpm） | 简单 |
| 10 | FB_DL_NitricAcidBleachSeq | FB | 硝酸漂白塔脱 NO2 空气量与终点判定（fNo2Resid/fAirFlow → fAirValveOut/bBleachDone） | 简单 |

### F2 LNG 液化与再气化 → DL_Device（10 件 / C4×2）
| # | 文件 | 型 | 功能 | 档 |
|---|---|---|---|---|
| 11 | FB_DL_LngMrCompositionTrimSeq | FB | 混合冷剂配比 N2/CH4/C2/C3/iC4 多阀调节状态机（afMolPct/Sp → afTrimOut/bStable） | C4 |
| 12 | FC_DL_LngMrEnthalpyCalc | FC | 混合冷剂泡露点与单位制冷量估算（afMolPct/fPress/fTemp → fRefCapacity） | 简单 |
| 13 | FB_DL_LngBogRecondenserSeq | FB | BOG 再冷凝器液位-压力-负荷协调状态机（fBogFlow/fCondLevel → fLiquidValveOut/bTripLatch） | C4 |
| 14 | FC_DL_LngBogRateCalc | FC | BOG 产生量：漏热+卸料闪蒸+置换（fTankVol/fFillPct/fAmbTemp → fBogNm3h） | 简单 |
| 15 | FB_DL_LngLoadingArmSeq | FB | 卸料臂对接-预冷-卸料-吹扫-脱离（bQcOk/bEsdOk/fArmAngle → fArmCmd/bPerfLatch） | 简单 |
| 16 | FC_DL_LngVaporReturnBalanceCalc | FC | 卸料回气量与槽车压力平衡（fLiquidFlow/fVaporFlow → fReturnNeed/fPressDev） | 简单 |
| 17 | FB_DL_LngSubmergedPumpSeq | FB | 潜液泵防汽蚀启停与最小淹没深度（fPumpLevel/fNpshAvail → bPumpRun/bCavLatch） | 简单 |
| 18 | FC_DL_LngStratificationIndexCalc | FC | 储罐分层与翻滚判据（afDensity/afLayerH → fStratIndex/bRolloverRisk） | 简单 |
| 19 | FB_DL_LngRegasVaporizerSeq | FB | 再气化器出口温控与海水/空温列切换（fOutletTemp/fSeawaterTemp → fHeatValveOut） | 简单 |
| 20 | FC_DL_LngTankHeatLeakCalc | FC | 储罐日蒸发率 BOR（fArea/fInsulK/fDeltaT → fHeatLeakW/fBorPct） | 简单 |

### F3 制药冻干与灭菌釜 → DL_Device（10 件 / C4×2）
| # | 文件 | 型 | 功能 | 档 |
|---|---|---|---|---|
| 21 | FB_DL_LyophilStopperingSeq | FB | 真空/充氮压塞：搁板下压+液压保持+泄漏判定（fChamberPress/fShelfPos → bStopperDone） | C4 |
| 22 | FC_DL_LyophilCollapseTempCalc | FC | 崩解温度判据：电阻法拐点+冰晶软化（afProdTemp/afResistance → fTgCollapse） | 简单 |
| 23 | FB_DL_LyophilCondenserThawSeq | FB | 冷阱化霜-排水-复抽真空-复压时序（fCondTemp/fCondPress → fDefrostValveOut） | C4 |
| 24 | FC_DL_LyophilVialIceLoadCalc | FC | 西林瓶冰层质量与冷阱负荷（nVialCount/fFillVol/fSolidPct → fIceMass） | 简单 |
| 25 | FB_DL_LyophilVialLoadSeq | FB | 小门进出料与搁板就位联锁（bDoorClosed/bShelfHome → bLoadPermit/bShelfCmd） | 简单 |
| 26 | FC_DL_LyophilN2BleedValveCalc | FC | 掺气微压 N2 补气阀位：前馈+死区（fPressAct/fPressSp/fLeakRate → fN2ValveOut） | 简单 |
| 27 | FB_DL_AutoclaveNelsonPurgeSeq | FB | 灭菌釜空气排除 Nelson 曲线判据与升温许可（fChamberTemp/fChamberPress → bAirRemoved） | 简单 |
| 28 | FC_DL_AutoclaveF0AccumCalc | FC | F0 灭菌强度累计 121.1C / z=10C（fChamberTemp/fSampleDt → fF0/fF0Rate） | 简单 |
| 29 | FB_DL_AutoclaveCipDrainSeq | FB | 灭菌釜 CIP 排水-降温-保压冷却（bCipReq/fChamberTemp → bDrainCmd/eState） | 简单 |
| 30 | FC_DL_SipSteamQualityCalc | FC | 纯蒸汽干度与不凝性气体判据 EN285（fSteamTemp/fPress/fNcgRise → fDryness） | 简单 |

### F4 纸浆黑液碱回收 → DL_Algo（10 件 / C4×2）
| # | 文件 | 型 | 功能 | 档 |
|---|---|---|---|---|
| 31 | FB_DL_BlackLiquorEvapTrainSeq | FB | 多效蒸发效体投用/切出与出效固形物终点（afEffectTemp/afSolids → afSteamValveOut） | C4 |
| 32 | FC_DL_BlackLiquorSolidsCalc | FC | 黑液固形物浓度：密度-温度-碱比补偿（fDensity/fLiquorTemp → fSolidsPct） | 简单 |
| 33 | FB_DL_GreenLiquorCausticizingSeq | FB | 苛化-澄清-过滤三段时序与过量灰补加（fGreenLiquorFlow/fLimeDose → fLimeValveOut） | C4 |
| 34 | FC_DL_GreenLiquorCausticityCalc | FC | 苛化度核算：滴定等效碱（fOhConc/fCo3Conc/fTitreVol → fCausticityPct） | 简单 |
| 35 | FB_DL_SmeltDissolvingTankSeq | FB | 熔融物溶解槽注水-爆鸣防护-搅拌（fTankLevel/fSmeltTemp/fGasDetect → bExplosionLatch） | 简单 |
| 36 | FC_DL_SmeltDissolvingDilutionCalc | FC | 熔融物溶解稀释比与绿液碱浓达标（fSmeltMass/fSmeltAlkali → fWaterAdd） | 简单 |
| 37 | FC_DL_LimeKilnReburnRatioCalc | FC | 石灰窑回烧配比与有效钙估算（fLimeFeed/fCaco3Pct → fReburnRatio/fActiveCao） | 简单 |
| 38 | FC_DL_GreenLiquorSulfidityCalc | FC | 绿液硫化度与还原硫分配（fNa2s/fNaoh/fTotalTitre → fSulfidityPct） | 简单 |
| 39 | FB_DL_RecoveryBoilerDraftSeq | FB | 碱回收炉送风配比与黑液喷枪吹扫（fO2Outlet/fFurnaceDraft → afFdFanOut/fNozzlePurgeOut） | 简单 |
| 40 | FC_DL_BlackLiquorHeatingValueCalc | FC | 黑液绝干发热量：固形物+残碱贡献（fSolidsPct/fOrganicsPct → fHhvMjkg） | 简单 |

### F5 皮革鞣制（微型补差）→ DL_Base（4 件 / C4×0）
| # | 文件 | 型 | 功能 | 档 |
|---|---|---|---|---|
| 41 | FC_DL_ChromeTanBasicityCalc | FC | 铬鞣液碱度与纯碱/还原糖配比（fCr2o3/fBasicitySp → fSodaDose/fBasicityAct） | 简单 |
| 42 | FC_DL_VegTanLiquorCalc | FC | 植鞣液浓度与栲胶补加量配比（fTanninPct/fLiquorVol → fExtractDose/fBaumeEst） | 简单 |
| 43 | FC_DL_TanPhGradientCalc | FC | 鞣制 pH 梯度与分段加酸量（fPhStart/fPhTarget/fBathVol → fAcidDose/fPhRamp） | 简单 |
| 44 | FB_DL_TanDrumDoseSeq | FB | 转鼓分段加料 水-酸-鞣剂-提碱 与液比联锁（bStart/fLiquorRatio → bDoseDone/eState） | 简单 |

## 二、族域真空性与词根饱和度（现库 2,329 件实测命中）
- F1：`sulfuric`=0、`nitric`=0、`DeNox`=0、`Absorpt`=0 → 真空；`Scr*` 15 条全为 Screw/Screen 子串噪声，非选择催化还原。
- F2：`lng`=0、`bog`=0、`recondens`=0、`loadingarm`=0、`regas`=0、`vaporizer`=0、`HeatLeak`=0 → 真空。
- F3：`lyophil`=0、`stoppering`=0、`retort`=0 → 真空；`autoclave`=1（FB_DL_AutoclaveSterilSeq）、`sip`=4、`chamber`=9，故本族**只取未被占槽位**（压塞/化霜/崩解/F0/Nelson/EN285 干度）。
- F4：`blackliquor`=0、`greenliquor`=0、`smelt`=0、`recoveryboiler`=0、`limekiln`=0、`kraft`=0、`pulp`=0 → 真空。
- F5：`chrometan`=0、`vegtan`=0、`tanph`=0、`tandrum`=0、`leather`=0 → 真空。

## 三、四查结论（脚本机检，非人工目测）
1. **名称唯一性**：44/44 唯一；对 registry 重名 **0**，对磁盘 `.st` 重名 **0**，内部自撞 **0**；前缀/类型一致（FB_/FC_ 无错配）。
2. **语义查重**：驳回 **9** 个候选并改域（见四），族内重叠 0。剩余 44 件中"≥2 实义词元重合"仅属通用词元噪声（Rate/Balance/Tank/Seq），无功能重叠件；唯一需说明的是 `FC_DL_ChromeTanBasicityCalc` 与 `FC_DL_HexChromeTriRatioCalc`：前者三价铬鞣液碱度（配碱量），后者六价铬比值监测，价态与物理量均不同。
3. **参数/量纲查重**：F3 泄漏率槽位已由 `FB_DL_ChamberLeakRate`（压升法回归斜率）独占，本轮**不重复造**；`FC_DL_LyophilN2BleedValveCalc` 只把泄漏率当输入做阀位前馈，输出量纲为 %（阀位），不重复其输出。F1 转化率、F4 苛化度/硫化度、F5 pH 梯度均为现库零命中量。
4. **依赖查重**：44 件全部**零外部符号引用**，仅用 IEC 标准类型 + Standard.library（TON/R_TRIG/LIMIT/ABS 级），不引用任何库内未符号化件，不跨层引用（DL_Algo/DL_Base 件不调 DL_Process）。

## 四、驳回清单（四查拦下的名字 → 处置）
| 被拦名 | 与谁冲突 | 处置 |
|---|---|---|
| FB_DL_LyophilSublimationRateCalc | FC_DL_LyoSublimationRateCalc（R91） | 删，不再造 |
| FC_DL_LyophilPrimaryDryingTimeCalc | FC_DL_LyoPrimaryDryingTimeCalc（R91） | 删 |
| FB_DL_LyophilVacuumPullSeq | FB_DL_LyoVacuumPullSeq（R91） | 删 |
| FB_DL_LyophilShelfHeatDutyCalc | FC_DL_LyoShelfHeatDutyCalc（R91） | 删 |
| FB_DL_SipChamberSterilSeq | FB_DL_SipLineSterilSeq + FB_DL_AutoclaveSterilSeq | 删（族级冲突，SIP 灭菌时序槽位已满） |
| FB_DL_AutoclaveLeakRateCalc | FB_DL_ChamberLeakRate（同参同量纲） | 删 |
| FB_DL_LngColdBoxCooldownSeq | FB_DL_AsuColdBoxCooldownSeq（空分冷箱） | 换件 → FB_DL_LngMrCompositionTrimSeq |
| FB_DL_SulfuricAbsorberLevelSeq | FB_DL_FgdAbsorberLevelSeq（吸收塔液位） | 换法 → FB_DL_SulfuricAbsorptionAcidLoopSeq |
| FC_DL_LeatherTanRatioCalc | F5 族内重复（铬鞣/植鞣各一件） | 拆为 41/42 两件 |
- 规划期未触发"整族换域"：五族均在改单件后成立，族域维持派工。
- 风险留痕（不换域，交 S3/S4 注意）：F5 落 `DL_Base`（Level 0）承载工艺配比件，属派工指定；已按纯函数/单状态机实现约束，不引高层符号，故不破坏层间契约，但语义层级偏低，建议 R105 起把同类件归 `DL_Process`。

## 五、磁盘差集
- `DL_*/*.st` 磁盘件数 **2,329**；registry components **2,329**。
- **磁盘有 / registry 无 = 0**；registry 有 / 磁盘无 = 0。分类计数：Base 270 / MathData 483 / Algo 262 / Device 392 / Motion 254 / Process 668。差集为 0，无幽灵文件、无未登记件。

## 六、写作硬约束（S3 交底，规划期已规避）
禁 PROPERTY / DOWNTO / LOWER_BOUND / UPPER_BOUND / 位移字面量首参 / 全角注释定界符；每件必带 NaN/Inf 出口闸、故障改写安全值、锁存清零路径、模拟量安全初值；FB 结构闭合 `FUNCTION_BLOCK…END_FUNCTION_BLOCK`，FC 闭合 `END_FUNCTION`；浮点禁 `=` 判等（用 `ABS(a-b)<1E-6`），除零/数组越界/WHILE 死锁计数器必备。
