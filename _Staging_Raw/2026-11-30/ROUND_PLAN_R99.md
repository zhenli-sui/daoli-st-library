# R99 补差冲刺轮规划表（S1 规划席 · 2026-11-30）
## 1 磁盘差集｜registry 2161 = 磁盘 .st 2161 = JSONL 2200 三方一致；44 个规划名全库精确名+子串扫描 0 撞名，差集排除 0。
## 2 族域与词根饱和度实测（阈值≥3 废弃）
A 石灰石-石膏湿法脱硫 FGD（DL_Process）：limestone/gypsum/so2/fgd/absorber/sulfite/misteliminator 全 0；scrubber 2、slurry 4 → 弃用该两词。真空域 ✔
B 焦化推焦/干熄焦（DL_Process）：cokeoven/coking/cdq/byproduct/coalblend 全 0；quench 4（属热处理域）→ 弃用，改 CDQ 表述。真空域 ✔
C 油脂浸出与精炼（DL_Process）：oilseed/hexane/degum/bleaching/deodorizer/winterization/expeller/oilrefin 全 0；refin 1（制浆异域）。真空域 ✔
D 制冰机/片冰与蓄冰（DL_Device）：flakeice/icemaker/iceharvest/icestorage/icesheet 等 9 词根全 0；freeze 4、ice 18（Device/Backlash 误捕）→ 全用复合词。真空域 ✔
备胎：垃圾焚烧炉排（incinerat/waste/ashhandl 0）本轮未启用。
## 3 四查结论｜①精确名 44/44 全库 0 命中；②签名指纹：纯函数 (fIn,eOut) 与 ENUM+CASE 状态机两型，族内互异、跨库无同型同参对（LiquidGasRatio/ReagentDose/Approach 三邻型已避让）；③语义邻件：refin×1（制浆异域）、feedrate×1（potline 异域）、OvenDoorInterlock（联锁≠热损）均 <3 且异域，保留留痕；④族级冲突：四族互不重叠、与在册 R90~R92 的 16 个垂直族零重叠，0 族级废弃、0 整族换域。
## 4 取源说明｜垂直族开源实测 0 命中（延续 R88~R94 七轮先例）；候选队列 318 条（绿 235/黄 83）逐名核查无 FGD/焦化/油脂/制冰相关绿区件 → 取源降级为 ROADMAP 垂直域规划 + self 模板派生，如实申报非开源溯源。
## 5 分档与批次｜44 = 复杂 4（C4×4，每族 1 顺控 FB）+ 简单 40（C1×29/C2×11），满足复杂≤8、简单≥36；批次 R99-A(1~10)/R99-A2(11~14，与族 A 同族 SO2 衡算微型参数化 4 件)/R99-B(15~24)/R99-C(25~34)/R99-D(35~44)，族内连号供 S3 批量写盘。
## 6 计划总表（序号｜组件名｜分类｜前缀｜功能一句话｜来源｜复杂度｜批次｜档）
1｜FC_DL_LimestoneDissolutionCalc｜DL_Process｜FC_DL_｜石灰石浆液溶解速率（温度/pH/粒径修正）｜self:template-derive｜C1｜R99-A｜简单
2｜FC_DL_So2RemovalEffCalc｜DL_Process｜FC_DL_｜进出口 SO2 求脱硫效率｜self:roadmap-vertical｜C1｜R99-A｜简单
3｜FC_DL_CaSulfurMolarRatioCalc｜DL_Process｜FC_DL_｜钙硫摩尔比（CaCO3 投加/SO2 负荷）｜self:roadmap-vertical｜C1｜R99-A｜简单
4｜FC_DL_GypsumQualityIndexCalc｜DL_Process｜FC_DL_｜石膏品质综合指数（含水/纯度/氯加权）｜self:template-derive｜C2｜R99-A｜简单
5｜FC_DL_AbsorberPhTrimCalc｜DL_Process｜FC_DL_｜吸收塔 pH 死区+斜率修正输出｜self:template-derive｜C1｜R99-A｜简单
6｜FC_DL_MistEliminatorDpCalc｜DL_Process｜FC_DL_｜除雾器压差结垢趋势折算｜self:template-derive｜C1｜R99-A｜简单
7｜FC_DL_OxidationAirRatioCalc｜DL_Process｜FC_DL_｜氧化风量/理论需氧比｜self:template-derive｜C1｜R99-A｜简单
8｜FC_DL_SulfiteOxidationRateCalc｜DL_Process｜FC_DL_｜亚硫酸盐氧化率（烟气 O2 富余折算）｜self:template-derive｜C2｜R99-A｜简单
9｜FC_DL_FgdWasteWaterBalanceCalc｜DL_Process｜FC_DL_｜脱硫废水量衡算（氯离子平衡）｜self:template-derive｜C2｜R99-A｜简单
10｜FB_DL_FgdAbsorberLevelSeq｜DL_Process｜FB_DL_｜吸收塔液位与石膏排浆顺控（多状态机 C4）｜self:roadmap-vertical｜C4｜R99-A｜复杂
11｜FC_DL_FgdInletSo2LoadCalc｜DL_Process｜FC_DL_｜入口 SO2 负荷折算（标态干基）｜self:template-derive｜C1｜R99-A2｜简单
12｜FC_DL_FgdOutletSo2LoadCalc｜DL_Process｜FC_DL_｜出口 SO2 负荷折算（同族参数化）｜self:template-derive｜C1｜R99-A2｜简单
13｜FC_DL_FgdRemovalMarginCalc｜DL_Process｜FC_DL_｜排放裕度（限值-出口实测）｜self:template-derive｜C1｜R99-A2｜简单
14｜FC_DL_LimestoneFeedRateCalc｜DL_Process｜FC_DL_｜石灰石给料速率（SO2 负荷联动）｜self:template-derive｜C1｜R99-A2｜简单
15｜FC_DL_CokeOvenHeatBalanceCalc｜DL_Process｜FC_DL_｜焦炉供热热平衡（煤气耗/热损）｜self:roadmap-vertical｜C2｜R99-B｜简单
16｜FC_DL_CokingTimeEstimateCalc｜DL_Process｜FC_DL_｜结焦时间估算（炉宽/火道温度回归）｜self:template-derive｜C2｜R99-B｜简单
17｜FC_DL_OvenPushForceCalc｜DL_Process｜FC_DL_｜推焦电流折算推焦阻力指数｜self:template-derive｜C1｜R99-B｜简单
18｜FC_DL_CdqHeatRecoveryCalc｜DL_Process｜FC_DL_｜干熄焦热回收率（循环气体显热）｜self:template-derive｜C1｜R99-B｜简单
19｜FC_DL_CokeBulkDensityCalc｜DL_Process｜FC_DL_｜焦炭堆密度换算（含水修正）｜self:template-derive｜C1｜R99-B｜简单
20｜FC_DL_CokeOvenDoorLossCalc｜DL_Process｜FC_DL_｜焦炉炉门散热损失估算｜self:template-derive｜C1｜R99-B｜简单
21｜FC_DL_CokeReactivityCriCalc｜DL_Process｜FC_DL_｜焦炭反应性 CRI 指数计算｜self:template-derive｜C2｜R99-B｜简单
22｜FC_DL_CoalBlendMoistureCalc｜DL_Process｜FC_DL_｜配煤加权水分｜self:template-derive｜C1｜R99-B｜简单
23｜FC_DL_ByproductGasYieldCalc｜DL_Process｜FC_DL_｜荒煤气产率（吨煤折算）｜self:template-derive｜C1｜R99-B｜简单
24｜FB_DL_CokeOvenPushSeq｜DL_Process｜FB_DL_｜推焦-装煤-平煤顺序控制（多状态机 C4）｜self:roadmap-vertical｜C4｜R99-B｜复杂
25｜FC_DL_OilSeedExtractionYieldCalc｜DL_Process｜FC_DL_｜浸出出油率（粕残油反算）｜self:roadmap-vertical｜C1｜R99-C｜简单
26｜FC_DL_HexaneResidualChk｜DL_Process｜FC_DL_｜溶剂残留限值判别（带迟滞）｜self:template-derive｜C2｜R99-C｜简单
27｜FC_DL_DegumPhosAcidDoseCalc｜DL_Process｜FC_DL_｜脱胶磷酸投加量（磷含量联动）｜self:template-derive｜C1｜R99-C｜简单
28｜FC_DL_BleachingEarthDoseCalc｜DL_Process｜FC_DL_｜白土投加量（色泽/FFA 联动）｜self:template-derive｜C1｜R99-C｜简单
29｜FC_DL_DeodorizerSteamCalc｜DL_Process｜FC_DL_｜脱臭汽提蒸汽耗量｜self:template-derive｜C1｜R99-C｜简单
30｜FC_DL_OilFfaNeutralizationCalc｜DL_Process｜FC_DL_｜游离脂肪酸中和碱液量｜self:template-derive｜C1｜R99-C｜简单
31｜FC_DL_WinterizationTempCalc｜DL_Process｜FC_DL_｜冬化结晶目标温度（冷却速率联动）｜self:template-derive｜C2｜R99-C｜简单
32｜FC_DL_OilRefiningLossCalc｜DL_Process｜FC_DL_｜精炼综合损耗率｜self:template-derive｜C1｜R99-C｜简单
33｜FC_DL_ExpellerPressPowerCalc｜DL_Process｜FC_DL_｜压榨机比功耗（吨料电耗）｜self:template-derive｜C1｜R99-C｜简单
34｜FB_DL_OilRefineryBatchSeq｜DL_Process｜FB_DL_｜脱胶-脱酸-脱色-脱臭批次顺控（多状态机 C4）｜self:roadmap-vertical｜C4｜R99-C｜复杂
35｜FC_DL_FlakeIceCapacityCalc｜DL_Device｜FC_DL_｜片冰机制冰能力（环境/水温修正）｜self:roadmap-vertical｜C1｜R99-D｜简单
36｜FC_DL_IceHarvestTimeCalc｜DL_Device｜FC_DL_｜脱冰热气时间估算（冰厚联动）｜self:template-derive｜C1｜R99-D｜简单
37｜FC_DL_IceStorageSocCalc｜DL_Device｜FC_DL_｜蓄冰桶 SOC（融冰速率积分）｜self:template-derive｜C2｜R99-D｜简单
38｜FC_DL_IceWaterFilmThkCalc｜DL_Device｜FC_DL_｜结冰水膜厚度折算｜self:template-derive｜C1｜R99-D｜简单
39｜FC_DL_IceHopperLevelCalc｜DL_Device｜FC_DL_｜冰仓料位超声修正折算｜self:template-derive｜C1｜R99-D｜简单
40｜FC_DL_IceMeltLossCalc｜DL_Device｜FC_DL_｜储运融冰损耗率｜self:template-derive｜C1｜R99-D｜简单
41｜FC_DL_IceSheetGrowthCalc｜DL_Device｜FC_DL_｜冰层生长速率（传热温差）｜self:template-derive｜C2｜R99-D｜简单
42｜FC_DL_IceEvapSurfTempCalc｜DL_Device｜FC_DL_｜蒸发器表面温度折算（防冰堵裕度）｜self:template-derive｜C1｜R99-D｜简单
43｜FC_DL_IceBinFullChk｜DL_Device｜FC_DL_｜冰满三判据判别（料位/扭矩/时间）｜self:template-derive｜C2｜R99-D｜简单
44｜FB_DL_IceHarvestSeq｜DL_Device｜FB_DL_｜片冰脱冰-输冰-冰仓联锁顺控（多状态机 C4）｜self:roadmap-vertical｜C4｜R99-D｜复杂
## 7 驳回清单｜scrubberLiquidGasRatio 型（scrubber 2 命中+与在册 ScrubberLiquidGasRatio/ReagentDoseSeq 邻件）→改 absorber 词系；quench 系（4 命中，热处理域）→改 CDQ；freeze/IceBank 简单词根（freeze 4 命中）→改复合词；slurry 系（4 命中，半导体/化工域）→拒收；LimestoneConsumptionCalc（consumption 2 命中>0）→改名 LimestoneFeedRateCalc；OvenDoorHeatLossCalc（ovenDoor 1 命中邻件 OvenDoorInterlock）→改名 CokeOvenDoorLossCalc。合计拦截 6 项，0 整族换域。
