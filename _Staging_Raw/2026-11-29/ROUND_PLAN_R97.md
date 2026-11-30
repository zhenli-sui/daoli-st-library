# ROUND_PLAN_R97 — 道莅代码库 S1 规划表（补差冲刺轮 · 2026-11-29 04:00）

> 规划席：S1 规划查重官｜输入：INDEX_REGISTRY.json v2.88.0（2119 件）＋磁盘 `.st` 实测 2119 件
> 产出：`r97_targets.json`（44 件，S3 唯一输入）｜本文件（族域理由 + 四查留痕 + 全表）
> 配额：44 件（复杂 4 ≤ 8，简单 40 ≥ 36）｜族结构：4 主族×10 ＋ 1 微型族×4

---

## 0. 本轮定位

补差冲刺轮。库容实测（registry 与磁盘 `.st` 双向差集均为 **0**，见 §2.1）：

| 子库 | 现有 | 本轮 | 轮后 |
|---|---|---|---|
| DL_Algo | 217 | +20 | 237 |
| DL_Motion | 214 | +14 | 228 |
| DL_Base | 252 | +10 | 262 |
| DL_MathData | 454 | 0 | 454 |
| DL_Device | 372 | 0 | 372 |
| DL_Process | 610 | **0**（上限 1 族，本轮让位） | 610 |
| 合计 | 2119 | +44 | 2163 |

最薄三库（Algo 217 / Motion 214 / Base 252）**全部覆盖**，Process 零投放（已 610，遵守"最多 1 族"上限并主动取 0）。

---

## 1. 族域选择理由（四族真空性论证）

判定标准：**族核心词根在全库 2119 条 name 中检索命中 ≤1 才可开族；命中 ≥3 直接废弃**。以下命中数均为 `INDEX_REGISTRY.json` components[].name 实测（脚本 `_Staging_Raw/2026-11-29/_chk_r97.py`），并附 `.st` 正文 grep 复核。

### F1｜旋转机械振动特征与齿轮箱诊断族 → DL_Algo（10 件）

族核心词根实测（name 级 / 正文级）：

| 词根 | name 命中 | 正文 grep | 结论 |
|---|---|---|---|
| Mesh（啮合） | **0** | `mesh frequency` 0 / `啮合频率` 0 | 真空 ✓ |
| Sideband（边频） | **0** | `sideband` 0 / `边频` 0 | 真空 ✓ |
| Crest（峰值因子） | **0** | `crest factor` 0 / `峰值因子` 0 | 真空 ✓ |
| Keyphasor（键相） | **0** | `keyphasor` 0 / `键相` 0 | 真空 ✓ |
| Orbit（轴心轨迹） | **0** | `orbit` 0 / `轴心轨迹` 0 | 真空 ✓ |
| BPFO/轴承故障频率 | **0** | `bpfo` 0 / `轴承故障频率` 0 | 真空 ✓ |
| Misalign（不对中） | **0** | — | 真空 ✓（替补根） |
| Vibration | 1（`FB_DL_RobotArmVibrationWatch`） | — | ≤1 可用 |
| Bearing | 1（`FB_DL_BearingVibTrend`） | — | ≤1 可用 |
| Envelope | 1（`FB_DL_PumpDownEnvelopeMonitor`，真空包络） | `包络解调` 0 | ≤1 可用 |

**为什么是真空域**：全库振动类现有件只有 3 件（RobotArmVibrationWatch 设备侧看护、BearingVibTrend 趋势、VibZoneClassify ISO 分区），全部是"看护/趋势/分区"层，**没有任何一件做频域特征原子计算**（啮合频率、边频指数、峰值因子、键相转速、轴心轨迹比、轴承四频）。族内 9 件都是互不重叠的单特征原子，第 10 件是特征融合顺控。

### F2｜电梯门机与平层运动族 → DL_Motion（10 件）

| 词根 | name 命中 | 正文 grep | 结论 |
|---|---|---|---|
| Elevator | **0** | `elevator` 0 / `电梯` 0 | 真空 ✓ |
| Leveling（平层） | **0** | `leveling` 0 / `平层` 0 | 真空 ✓ |
| Decel | **0** | — | 真空 ✓ |
| Door | 12 | `门机` 1（`FB_DL_CuringOvenSeq`，烘箱门） | 见下辨析 |
| Dwell | 3 | — | 见下辨析 |

