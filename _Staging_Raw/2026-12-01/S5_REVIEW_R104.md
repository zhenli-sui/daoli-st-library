# S5 审校报告 · R104 / SH-R104 · LINE-A WS-05-INSPECT

审校 44 ｜ PASS 37 ｜ BLOCK 0 ｜ MAJOR 2 ｜ MINOR 5 ｜ 拒收 0
（QG-2 rc=0 只证编译；下列 2 件 MAJOR 均编译通过、算例自洽，靠 L3 逐行回代才暴露）
指纹库口径声明：`_dedup_fingerprints.json` 为 R91 快照、1549 条组件（实取 1525 个 FB_/FC_ 名），非全量 2329，名称/指纹比对覆盖面约 66%。

## 一、L3 数值回代（10 件，F1~F5 每族 2 件）
按实现逐行复算，非采信头注。

| 件名 | 算例值 | 复算值 | 偏差 | 结论 |
|---|---|---|---|---|
| FC_DL_SulfuricConversionRateCalc | 89.4500 % / 98.6000 % | 89.4500 / 98.6000 | 0 | 一致 |
| FC_DL_SulfuricAcidDilutionCalc | 400.0000 kg / 90.0000 degC | 400.0000 / 90.0000 | 0 | 一致 |
| FC_DL_NitricAbsorptionYieldCalc | 90.0000 % / 80.0000 % | 90.0000 / 80.0000 | 0 | 一致 |
| FC_DL_NitricAmmoniaSlipCalc | NSR 1.2000 / 80.0000 ppm | 1.2000 / 80.0000 | 0 | 一致 |
| FC_DL_LngMrEnthalpyCalc | Tc 235.9150 K / -119.8827 / -130.7193 / 19.8528 | 235.9150 / -119.8827 / -130.7193 / 19.8528 | 0 | 一致（另有 MINOR，见下） |
| FC_DL_LngBogRateCalc | 1020.0000 Nm3/h / 60.0000 kW | 1020.0000 / 60.0000 | 0 | 一致 |
| FC_DL_LyophilCollapseTempCalc | -32.0000 degC / bRisk TRUE | -32.0000 / TRUE | 0 | 一致 |
| FC_DL_LyophilVialIceLoadCalc | 1.8340 kg / 1.4438 kW | 1.8340 / 1.4438 | 0 | 算例一致，口径错（MAJOR-1） |
| FC_DL_BlackLiquorSolidsCalc | 50.0000 %（80 degC 例 52.9250） | 50.0000 / 52.9250 | 0 | 算例一致，方向疑错（MAJOR-2） |
| FC_DL_GreenLiquorCausticityCalc | 80.0000 % | 80.0000 | 0 | 一致 |

**L3 结论：10/10 算例零偏差；但 2 件"算例对、工程量纲对不上"被抓出。** 未发现 g↔kg 千倍差；倍率类缺陷表现为 10 倍口径折减（MAJOR-1）。

## 二、语义查重（44/44）
- 名称规范化交集：**0 命中**（44 件与 1525 条全库名无任何重名）。
- 族级扫描：全库无 `Lyophil*`/`Lyo*`、无 `Lng*`、无 `*Liquor*`（Black/Green）、无 `Sulfuric*`、无 `Nitric*` → 六个族均为**新域首建**，不存在同族自撞。
- 同域邻件逐一判**不重复**（放行）：`FB_DL_StratificationGuard`(11in/7out/163L,FB) vs `FC_DL_LngStratificationIndexCalc`(纯函数,3in/3out)——带状态机守护序列 vs 单拍指标核算，形态与用途均不同；`FB_DL_ChamberLeakRate`/`ChamberPumpDownSeq`/`ChamberPurgeDry`(通用真空腔) vs `Lyophil*`6 件(冻干专机：压塞/塌陷/硅化/装瓶/冷阱/充氮) —— 真空腔通用件 vs 药品冻干工艺件，不复用；`FB_DL_AutoclaveSterilSeq`(灭菌主序) vs `AutoclaveNelsonPurgeSeq`/`AutoclaveCipDrainSeq`(排气/CIP 辅助序)——工序不同段；`FC_DL_SipResidueVolumeEst` vs `FC_DL_SipSteamQualityCalc`(残液体积 vs 蒸汽品质)——无交集。
- **拒收 0**；**存疑放行 1**：`FC_DL_GreenLiquorCausticityCalc` 用 CO3 当量倍数 2.0（等效碱口径），按 TAPPI 摩尔口径应为 1.0，苛化度会系统性偏高约 10 个百分点。属标定口径争议、非重复，提请 S0/工艺确认，本轮不拦。

