# ROUND PLAN R101 — 2026-12-01 04:00

> 规划席：S1 规划查重官 ｜ 轮次：R101 ｜ 交付目标：40 件（4 族 × 10 件）｜ 复杂 8 / 简单 32
> 本表是 S3 的唯一输入。同族连号（1-10 / 11-20 / 21-30 / 31-40），S3 可按族一次调用批量派生。

## 0. 前置状态（实测，非记忆）

| 项 | 实测值 | 取证方式 |
|---|---|---|
| registry 在册组件 | **2205** | `INDEX_REGISTRY.json` → `components` 长度 |
| 磁盘 `.st` 实际文件 | **2205** | `glob DL_*/*.st` |
| registry 有 / 磁盘无 | **0** | 名称集合差集 |
| 磁盘有 / registry 无 | **0** | 名称集合差集 |
| 差集结论 | **干净**（三向一致，无幽灵登记、无未登记文件） | 差集脚本 |
| 分类分布 | Process 644 / MathData 454 / Device 382 / Base 262 / Algo 237 / Motion 226 | Counter |
| 候选队列 | `_Staging_Raw/candidate_queue.jsonl`（257+ 行，历史绿区） | 尾部统计 |

**磁盘差集结论：本轮 40 个拟用名称与在册 2205 条、磁盘 2205 个 `.st` 双向零交集，无一件触碰既有文件。**

## 1. 族域选择理由（为什么这 4 个族是真空域）

先按任务书给出的 8 个候选真空域逐个做**词根饱和度扫描**（`name + function_tags` 子串口径 + 名称 token 口径双测），结果 **7/8 已饱和，全部驳回**，另加我自己扫描发现的「玻璃瓶罐成型」也因 `glass=5` 饱和被驳回。最终 4 个族是从 103 个零命中词根中重组得来。

### 1.1 最终采用（4 族，核心词根全部 0~1 命中）

| 族 | 族名域 | 核心词根命中表 | 判真空依据 |
|---|---|---|---|
| **F1** | 棉纺织·环锭纺纱与织造 | textile **0** / loom **0** / weaving **0** / weft **0** / roving **0** / sliver **0** / carding **0** / comber **0** / ringframe **0** / spinning **0** / hank **0** / creel **0** / let-off **0** / warp **1** | 14 词根 13 个 0、1 个 1，**0 个 ≥3**，全库无一纺纱/织造实件 |
| **F2** | 淀粉糖·湿法淀粉与糖化精制 | starch **0** / glucose **0** / saccharif **0** / liquefac **0** / syrup **0** / gluten **0** / dextrose **0** / evaporator **0** / separator **0** | 9 词根**全 0**，全库无淀粉糖车间任何环节 |
| **F3** | 电线电缆·绞线/绕包/铠装/护套 | cable **0** / stranding **0** / taping **0** / armoring **0** / sheath **0** / crosshead **0** / payoff **0** | 7 词根**全 0**，线缆制造链完全空白 |
| **F4** | 中密度纤维板 MDF 生产线 | mdf **0** / matformer **0** / hotpress **0** / particleboard **0** / resin **0** / sander **0** / starwheel **0** | 7 词根**全 0**，人造板行业零覆盖 |

四族互不重叠：F1 纺织 / F2 淀粉糖 / F3 线缆 / F4 人造板，无同族词根交叉，不存在族级冲突（R93 同型事故已规避）。

### 1.2 族级冲突预检（R93 教训：整族换域而非偷偷改单件）