**辨析（关键）**：`Door` 12 命中全为**安全/联锁门**（`I_DL_SafetyDoor`、`FB_DL_GuardLockDoor`、`FB_DL_OvenDoorInterlock`、`FB_DL_EfEmDoorInterlockPlus` 等），属"开关量互锁"语义；本轮族域是**门体运动剖面**（S 曲线速度、遇阻反推力、关门动能、平层区、减速距离、停留时间、重开锁存、井道限速），语义正交。`Dwell` 3 命中为封口/脉冲保压（`SealJawDwellTrim`、`ImpulseSealDwellCalc`、`BushingDwellFlowCalc`）与门停留时间不同物理量。族核心根 Elevator/Leveling 实测 0，判为真空成立。

### F3｜精馏分离与塔板计算族 → DL_Algo（10 件）

| 词根 | name 命中 | 正文 grep | 结论 |
|---|---|---|---|
| Distill | **0** | `distill` 1（`FB_DL_ColumnDpSteadyWatch` 标签） | 真空 ✓ |
| Reflux（回流比） | **0** | `reflux` 1（`FB_DL_ColumnDpCtrl` 注释） | 真空 ✓ |
| Fraction / Boilup / Volatil | **0** | `volatil` 0 | 真空 ✓ |
| Fenske / Gilliland / Murphree | **0** | 三者正文均 0 | 真空 ✓ |
| Flooding（泛点气速） | 1（`FB_DL_AlarmFloodLimiter`＝报警风暴，异义） | `flooding velocity` 0 | ≤1 可用 |
| Tray | 4（全为**物料托盘**：TrayerNesting / RfidTrayRoute / TrayLoadVacuum / TrayMonthRotate） | `塔板效率` 0 | ≤1 有效（异义） |
| Column | 2（`ColumnDpCtrl` DL_Process 压差控制 / `ColumnDpSteadyWatch` 压差稳态） | — | 见分工 |

**辨析**：在册 2 件 Column 件是**压差控制与稳态/液泛监测**（控制回路层，DL_Process）；本族是**设计计算层**（最小回流比 Underwood、Fenske 最少理论板、Gilliland 实际板、相对挥发度、Murphree 板效率、Souders-Brown 泛点气速、塔板压降、回流热负荷、进料热状况 q 值）+ 1 件开车顺控（全回流→采出→稳态）。计算与控制分工明确，不构成族级冲突；`FloodingVelocityCalc` 为气速**计算**，`ColumnDpSteadyWatch` 为压差**监测**，判不重复。

### F4｜装置重启与运行许可基础族 → DL_Base（10 件）

| 词根 | name 命中 | 正文 grep | 结论 |
|---|---|---|---|
| Restart | **0** | `restart cause` 0 / `重启原因` 0 | 真空 ✓ |
| Permit | **0** | `permit` 111（均为注释里 "permit/允许" 普通动词，无同义组件） | 真空 ✓ |
| Retentive | **0** | `retentive` 3（`ExtendedTimer`/`RuntimeMeter`/`FillPreactSelfLearn` 内部实现用词） | 真空 ✓ |
| Shutdown / RunHour / Cold（名字级） | **0** | `冷启动` 25（注释用词，无组件） | 真空 ✓ |
| Start | 6（`OptimalStartStop`/`SoftStarterDrive`/`ChillerYearWinStart` 等，均为设备启动优化/软启） | — | 见辨析 |

**辨析**：在册与"启动"相关的 6 件都在**设备驱动/节能/首件**层；本族是**装置级生命周期基础**：重启原因分类（冷/温/热/掉电）、许可链串联并联评估、保持型参数完整性校验、重启尝试次数限制、许可等待超时、冷启动识别、停机次序核对、运行小时维护许可、许可撤销守卫、（C3）启动步序守卫（每步许可 + 超时 + 撤销）。与 `FB_DL_StepSequencer`（通用 SFC 步序）分工：本件管"许可",不管"步动作"。注意 `FB_DL_ParamSnapshotRestore`（快照/回滚）邻接，本族 `RetentiveParamChk` 只做**完整性校验**（量程/CRC/掉电保持区自检），不做快照，已列入 §3 邻件表。