## 三、定点扫查（全量 44/44 机检，非 20 件抽样）
| 件名 | 行号 | 级别 | 扫查项 | 一句修法 |
|---|---|---|---|---|
| FC_DL_LyophilVialIceLoadCalc | 98 | **MAJOR** | 4 量纲/口径 | 冰层质量不应乘 `fSolidPct/100`（那是固形物量），改为 `_fCount*fFillVol*ML_TO_M3*fIceDensity`；否则与 2834 kJ/kg 水的升华潜热错配，冷阱负荷低估 10 倍（头注 :12"1.8 g/瓶"亦自证应为 1.834 g 而非 0.18 g） |
| FC_DL_BlackLiquorSolidsCalc | 89 | **MAJOR** | 4 方向反 | 温度折算项应为 `fDensity - 0.45*(T-15)`（黑液密度随温升下降，回折 15 degC 是减项）；当前 80 degC 高估 ~3.6 %，且 :96 复核闸沿用同一错误符号→无法自纠。需 S6 与工艺确认斜率符号后再改 |
| FC_DL_LngMrEnthalpyCalc | 50/110/135 | MINOR | 3 死入参 | `fTemp` 仅过双闸、全程不参与计算且无裕度出口，头注 :17 称"用于露点裕度校验"名不副实：或补裕度出口，或降为纯域校验并改注释 |
| FC_DL_SulfuricAcidDilutionCalc | 31 vs 132 | MINOR | 注释≠实现 | 错误码表称故障时 `fTmixEst = fT0 的限幅副本`，实现写 0.0；以实现为准改头注（0.0 更保守，行为不动） |
| FB_DL_LyophilStopperingSeq | 83 | MINOR | 3 死码位 | `DL_LST_P_N2 := 900.0` 声明未引用——充氮目标腔压本该参与判据，需补用或删 |
| FB_DL_LyophilVialLoadSeq | 74–75 | MINOR | 3 死码位 | `DL_LVL_ZERO`/`DL_LVL_ONE` 声明未用（注释自认"保留统一口径"），删 |
| FB_DL_RecoveryBoilerDraftSeq | 83 | MINOR | 3 死码位 | `DL_RBD_P_MIN := 1.0` 声明未用，喷枪压力下限未进域闸，补闸或删 |

机检命中统计：① 故障分支原样下发原始入参 = **0**（44 件 ELSE 分支全部写常量安全值，无 `OUT := IN` 传导）；② `VAR_OUTPUT` 下划线前缀（E048 家族）= **0**（两处已返修件复检：`FC_DL_LngStratificationIndexCalc` 出口名无前缀、`_bRolloverRisk` 为内部 VAR，合规；`FB_DL_TanDrumDoseSeq` 出口闸前预置已生效，fPumpCmd 两路径均赋值）；③ 死码位 = 4 处 / 3 件。

## 四、系统性漏洞与规则建议（供 S0）
1. **机检缺"声明未引用"锚点**：4 处死常量 + 1 处死入参全部靠人工/脚本发现，`dl_gate.py` 应新增 `declared-but-referenced<2` 检查（含 VAR_INPUT）。本轮缺陷 5 件 MINOR 中 5 件均属此类。
2. **算例自洽 ≠ 物理自洽**：2 件 MAJOR 的算例与实现完全一致，缺陷在"常数量纲配对"层（固形物质量×水的潜热、密度温度斜率的符号）。建议红线增一条：凡"系数×量"的乘积，必须在该行注释写明两侧量纲，且 L3 回代须额外做一次"量级合理性核对"（本例：10000 瓶×1.8 g→14 kW，与实现 1.4 kW 差 10 倍，一眼可辨）。
3. **同名避让绕过语义去重**：本轮未发生；但 6 族全为新域，后续同族扩件（F1~F5 各只有 2 件被 L3 覆盖）存在"改后缀再建件"风险，建议下轮对这 6 族做全族 12/12 回代。

## 五、放行建议
**有条件放行 42 件**：MAJOR 2 件（`FC_DL_LyophilVialIceLoadCalc`、`FC_DL_BlackLiquorSolidsCalc`）派 S6 修复后回本席复检（复检人须声明非原修人），MINOR 5 件挂 R105 批次；其余 37 件 PASS，本席授权入库。