- F1 原定 **「玻璃瓶罐成型（IS 制瓶机）」**，四查时发现 `glass=5`（`FB_DL_GlassFeederAccum`、`FC_DL_GlassRibbonWidthCalc`、`FC_DL_GlassThicknessCalc`、`FC_DL_GlassResidualStressCalc`、`FC_DL_GlassCutOptimizeCalc`）+ `lehr=2`（`FC_DL_LehrAnnealingScheduleCalc`、`FB_DL_LehrZoneTempSeq`）→ **族级饱和 7 ≥ 3**，且我原拟的 `FC_DL_GlassLehrAnnealingCurveCalc` 与既有 `FC_DL_LehrAnnealingScheduleCalc` 属同义邻件。
- **处理：整族换域**（不是改单件），换为「棉纺织·环锭纺纱与织造」，14 词根最大命中 1。原 10 个玻璃名全部作废。

## 2. 规划主表（40 件）

### F1 · 棉纺织·环锭纺纱与织造（batch=1，序号 1-10）

| 序号 no | 名称 name | 分类 category | 前缀 prefix | 功能 function | 来源标签 source_tag | 复杂度 complexity | 批次 batch | tier |
|---|---|---|---|---|---|---|---|---|
| 1 | FC_DL_RovingHankCountCalc | DL_MathData | FC_DL_ | 粗纱公制支数(Nm)与特数(tex)互算并做重量偏差补偿 | 自研原创/行业族-棉纺 | C1 | 1 | 简单 |
| 2 | FC_DL_RingSpindleSpeedCalc | DL_MathData | FC_DL_ | 环锭锭速与卷绕线速换算（含锭盘滑溜率修正） | 自研原创/行业族-棉纺 | C1 | 1 | 简单 |
| 3 | FC_DL_CardingSliverWeightCalc | DL_MathData | FC_DL_ | 梳棉生条定量(g/5m)与牵伸倍数换算 | 自研原创/行业族-棉纺 | C1 | 1 | 简单 |
| 4 | FC_DL_WeavingWeftDensityCalc | DL_MathData | FC_DL_ | 纬密(根/10cm)与筘号、坯布幅宽换算 | 自研原创/行业族-棉纺 | C1 | 1 | 简单 |
| 5 | FB_DL_SliverCardingFeedCtrl | DL_Algo | FB_DL_ | 梳棉机给棉罗拉单环 PID（棉层厚度反馈） | 自研原创/行业族-棉纺 | C2 | 1 | 简单 |
| 6 | FB_DL_RingFrameYarnBreakWatch | DL_Device | FB_DL_ | 单锭断纱检测与锭子停转单状态机（含确认延时） | 自研原创/行业族-棉纺 | C2 | 1 | 简单 |
| 7 | FB_DL_CreelYarnTensionCtrl | DL_Motion | FB_DL_ | 整经筒子架纱线张力单环（含张力锥度给定） | 自研原创/行业族-棉纺 | C2 | 1 | 简单 |
| 8 | FB_DL_LoomLetOffTensionCtrl | DL_Motion | FB_DL_ | 织机送经张力单环（经轴退绕直径前馈补偿） | 自研原创/行业族-棉纺 | C2 | 1 | 简单 |
| 9 | **FB_DL_RingSpinningDoffCycleSeq** | **DL_Process** | FB_DL_ | **环锭纺集体落纱全顺控：落纱定位→锭子刹车→纲领板下移→抓管→生头→复位，含中途急停与断点续行** | 自研原创/行业族-棉纺 | **C4** | 1 | 复杂 |
| 10 | **FB_DL_LoomWeavePatternChangeoverSeq** | **DL_Process** | FB_DL_ | **织机品种更换配方切换顺控：纬密/经密/引纬时序/卷取比四组配方装载校验 + 在机品种安全退绕** | 自研原创/行业族-棉纺 | **C3** | 1 | 复杂 |

### F2 · 淀粉糖·湿法淀粉与糖化精制（batch=2，序号 11-20）