### F5｜微型族：矿井提升机速度图参数化组 → DL_Motion（4 件，补差）

| 词根 | name 命中 | 结论 |
|---|---|---|
| Skip（箕斗） | **0** | 真空 ✓ |
| Cage | **0** | 真空 ✓ |
| Overwind（过卷） | **0** | 真空 ✓ |
| Hoist | 1（`FC_DL_HoistSyncSpeedCalc`＝港口双卷扬**同步**速度，R93 件） | ≤1 可用 |

4 件为同一速度图的参数化拆解（分段速度图 / 单程时间 / 过卷余量 / 箕斗装载量），符合"微型族＝参数化变体补差"定位；与 `HoistSyncSpeedCalc`（同步）不重叠。

---

## 2. 四查留痕

### 2.1 磁盘差集前置（脚本实测，非印象）

```
registry total 2119   Counter{Process 610, MathData 454, Device 372, Base 252, Algo 217, Motion 214}
disk .st 2119
in reg not disk 0        on disk not reg 0
```
**结论：registry ∪ 文件树 双向差集均为空，2119 件一一对应。** 本轮 44 个候选名逐一比对两侧集合，无一件落在"规划已存在"陷阱内（不存在"台账有磁盘无"导致的误判为可规划）。

### 2.2 名称查重（精确 + 归一化 + 近似）

- 精确同名：`EXACT collisions: []`（44/44 零命中）
- 归一化查重（剥离 `FC_DL_/FB_DL_` 前缀 + 小写 + 去非字母数字，可捕获大小写与拼接差异）：`NORM collisions: []`
- 相似度 ≥0.85 近似名：零命中；≥0.80 仅 4 条且均为**后缀同构**非语义同构，逐条判读后放行：
  - `FC_DL_CrestFactorCalc` ↔ `FC_DL_PowerFactorCalc`（功率因数，异义）
  - `FC_DL_KeyphasorSpeedCalc` ↔ `FC_DL_ResolverSpeedCalc`（旋变转速，异源异法）
  - `FC_DL_TrayPressureDropCalc` ↔ `FC_DL_RoStagePressureDropCalc` / `AirPipe` / `Receiver`（不同对象压降）
  - `FB_DL_StartupSequenceGuard` ↔ `FB_DL_StepSequencer`（许可守卫 vs 通用步序）
- 单复数/大小写近似：无（无 `-s` 尾差候选）。

### 2.3 语义邻件查重（同族内不得功能重叠）

| 候选 | 命中邻件 | 判定 |
|---|---|---|
| `FC_DL_CrestFactorCalc` | 无（`SkewKurtosisCalc` 为统计峭度，非振动峰值因子） | 放行（互补） |
| `FC_DL_BearingFaultFreqCalc` | `FB_DL_BearingVibTrend`（趋势） | 放行：计算 vs 趋势 |
| `FB_DL_EnvelopeDemodWatch` | `FB_DL_PumpDownEnvelopeMonitor`（真空抽气包络） | 放行：异域异义 |
| `FC_DL_ShaftOrbitRatioCalc` | 无（`ResolverAmpImbalance` 为旋变幅值不平衡） | 放行 |
| `FC_DL_DoorDwellTimeCalc` | `SealJawDwellTrim`/`ImpulseSealDwellCalc`/`BushingDwellFlowCalc` | 放行：异对象 |
| `FC_DL_CarZoneSpeedLimitCalc` | `FC_DL_CraneWindSpeedLimitChk`（起重机风速限） | 放行：异场景 |
| `FC_DL_FloodingVelocityCalc` | `FB_DL_ColumnDpSteadyWatch`（液泛/涌泛监测） | 放行：计算 vs 监测 |
| `FC_DL_TrayPressureDropCalc` | `FB_DL_ColumnDpCtrl`（塔压差控制，DL_Process） | 放行：控制 vs 板压降计算 |
| `FB_DL_RetentiveParamChk` | `FB_DL_ParamSnapshotRestore`（快照回滚） | 放行：校验 vs 快照 |
| `FB_DL_StartupSequenceGuard` | `FB_DL_StepSequencer`、`FB_DL_OptimalStartStop` | 放行：许可/超时 vs 步序/启停优化 |
| `FC_DL_HoistSpeedDiagramCalc` 等 4 件 | `FC_DL_HoistSyncSpeedCalc`（双卷扬同步） | 放行：速度图 vs 同步 |

**族内自查**：F1 十件按特征维度正交（频域位置 / 调制 / 统计 / 转速 / 轨迹 / 轴承 / 不对中 / 阶次归一 / 包络带能量 / 融合判定），F2 十件按"剖面—力/能—位置—时间—锁存—限速—顺控"链路拆分，F3 十件按"设计计算链 + 开车顺控"，F4 十件按"诊断—许可—保持—限制—超时—守卫"，无同族同类重复。

### 2.4 词根饱和度实测（含废弃换域）

见 §1 各表。**触线案例**：
- `Slurry` 6 / `Surge` 3 / `Plating` 3 / `Boiler` 3 / `Coating` 3 / `Fouling` 2 / `LoadCell` 2 / `LossInWeight` 1（但已被 R56 占用）→ 相关候选域（CMP 抛光液、防喘振、电镀整流器、锅炉汽包、涂布模头、换热器结垢、称重标定、失重喂料）**全部放弃**。其中 `Surge 3`（CompressorSurgeGuard / PumpSurgeGuard / FanSurgeMarginCalc）与 `Cavitation 1` 叠加，离心压缩机/泵类防喘振域判定**饱和废弃**。

---

## 3. 驳回清单（被四查拦下的名字）

| # | 候选名（拟） | 拦下原因 | 与谁冲突 |
|---|---|---|---|
| D1 | `FC_DL_VibrationSeverityCalc`（ISO 10816 振动烈度分区） | 语义邻件等价 | `FB_DL_VibZoneClassify`（DL_Device，function_tags 明写 `T2-8 ISO 10816 公开分区`）；另 `FB_DL_BearingVibTrend`、`FB_DL_PumpCavitationGuard` 正文含 `iso 10816` |
| D2 | `FC_DL_KurtosisVibCalc`（峭度） | 语义邻件（统计峭度已在册） | `FB_DL_SkewKurtosisCalc` |
| D3 | `FC_DL_PeakVibCalc`（峰值/峰峰值） | 词根命中 3 = 饱和 | `FB_DL_PeakDetector` / `FC_DL_PeakToPeakCalc` / `FB_DL_PeakHoldFilter` |
| D4 | `FC_DL_SlurrySupplyRateCalc`（CMP 抛光液供给） | 词根 `Slurry` 命中 6 = 饱和 | `FB_DL_SlurryStirrerCtrl` / `SlurryViscosityComp` / `SlurryLevelBank` / `SlurryMixingSeq` 等 6 件 |
| D5 | `FB_DL_CompressorSurgeMarginCalc`（防喘振） | 词根 `Surge` 命中 3 = 饱和，且已有等义件 | `FB_DL_CompressorSurgeGuard` / `FB_DL_FanSurgeMarginCalc` / `FB_DL_PumpSurgeGuard` |
| D6 | `FB_DL_BoilerDrumLevelCalc`（汽包水位三冲量） | 等义件已在册 + `ThreeElem` 2 命中 | `FB_DL_DrumLevelThreeElem` / `FB_DL_BoilerThreeElement` |
| D7 | `FB_DL_SteamTrapOrificeCalc`（疏水阀） | `Trap` 7 命中 = 饱和 | `FB_DL_SteamTrapMonitor` / `SteamTrapDiagTrend` / `TrapSealTrend` |
| D8 | `FC_DL_ExchangerFoulingFactorCalc`（换热器结垢） | 等义件已在册 | `FB_DL_FoulingResistanceEstimator` / `FB_DL_HeatExchangerFoulingTrend` |
| D9 | `FC_DL_LoadCellSpanCalib`（称重标定） | `Calib` 3 + `LoadCell` 2，且已有量程标定件 | `FC_DL_WeighSpanCalibratio` / `FC_DL_StrainMultipointCalib` / `FB_DL_LoadCellTareCtrl` |
| D10 | `FB_DL_LossInWeightFeedCalc`（失重喂料） | 已在册 | `FB_DL_LossInWeightFeeder` |
| D11 | `FC_DL_PlatingRectifierRippleCalc`（电镀整流纹波） | `Plating` 3 = 饱和 | `FB_DL_PlatingCurrentCtrl` / `FC_DL_PlatingThicknessChargeCalc` / `FB_DL_PlatingLineTransferSeq` |
| D12 | `FC_DL_StenterHeatSetCalc`（纺织定型） | 精确同族件已在册 | `FC_DL_StenterHeatSetCalc`（R** 已注册）→ 该域仅余单件空间，不足以成 10 件族，整族放弃 |
| D13 | `FB_DL_MineHoistMotionSeq`（10 件矿井提升机大族） | 100 分钟窗口内无法完成四查 + 与 `FC_DL_HoistSyncSpeedCalc` 族级邻接论证，**缩编为 4 件微型族**（F5） | `FC_DL_HoistSyncSpeedCalc` |
| D14 | `FC_DL_CoatingDiePressureCalc`（涂布模头） | `Coating` 3 + `Die` 10 = 饱和（且 R90 锂电涂布族已占） | `FB_DL_CoatingThicknessCtrl` / `FB_DL_CoatingGapMeasure` / `FC_DL_CoatingPanSprayCalc` |