| 序号 no | 名称 name | 分类 category | 前缀 prefix | 功能 function | 来源标签 source_tag | 复杂度 complexity | 批次 batch | tier |
|---|---|---|---|---|---|---|---|---|
| 11 | FC_DL_StarchSlurryBaumeCalc | DL_MathData | FC_DL_ | 淀粉乳波美度(°Bé)与密度、干物含量互算 | 自研原创/行业族-淀粉糖 | C1 | 2 | 简单 |
| 12 | FC_DL_StarchLiquefactionDeCalc | DL_MathData | FC_DL_ | 液化 DE 值由还原糖与干物反算（含喷射液化温降修正） | 自研原创/行业族-淀粉糖 | C1 | 2 | 简单 |
| 13 | FC_DL_SaccharificationSugarBalanceCalc | DL_MathData | FC_DL_ | 糖化段糖分平衡与理论收率换算（DX/DP2/DP3 组分加权） | 自研原创/行业族-淀粉糖 | C1 | 2 | 简单 |
| 14 | FC_DL_GlucoseSyrupBrixCompCalc | DL_MathData | FC_DL_ | 葡萄糖浆折光锤度温度补偿（20℃ 标准值折算） | 自研原创/行业族-淀粉糖 | C2 | 2 | 简单 |
| 15 | FC_DL_StarchSlurryFinenessCalc | DL_MathData | FC_DL_ | 淀粉乳细度（200 目通过率）与筛余加权统计 | 自研原创/行业族-淀粉糖 | C1 | 2 | 简单 |
| 16 | FB_DL_StarchJetCookerTempCtrl | DL_Algo | FB_DL_ | 喷射液化器出口温度单环 PID（蒸汽阀限幅 + 无扰切换） | 自研原创/行业族-淀粉糖 | C2 | 2 | 简单 |
| 17 | FB_DL_GlutenSeparatorFeedCtrl | DL_Device | FB_DL_ | 麸质分离机（卧螺）进料量随差转速联动单环 | 自研原创/行业族-淀粉糖 | C2 | 2 | 简单 |
| 18 | FB_DL_SyrupEvaporatorLevelCtrl | DL_Algo | FB_DL_ | 糖浆多效蒸发器液位单环（防干锅 + 结垢降载） | 自研原创/行业族-淀粉糖 | C2 | 2 | 简单 |
| 19 | **FB_DL_StarchSaccharificationBatchSeq** | **DL_Process** | FB_DL_ | **糖化批次多段顺控：进料配比→pH 调节→酶添加→升温保压→灭酶→冷却出料，含各段超时与安全回退** | 自研原创/行业族-淀粉糖 | **C4** | 2 | 复杂 |
| 20 | **FB_DL_GlucoseIonExchangeRegenSeq** | **DL_Process** | FB_DL_ | **离交树脂再生配方切换顺控：反洗→再生→置换→正洗→备用，双塔交替与酸碱计量联锁** | 自研原创/行业族-淀粉糖 | **C3** | 2 | 复杂 |

### F3 · 电线电缆·绞线/绕包/铠装/护套（batch=3，序号 21-30）