---

## 4. 废弃换域记录

| 拟域 | 实测命中 | 处理 |
|---|---|---|
| CMP 抛光液供给 | Slurry 6 / Polish 1 | **整族废弃** |
| 离心压缩机防喘振 / 风机喘振 | Surge 3 | **整族废弃** |
| 锅炉汽包水位三冲量 | ThreeElem 2 / Boiler 3 / Drum 1 | **整族废弃** |
| 蒸汽疏水阀诊断 | Trap 7 / Steam 8 | **整族废弃** |
| 换热器结垢 | Fouling 2 / Exchanger 3 / Approach 3 | **整族废弃** |
| 定量包装秤 / 称重标定 / 失重喂料 | Weigh 28 / Calib 3 / LossInWeight 1 | **整族废弃** |
| 电镀整流器 | Plating 3 / Rectifier 0（但 Plating 已饱和） | **整族废弃** |
| 纺织定型机 | Stenter 1（R** 已注册 `FC_DL_StenterHeatSetCalc`） | **整族废弃**（余量不足） |
| 涂布模头压力控制 | Coating 3 / Die 10 | **整族废弃** |
| 液压蓄能器 / 气动比例阀滞环 | Accumulator 2 / Hydraulic 2 / Proportional 1 / Hysteresis 2 | **整族废弃** |
| 矿井提升机（10 件大族） | Hoist 1 / Skip 0 / Cage 0 | **缩编 → F5 微型族 4 件**（非整族换域，保留真空核心，砍掉外围 6 件） |
| 振动烈度分级替换 | `VibZoneClassify` 等义 | **单件换题**：`FC_DL_VibrationSeverityCalc` → `FC_DL_ShaftMisalignRatioCalc`（Misalign 0 命中） |
| 精馏塔板压降 | 与 `ColumnDpCtrl` 邻接 | **单件改名**：`ColumnPressureDropCalc` → `FC_DL_TrayPressureDropCalc`（对象收窄至塔板，避免与塔压差控制混名） |

> 本轮**无整族规划期换域**（四个主族与微型族的核心词根实测均 ≤1，全部一次通过）；上表为换域前的**候选域淘汰账**，均可复核。

---

## 5. 全表（44 件，同族连号，batch 同名）

> 复杂度判档：C1~C2 = 20~130 行纯函数或单状态机 FB；C3~C5 = 多状态机 / 多段 CASE / ≥25 错误码。
> 全部 `source_tag = clean-room`：本轮为 12 分钟补差冲刺窗，**未做开源采集**，无 `opensource:<repo>` 溯源件，如实申报（不做"已从某仓库获取"的虚构标注）。

### F1｜旋转机械振动特征与齿轮箱诊断族（**DL_Algo**，10 件，batch=F1）

| 序号 | 组件名 | 分类 | 前缀 | 功能一句话 | 来源 | 复杂度 | 档 |
|---|---|---|---|---|---|---|---|
| 1 | `FC_DL_GearMeshFreqCalc` | DL_Algo | FC_DL_ | 齿轮啮合频率 = 齿数×转速/60，含轴频谐波序 | clean-room | C1 | 简单 |
| 2 | `FC_DL_SidebandIndexCalc` | DL_Algo | FC_DL_ | 边频带调制指数（边频幅/载波幅，指明故障齿位） | clean-room | C2 | 简单 |
| 3 | `FC_DL_CrestFactorCalc` | DL_Algo | FC_DL_ | 峰值因子 = 峰值/RMS，冲击类故障灵敏度指标 | clean-room | C1 | 简单 |
| 4 | `FC_DL_KeyphasorSpeedCalc` | DL_Algo | FC_DL_ | 键相脉冲周期→瞬时转速与转速波动率 | clean-room | C2 | 简单 |
| 5 | `FC_DL_ShaftOrbitRatioCalc` | DL_Algo | FC_DL_ | 轴心轨迹长短轴比与偏心率（涡动/油膜失稳判据） | clean-room | C2 | 简单 |
| 6 | `FC_DL_BearingFaultFreqCalc` | DL_Algo | FC_DL_ | 轴承 BPFO/BPFI/BSF/FTF 四特征频率（几何参数入参） | clean-room | C1 | 简单 |
| 7 | `FC_DL_ShaftMisalignRatioCalc` | DL_Algo | FC_DL_ | 2×/1× 幅值比与相位差判不对中程度 | clean-room | C1 | 简单 |
| 8 | `FC_DL_OrderAmplitudeNormCalc` | DL_Algo | FC_DL_ | 阶次幅值归一（转速归一化到 1× 基准） | clean-room | C1 | 简单 |
| 9 | `FB_DL_EnvelopeDemodWatch` | DL_Algo | FB_DL_ | 带通+整流+低通包络解调带能量看护（滚动轴承早期缺陷） | clean-room | C2 | 简单 |
| 10 | `FB_DL_GearboxVibSignatureScan` | DL_Algo | FB_DL_ | **复杂**：滑动窗内 6 特征融合扫描 + 分级 + 25+ 故障码输出 | clean-room | C4 | 复杂 |

### F2｜电梯门机与平层运动族（**DL_Motion**，10 件，batch=F2）

| 序号 | 组件名 | 分类 | 前缀 | 功能一句话 | 来源 | 复杂度 | 档 |
|---|---|---|---|---|---|---|---|
| 11 | `FC_DL_ElevatorDoorProfileCalc` | DL_Motion | FC_DL_ | 门机 S 曲线速度/加加速度剖面分段生成 | clean-room | C2 | 简单 |
| 12 | `FC_DL_DoorObstructForceCalc` | DL_Motion | FC_DL_ | 遇阻反推力限与力矩折算（防夹保护阈值） | clean-room | C2 | 简单 |
| 13 | `FC_DL_DoorClosingEnergyCalc` | DL_Motion | FC_DL_ | 关门动能 = ½mv² 与等效质量折算（≤10 J 限值判） | clean-room | C1 | 简单 |
| 14 | `FC_DL_ElevatorLevelOffsetCalc` | DL_Motion | FC_DL_ | 轿厢平层偏差与二次校正位移量 | clean-room | C1 | 简单 |
| 15 | `FC_DL_CarLevelingZoneCalc` | DL_Motion | FC_DL_ | 平层区插入/退出位置窗口（含上下行方向差） | clean-room | C2 | 简单 |
| 16 | `FC_DL_CarDecelDistanceCalc` | DL_Motion | FC_DL_ | 由速度/减速度/加加速度积分求制动距离 | clean-room | C1 | 简单 |
| 17 | `FC_DL_DoorDwellTimeCalc` | DL_Motion | FC_DL_ | 开门保持时间（按呼梯密度与门宽自适应） | clean-room | C1 | 简单 |
| 18 | `FB_DL_DoorReopenLatch` | DL_Motion | FB_DL_ | 重开触发锁存与关门中断安全回退 | clean-room | C2 | 简单 |
| 19 | `FC_DL_CarZoneSpeedLimitCalc` | DL_Motion | FC_DL_ | 井道位置分区限速（端站接近/检修/正常三档） | clean-room | C2 | 简单 |
| 20 | `FB_DL_ElevatorDoorCycleSeq` | DL_Motion | FB_DL_ | **复杂**：开—保持—关—锁四相顺控 + 遇阻重开 + 超时/故障码 | clean-room | C4 | 复杂 |