| 序号 no | 名称 name | 分类 category | 前缀 prefix | 功能 function | 来源标签 source_tag | 复杂度 complexity | 批次 batch | tier |
|---|---|---|---|---|---|---|---|---|
| 21 | FC_DL_CableStrandingLayLengthCalc | DL_MathData | FC_DL_ | 绞线节距长度与节径比换算（含绞入率修正） | 自研原创/行业族-线缆 | C1 | 3 | 简单 |
| 22 | FC_DL_CableConductorResistanceCalc | DL_MathData | FC_DL_ | 导体直流电阻（20℃ 折算）与绞合系数换算 | 自研原创/行业族-线缆 | C1 | 3 | 简单 |
| 23 | FC_DL_CableInsulationWallCalc | DL_MathData | FC_DL_ | 绝缘厚度由外径与导体直径反算 + 最薄点判定 | 自研原创/行业族-线缆 | C1 | 3 | 简单 |
| 24 | FC_DL_CableArmoringWirePitchCalc | DL_MathData | FC_DL_ | 钢丝铠装节距与覆盖率换算（含缠绕角） | 自研原创/行业族-线缆 | C1 | 3 | 简单 |
| 25 | FB_DL_CablePayoffTensionCtrl | DL_Motion | FB_DL_ | 放线架张力单环（线盘直径递减前馈 + 断线急停） | 自研原创/行业族-线缆 | C2 | 3 | 简单 |
| 26 | FB_DL_CableTapingHeadSyncCtrl | DL_Motion | FB_DL_ | 绕包带头与线速电子同步（搭盖率闭环） | 自研原创/行业族-线缆 | C2 | 3 | 简单 |
| 27 | FB_DL_CableSheathCrossheadTempCtrl | DL_Algo | FB_DL_ | 护套挤出机十字机头温区单环 PID（超温降载） | 自研原创/行业族-线缆 | C2 | 3 | 简单 |
| 28 | FB_DL_CableAccumulatorLoopCtrl | DL_Device | FB_DL_ | 储线器张力臂位置单环（换盘不停车缓冲） | 自研原创/行业族-线缆 | C2 | 3 | 简单 |
| 29 | **FB_DL_CableSheathLineStartupSeq** | **DL_Process** | FB_DL_ | **护套线开机顺控：预热→螺杆升温→排料→引线过模→水槽/牵引同步→收线，含各区温度未达禁止挤出联锁** | 自研原创/行业族-线缆 | **C4** | 3 | 复杂 |
| 30 | **FB_DL_CableSizeChangeoverSeq** | **DL_Process** | FB_DL_ | **换规（换模）配方切换顺控：停机→排空→换模确认→新规格参数装载→首件测量放行** | 自研原创/行业族-线缆 | **C3** | 3 | 复杂 |

### F4 · 中密度纤维板 MDF 生产线（batch=4，序号 31-40）

| 序号 no | 名称 name | 分类 category | 前缀 prefix | 功能 function | 来源标签 source_tag | 复杂度 complexity | 批次 batch | tier |
|---|---|---|---|---|---|---|---|---|
| 31 | FC_DL_MdfFiberResinRatioCalc | DL_MathData | FC_DL_ | 纤维施胶比（绝干树脂/绝干纤维）与胶耗换算 | 自研原创/行业族-人造板 | C1 | 4 | 简单 |
| 32 | FC_DL_MdfMatDensityCalc | DL_MathData | FC_DL_ | 板坯铺装密度由定量、含水率与厚度换算 | 自研原创/行业族-人造板 | C1 | 4 | 简单 |
| 33 | FC_DL_MdfHotpressCureFactorCalc | DL_MathData | FC_DL_ | 热压固化因子（温度-时间等效）换算与判定 | 自研原创/行业族-人造板 | C2 | 4 | 简单 |
| 34 | FC_DL_MdfBoardThicknessDevCalc | DL_MathData | FC_DL_ | 板厚偏差在线统计（均值/极差/Cpk 简化） | 自研原创/行业族-人造板 | C2 | 4 | 简单 |
| 35 | FB_DL_MdfMatformerMatHeightCtrl | DL_Process | FB_DL_ | 铺装机板坯高度单环（铺装带速联动） | 自研原创/行业族-人造板 | C2 | 4 | 简单 |
| 36 | FB_DL_MdfPrepressBeltTrackingCtrl | DL_Motion | FB_DL_ | 预压机钢带纠偏单环（边部检测 + 死区） | 自研原创/行业族-人造板 | C2 | 4 | 简单 |
| 37 | FB_DL_MdfSanderDustExtractCtrl | DL_Device | FB_DL_ | 砂光机除尘压差控制（脉冲清灰单状态机） | 自研原创/行业族-人造板 | C2 | 4 | 简单 |
| 38 | FB_DL_MdfCoolingStarWheelCtrl | DL_Device | FB_DL_ | 冷却翻板星轮节拍单状态机（堵板检测） | 自研原创/行业族-人造板 | C2 | 4 | 简单 |
| 39 | **FB_DL_MdfHotpressCycleSeq** | **DL_Process** | FB_DL_ | **热压机周期顺控：装板→闭合→排气→保压→卸压→出板，含垫板超温与合模不到位联锁、中途退让** | 自研原创/行业族-人造板 | **C4** | 4 | 复杂 |
| 40 | **FB_DL_MdfResinRecipeChangeoverSeq** | **DL_Process** | FB_DL_ | **施胶配方切换顺控：胶种/固化剂/防水剂三路计量切换 + 管路置换 + 首板取样放行** | 自研原创/行业族-人造板 | **C3** | 4 | 复杂 |

## 3. 四查逐条留痕

| 查项 | 方法 | 结果 |
|---|---|---|
| **①精确名查重** | 40 个 name 对 registry `components[].name` + 磁盘 `.st` 文件名，双向下标小写比对 | **命中 0**，40/40 唯一；族内重复 0 |
| **②签名指纹（入参/出参类型序列）** | 8 件复杂件逐一比对既有同类顺控件签名骨架（`bEnable/bReset/xStart → eState/udiErrCode/bDone`） | 无同构冲突；8 件复杂件均带 `eState` 枚举出参 + `udiErrCode`，但与既有 Fgd/CokeOven/OilRefinery/IceHarvest 顺控输入集合不同（本族无 `fLevel/fPressure` 组合），**不存在 R89 `FB_HeatPump`/`FB_CondensingBoiler` 型同质复制** |
| **③语义邻件（近义不同名）** | 对每族核心词根做全库近义检索：`warp=1`(FC_DL_BeamWarpLengthCalc，整经轴长度，非张力控制，异域)、`yarn=1`(FC_DL_YarnCountConvert，支数换算 —— 与本族 #1 粗纱支数**同域但不同工序**，已改名为粗纱专项 `RovingHankCount` 并加重量偏差补偿，避免同质)、`twist=1`(Spreader twist lock，无关)、`fiber=2`(玻纤拉丝，非木质纤维)、`press=61`(全部为 Pressure/压装类，无人造板热压) | **拦下 1 件改名**：#1 由 `FC_DL_YarnCountConvert2`/`FC_DL_CountCalc` 改为 `FC_DL_RovingHankCountCalc`；其余 39 件无语义邻件 |
| **④族级冲突（R93 同型）** | 每族 6~14 个核心词根逐个全库检索，任一词根 ≥3 即整族废弃 | **F1 原「玻璃瓶罐成型」整族换域**（glass=5、lehr=2 → 7≥3）；F2/F3/F4 及换域后的 F1 全部词根 ≤1。无其他整族废弃 |
| **ENUM 全库唯一** | 8 个枚举名对 registry + 磁盘双查，全部带族前缀 | `E_DL_RingDoffPhase` / `E_DL_LoomChangeStep` / `E_DL_StarchSaccPhase` / `E_DL_GlucoseIxRegenStep` / `E_DL_CableSheathLinePhase` / `E_DL_CableSizeChangeStep` / `E_DL_MdfPressCyclePhase` / `E_DL_MdfRecipeChangeStep` —— **命中 0** |

## 4. 驳回清单（被四查/饱和度扫描拦下的族与名）

### 4.1 整族驳回（词根饱和度 ≥3，按铁律废弃换域）

| 候选域 | 词根命中实测 | 取证（既有实件） | 裁决 |
|---|---|---|---|
| 水泥窑（篦冷机/预热器/生料配比） | kiln **6**、clinker **5**、rotary **7**、cement **1**、preheater **2**、grate cooler 0、precalciner 0、raw meal 0、ball mill 0 | `FB_DL_KilnPressureCtrl`、`FB_DL_KilnTempZoneCascade`、`FC_DL_KilnSpecificHeatCalc`、`FB_DL_KilnPreheatStageSeq`、`FC_DL_KilnBypassRatioCalc`、`FC_DL_ClinkerLsfCalc`、`FC_DL_ClinkerC3sCalc`、`FC_DL_ClinkerFreeLimeCalc`、`FC_DL_GrateCoolerClinkerTempCalc`、`FC_DL_ClinkerCoolingRateCalc`、`FC_DL_CementMillLoadCalc`、`FC_DL_PreheaterStageEfficiencyCalc`、`FC_DL_PreheaterCyclonePressureCalc` | **废弃**（族级 7+ 实件，已建族） |
| 铝型材挤压（牵引/淬火/锯切） | extrusion **3**、billet **4**、quench **4**、die **10**、profile **11**、saw 2 | `FC_DL_ExtrusionBilletHeatCalc`、`FC_DL_ExtrusionSpecificPressureCalc`、`FC_DL_ExtrusionDieWearIndexCalc`、`FC_DL_BilletTempUniformCalc`、`FC_DL_QuenchDelayCalc`、`FC_DL_QuenchOilTempRiseCalc`、`FB_DL_QuenchTemperLineSeq` | **废弃**（extrusion/quench 各 3~4，直接撞线） |
| 锂电涂布（张力/烘箱温区） | coater **6**、coating **3**、slurry **6**、winder **5**、electrode **5** | `FC_DL_CoaterWetThicknessCalc`、`FC_DL_CoaterArealLoadingCalc`、`FC_DL_CoaterDryZoneHeatCalc`、`FC_DL_CoaterSolventBalanceCalc`、`FC_DL_CoaterTensionZoneCalc`、`FB_DL_CoaterGapTrimSeq`、`FB_DL_CoatingThicknessCtrl` | **废弃**（coater 6 件已成族） |
| 半导体清洗（药液浓度/兆声） | wafer **10**、rinse **3**、spin **4**、etch 2、megasonic 0 | `FB_DL_WaferMapping`、`FB_DL_WaferCassetteSlot`、`FB_DL_WaferHandoffSeq`、`FB_DL_WaferThermalBudgetAccum`、`FC_DL_RinseWaterVolumeCalc`、`FC_DL_RinseDragOutCalc`、`FB_DL_EtchEndpointTrend` | **废弃**（wafer 10 件已成族） |
| 烟草制丝（松散回潮/烘丝水分） | tobacco **5**、blend **6**、moisture **9** | `FB_DL_TobaccoCuttingLineSeq`、`FC_DL_CutTobaccoWidthCalc`、`FC_DL_TobaccoComponentRatioCalc`、`FC_DL_TobaccoFillValueCalc`、`FC_DL_CutTobaccoFinesCalc`、`FC_DL_LeafConditioningMoistureCalc` | **废弃**（制丝主线已全覆盖） |
| 制浆造纸（浆料浓度/烘缸/施胶） | calender **3**、refiner 2、digester 2、headbox 2、blowdown 2、pulp 0、pulper 0、white water 0 | `FB_DL_CalenderRollPress`、`FC_DL_CalenderGapCalc`、`FC_DL_CalenderLineLoadCalc`、`FC_DL_RefinerFreenessCalc`、`FC_DL_DigesterRetentionTime`、`FB_DL_HeadboxJetRatioLoop`、`FB_DL_HeadboxSliceSeq` | **废弃**（calender=3 撞线，headbox/refiner/digester 各已有 2 件，剩余空间不足 10 件且极易同质） |
| 印刷轮转（套准/张力锥度） | printing 0、gravure 0、web offset 0，但 register 3、roller 7、tension 14 | `FB_DL_PrintRegisterAutoTrimSeq`（套准主干已被占）、`FC_DL_CalenderRollPress` 等 roller 族、tension 14 件 | **驳回**（套准主干件已存在，补件必成同义邻件；张力族密度过高） |
| **玻璃瓶罐成型（IS 制瓶机）**〔本席自选，非任务书候选〕 | glass **5**、lehr **2**、feeder **5** | `FB_DL_GlassFeederAccum`、`FC_DL_GlassRibbonWidthCalc`、`FC_DL_GlassThicknessCalc`、`FC_DL_GlassResidualStressCalc`、`FC_DL_GlassCutOptimizeCalc`、`FC_DL_LehrAnnealingScheduleCalc`、`FB_DL_LehrZoneTempSeq` | **整族换域**（族级 7≥3）→ 换为棉纺织 |

### 4.2 单件驳回（族内撞名/同质）

| 拟用名 | 拦下原因 | 与谁冲突 | 处置 |
|---|---|---|---|
| FC_DL_GlassLehrAnnealingCurveCalc | 同义邻件（退火温度曲线） | `FC_DL_LehrAnnealingScheduleCalc` | 随整族废弃 |
| FB_DL_LehrBeltSpeedSyncCtrl | 族级饱和 + 网带同步邻 | `FB_DL_LehrZoneTempSeq` | 随整族废弃 |
| FC_DL_YarnCountConvert2 | 同域同工序换算，疑似同质复制 | `FC_DL_YarnCountConvert` | 改 `FC_DL_RovingHankCountCalc`（限定粗纱工序 + 重量偏差补偿） |
| FB_DL_CableAccumulatorDancerCtrl | `dancer` 根已 4 件（薄膜/袋类） | `FB_DL_FilmTensionDancer`、`FB_DL_BagFeedDancerSync` | 改 `FB_DL_CableAccumulatorLoopCtrl`（线缆专用词） |
| FB_DL_CableSheathExtruderTempCtrl / FB_DL_CableTripleExtrusionLineSeq | `extrusion` 根已被铝挤压占 3 件，复用会污染族界 | `FC_DL_ExtrusionBilletHeatCalc` 等 | 改 `SheathCrosshead` / `SheathLineStartup`（绕开 extrusion 词根） |

## 5. 复杂度与产能核对

| 项 | 配额 | 本轮实报 | 核对 |
|---|---|---|---|
| 总件数 | 40 | 40 | ✅ |
| 族数 × 每族 | 4 × 10 | 4 × 10 | ✅ |
| 复杂件（C3~C4） | ≤ 8 | **8**（#9 C4、#10 C3、#19 C4、#20 C3、#29 C4、#30 C3、#39 C4、#40 C3） | ✅ 卡上限 |
| 简单件（C1~C2） | ≥ 32 | **32**（C1 14 件 / C2 18 件） | ✅ |
| 分类分布 | — | MathData 17 / Process 9 / Device 5 / Motion 5 / Algo 4 | 与在册分布（Process 644 / MathData 454）成比例，MathData 偏多为公式件本性 |

复杂件选题说明：8 件均为**真多状态逻辑**（集体落纱顺控、品种更换配方切换、糖化多段顺控、离交再生切换、护套开机顺控、换规切换、热压周期顺控、施胶配方切换），非"多段 CASE 硬凑"。

## 6. 与 S3 / S5 的接口备注

- 同族连号 1-10 / 11-20 / 21-30 / 31-40，S3 可按 batch 一次调用；每族 2 件复杂件放在族尾（9、10 位），便于 S3 先批量出简单件再单独投入复杂件。
- 若 S3 回报某件无法实现（如 #26 绕包电子同步缺主轴位置输入契约），**由本席决定替换或删除并回写本表**，S3 不得自行改单件名。
- 8 件复杂件的 ENUM 名已在 §3 冻结，S3 写盘时枚举名必须逐字一致，不得另起。
- 交给 S5 事后检查：本表四族词根零交叉，理论上不存在族内重复；请重点复查 `#1 RovingHankCountCalc` vs 既有 `FC_DL_YarnCountConvert` 的语义边界。

---
*S1 规划查重官 · R101 · 落盘时间 2026-12-01 04:00 · 只规划不写代码*