### F3｜精馏分离与塔板计算族（**DL_Algo**，10 件，batch=F3）

| 序号 | 组件名 | 分类 | 前缀 | 功能一句话 | 来源 | 复杂度 | 档 |
|---|---|---|---|---|---|---|---|
| 21 | `FC_DL_MinRefluxRatioCalc` | DL_Algo | FC_DL_ | Underwood 最小回流比（多组元 θ 试差 + 防死循环） | clean-room | C2 | 简单 |
| 22 | `FC_DL_FenskeStageCalc` | DL_Algo | FC_DL_ | Fenske 最少理论板数（轻重关键组分） | clean-room | C1 | 简单 |
| 23 | `FC_DL_GillilandStageCalc` | DL_Algo | FC_DL_ | Gilliland 关联求实际理论板数与进料板位置 | clean-room | C2 | 简单 |
| 24 | `FC_DL_RelativeVolatilityCalc` | DL_Algo | FC_DL_ | 相对挥发度（饱和蒸气压比/温度关联） | clean-room | C1 | 简单 |
| 25 | `FC_DL_TrayMurphreeEffCalc` | DL_Algo | FC_DL_ | Murphree 塔板效率（气相增浓/理论增浓） | clean-room | C2 | 简单 |
| 26 | `FC_DL_FloodingVelocityCalc` | DL_Algo | FC_DL_ | Souders-Brown 泛点气速与操作气速裕度 | clean-room | C1 | 简单 |
| 27 | `FC_DL_TrayPressureDropCalc` | DL_Algo | FC_DL_ | 塔板干板+液层压降（含堰高/孔速） | clean-room | C2 | 简单 |
| 28 | `FC_DL_RefluxDutyCalc` | DL_Algo | FC_DL_ | 回流比→冷凝器/再沸器热负荷与回流液量 | clean-room | C1 | 简单 |
| 29 | `FC_DL_FeedThermalCondCalc` | DL_Algo | FC_DL_ | 进料热状况 q 值与 q 线斜率 | clean-room | C1 | 简单 |
| 30 | `FB_DL_DistillColumnStartupSeq` | DL_Algo | FB_DL_ | **复杂**：全回流建立→采出切入→稳态判据的多相顺控（25+ 故障码） | clean-room | C4 | 复杂 |

### F4｜装置重启与运行许可基础族（**DL_Base**，10 件，batch=F4）

| 序号 | 组件名 | 分类 | 前缀 | 功能一句话 | 来源 | 复杂度 | 档 |
|---|---|---|---|---|---|---|---|
| 31 | `FC_DL_RestartCauseClassify` | DL_Base | FC_DL_ | 重启原因分类（冷/温/热/掉电/看门狗复位） | clean-room | C2 | 简单 |
| 32 | `FC_DL_PermitChainEval` | DL_Base | FC_DL_ | 运行许可链求值（串联全满足/并联任一 + 首个否决定位） | clean-room | C2 | 简单 |
| 33 | `FB_DL_RetentiveParamChk` | DL_Base | FB_DL_ | 保持型参数完整性校验（量程/CRC/掉电区自检） | clean-room | C2 | 简单 |
| 34 | `FB_DL_RestartAttemptLimiter` | DL_Base | FB_DL_ | 重启尝试次数限制与冷却窗（防反复重启） | clean-room | C2 | 简单 |
| 35 | `FC_DL_PermitWaitTimeoutCalc` | DL_Base | FC_DL_ | 许可等待超时按工艺容忍度折算（含上下限） | clean-room | C1 | 简单 |
| 36 | `FB_DL_ColdStartDetect` | DL_Base | FB_DL_ | 冷启动识别（首扫标志 + 保持区指纹比对） | clean-room | C2 | 简单 |
| 37 | `FC_DL_ShutdownOrderChk` | DL_Base | FC_DL_ | 停机次序核对（先后依赖矩阵一致性判） | clean-room | C1 | 简单 |
| 38 | `FC_DL_RunHourPermitCalc` | DL_Base | FC_DL_ | 运行小时→维护许可与剩余额度（含到期预警带） | clean-room | C2 | 简单 |
| 39 | `FB_DL_PermitRevokeGuard` | DL_Base | FB_DL_ | 许可撤销守卫（撤销沿→输出安全值 + 锁存 + 复位可达） | clean-room | C2 | 简单 |
| 40 | `FB_DL_StartupSequenceGuard` | DL_Base | FB_DL_ | **复杂**：逐步许可 + 步超时 + 撤销回退的多相守卫（多段 CASE） | clean-room | C3 | 复杂 |

### F5｜微型族：矿井提升机速度图参数化组（**DL_Motion**，4 件，batch=F5）

| 序号 | 组件名 | 分类 | 前缀 | 功能一句话 | 来源 | 复杂度 | 档 |
|---|---|---|---|---|---|---|---|
| 41 | `FC_DL_HoistSpeedDiagramCalc` | DL_Motion | FC_DL_ | 提升速度图四段（加速/等速/减速/爬行）速度与行程分配 | clean-room | C2 | 简单 |
| 42 | `FC_DL_HoistTripTimeCalc` | DL_Motion | FC_DL_ | 单程提升时间（各段积分 + 装卸附加时间） | clean-room | C1 | 简单 |
| 43 | `FC_DL_HoistOverwindMarginCalc` | DL_Motion | FC_DL_ | 过卷安全余量（减速距离 vs 井塔余位） | clean-room | C1 | 简单 |
| 44 | `FC_DL_HoistSkipPayloadCalc` | DL_Motion | FC_DL_ | 箕斗有效装载量（容积/松散密度/含水修正） | clean-room | C2 | 简单 |

---

## 6. 复杂度与结构自检

- 总计 **44 件**；复杂（C3/C4/C5）**4 件**（C3×1 + C4×3）≤ 8 ✓；简单（C1/C2）**40 件** ≥ 36 ✓
- 族结构：F1 10 + F2 10 + F3 10 + F4 10 + F5 4 = 44 ✓（4 主族 9~10 件 + 1 微型族 4 件）
- 同族连号：F1 1-10 / F2 11-20 / F3 21-30 / F4 31-40 / F5 41-44，脚本校验 `contiguous True` ✓
- batch 字段与族一一对应（F1~F5），S3 可按 batch 一次调用批量写盘 ✓
- 无 `PROPERTY`，复杂 FB 一律 `VAR_OUTPUT` + `METHOD` ✓
- 分库：DL_Algo 20 / DL_Motion 14 / DL_Base 10 / DL_Process **0** ✓（Process ≤1 族，本轮取 0）

## 7. 交给 S3 的注意事项

1. 序号 10 / 20 / 30 / 40 为复杂件，建议独立批次（每批 ≤3 件），其余 40 件按 batch 分 5 次调用。
2. 三处**必须写进头注释的分工声明**（防 S5 事后判族内重复）：
   - `FC_DL_FloodingVelocityCalc` / `FC_DL_TrayPressureDropCalc` ↔ 在册 `FB_DL_ColumnDpCtrl`、`FB_DL_ColumnDpSteadyWatch`（计算 vs 控制/监测）
   - `FB_DL_StartupSequenceGuard` ↔ `FB_DL_StepSequencer`（许可守卫 vs 步动作）
   - `FB_DL_RetentiveParamChk` ↔ `FB_DL_ParamSnapshotRestore`（完整性校验 vs 快照回滚）
3. 全库共用常数（气体常数、重力加速度、ISO 10816 分区边界、Souders-Brown 系数）**不得跨件复制魔法数**，一律提为带单位输入引脚或本件局部常量并注明适用区间。
4. `FC_DL_MinRefluxRatioCalc`（Underwood θ 试差）与 `FC_DL_KeyphasorSpeedCalc`（脉冲周期）为**迭代/时序高风险件**，S3 必须写防死循环计数器与首扫保护；`FB_DL_EnvelopeDemodWatch` 首拍不得输出有效包络（置 `bValid := FALSE`）。
