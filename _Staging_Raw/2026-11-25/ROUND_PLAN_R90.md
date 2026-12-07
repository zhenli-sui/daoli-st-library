# ROUND_PLAN_R90 ｜ 2026-11-25 第 3 轮（冲刺轮）

- 轮次：R90 ｜ 开始 07:45:30 ｜ 目标 40（复杂 4 + 简单 36）
- 冲刺判定：今日累计 78 < 3x38=114 → **复杂件上限 4**，其余全部简单件
- 修复名额：**0**（非当日首轮，铁律一）；本轮新件回修不计配额
- 磁盘差集：registry 1,842 ≡ 磁盘 .st 1,842，双向差集 0，无重复写盘风险
- 族模板：四族各 10 件（9 简单 + 1 复杂），编码席按族一次调用批量写盘

| 序号 | 组件名 | 分类 | 前缀 | 功能 | 来源标签 | 复杂度 | 批次 | 档 |
|---|---|---|---|---|---|---|---|---|
| 1 | `FC_DL_RoRecoveryCalc` | DL_Process | FC | 由进水量与产水量算系统回收率并给出浓水流量，含分母零闸与 0~100% 物理域校验 | clean-room/RO/NF 膜法水处理 | C2 | 1 | 简单 |
| 2 | `FC_DL_RoFluxCalc` | DL_Process | FC | 由产水体积流量与有效膜面积算膜通量 LMH，并给温度校正通量，含面积与温度零闸 | clean-room/RO/NF 膜法水处理 | C2 | 1 | 简单 |
| 3 | `FC_DL_RoOsmoticPressureCalc` | DL_Process | FC | 由给水 TDS 与温度算渗透压（van't Hoff 简化式含温度系数），TDS 上限钳制 | clean-room/RO/NF 膜法水处理 | C2 | 1 | 简单 |
| 4 | `FC_DL_RoNetDrivingPressureCalc` | DL_Process | FC | 净驱动压 NDP = 平均给水压 − 渗透压 − 浓水压降，负值判失效 | clean-room/RO/NF 膜法水处理 | C3 | 1 | 简单 |
| 5 | `FC_DL_RoConcentrationPolarizationCalc` | DL_Process | FC | 浓差极化因子由膜面横流速度与通量估算，含流速零闸与因子上限 | clean-room/RO/NF 膜法水处理 | C3 | 1 | 简单 |
| 6 | `FC_DL_RoScaleSaturationIndexCalc` | DL_Process | FC | 朗格利尔饱和指数 LSI 由 pH/温度/钙硬度/碱度/TDS 计算并判结垢风险等级 | clean-room/RO/NF 膜法水处理 | C3 | 1 | 简单 |
| 7 | `FC_DL_RoBrineFlowTargetCalc` | DL_Process | FC | 按目标回收率反算浓水排放流量目标并对最小浓水流量做下限保护 | clean-room/RO/NF 膜法水处理 | C2 | 1 | 简单 |
| 8 | `FC_DL_RoStagePressureDropCalc` | DL_Process | FC | 段间压降由段流量与阻力系数算，并判压降超限报警 | clean-room/RO/NF 膜法水处理 | C2 | 1 | 简单 |
| 9 | `FB_DL_RoPermeateQualityWatch` | DL_Process | FB | 产水电导率超限监视：去抖延时 + 回差 + 连续超限计数，输出报警与趋势方向 | clean-room/RO/NF 膜法水处理 | C2 | 1 | 简单 |
| 10 | `FB_DL_RoMembraneFlushSeq` | DL_Process | FB | RO 停机冲洗状态机：待机→低压冲洗→浸泡→排放→完成，含故障兜底与总超时（CASE + ELSE） | clean-room/RO/NF 膜法水处理 | C4 | 1 | 复杂 |
| 11 | `FC_DL_AirCompSpecificPowerCalc` | DL_Process | FC | 比功率 = 轴功率/排气量，含排气量零闸与能效等级判定 | clean-room/压缩空气系统能效 | C2 | 2 | 简单 |
| 12 | `FC_DL_AirCompFreeAirDeliveryCalc` | DL_Process | FC | 储气罐压降法算自由排气量 FAD 并折算标准状态 | clean-room/压缩空气系统能效 | C2 | 2 | 简单 |
| 13 | `FC_DL_AirDewPointCalc` | DL_Process | FC | 由压力露点与工作压力换算常压露点，并含水量 g/m3 | clean-room/压缩空气系统能效 | C3 | 2 | 简单 |
| 14 | `FC_DL_AirLeakRateCalc` | DL_Process | FC | 停机压降法算泄漏流量与泄漏占比，含时间零闸 | clean-room/压缩空气系统能效 | C2 | 2 | 简单 |
| 15 | `FC_DL_AirReceiverSizingCalc` | DL_Process | FC | 按允许压降与切换间隔算储气罐最小容积 | clean-room/压缩空气系统能效 | C2 | 2 | 简单 |
| 16 | `FC_DL_AirPipePressureDropCalc` | DL_Process | FC | 按 Darcy-Weisbach 简化式算管段压降并判是否超允许值 | clean-room/压缩空气系统能效 | C2 | 2 | 简单 |
| 17 | `FC_DL_AirNozzleConsumptionCalc` | DL_Process | FC | 由喷嘴口径与供气压力算单喷嘴耗气量及总耗气 | clean-room/压缩空气系统能效 | C2 | 2 | 简单 |
| 18 | `FC_DL_AirCompLoadUnloadHystCalc` | DL_Process | FC | 加载/卸载压力带由回差与最小循环时间算，防频繁启停 | clean-room/压缩空气系统能效 | C2 | 2 | 简单 |
| 19 | `FC_DL_AirDryerPurgeLossCalc` | DL_Process | FC | 吸附式干燥机再生耗气率与年运行成本估算 | clean-room/压缩空气系统能效 | C2 | 2 | 简单 |
| 20 | `FB_DL_AirCompressorMasterSeq` | DL_Process | FB | 空压机群控：主备轮换 + 加卸载 + 故障切换 + 运行小时均衡（CASE + ELSE 兜底） | clean-room/压缩空气系统能效 | C4 | 2 | 复杂 |
| 21 | `FC_DL_CoaterWetThicknessCalc` | DL_Process | FC | 由目标面密度与浆料固含量算湿膜厚度，含固含零闸 | clean-room/锂电极片涂布辊压 | C2 | 3 | 简单 |
| 22 | `FC_DL_CoaterArealLoadingCalc` | DL_Process | FC | 由干膜厚度与涂层密度算面密度 mg/cm2 并判偏差 | clean-room/锂电极片涂布辊压 | C2 | 3 | 简单 |
| 23 | `FC_DL_CalenderGapCalc` | DL_Process | FC | 由来料厚度与目标压实密度反算辊压间隙 | clean-room/锂电极片涂布辊压 | C2 | 3 | 简单 |
| 24 | `FC_DL_CalenderLineLoadCalc` | DL_Process | FC | 由辊压力与辊宽算线载荷 N/mm 及总压力 | clean-room/锂电极片涂布辊压 | C2 | 3 | 简单 |
| 25 | `FC_DL_ElectrodePorosityCalc` | DL_Process | FC | 由压实密度与真密度算极片孔隙率，含真密度零闸与 0~100% 域校验 | clean-room/锂电极片涂布辊压 | C2 | 3 | 简单 |
| 26 | `FC_DL_ElectrodeCompactionRatioCalc` | DL_Process | FC | 压实比 = 压实密度/来料密度，并判工艺窗口 | clean-room/锂电极片涂布辊压 | C2 | 3 | 简单 |
| 27 | `FC_DL_CoaterDryZoneHeatCalc` | DL_Process | FC | 烘箱分段热量由溶剂蒸发潜热与风量算，含效率归一化 | clean-room/锂电极片涂布辊压 | C3 | 3 | 简单 |
| 28 | `FC_DL_CoaterSolventBalanceCalc` | DL_Process | FC | 溶剂衡算：入料带入 − 烘干排出 = 残留，判残留超限 | clean-room/锂电极片涂布辊压 | C3 | 3 | 简单 |
| 29 | `FC_DL_CoaterTensionZoneCalc` | DL_Process | FC | 涂布机分区张力由幅宽与单位张力算并算辊面线压 | clean-room/锂电极片涂布辊压 | C2 | 3 | 简单 |
| 30 | `FB_DL_CoaterGapTrimSeq` | DL_Process | FB | 涂布间隙-面密度串级微调状态机：测厚→算偏差→点动间隙→稳定判定→换卷，含故障与超时兜底 | clean-room/锂电极片涂布辊压 | C4 | 3 | 复杂 |
| 31 | `FC_DL_FloatBathTempProfileCalc` | DL_Process | FC | 锡槽分段温度线性插值与梯度计算，含段号越界钳制 | clean-room/浮法玻璃锡槽退火 | C3 | 4 | 简单 |
| 32 | `FC_DL_GlassRibbonWidthCalc` | DL_Process | FC | 由拉边机线速与玻璃带拉引速度算带宽并判宽窄限 | clean-room/浮法玻璃锡槽退火 | C2 | 4 | 简单 |
| 33 | `FC_DL_GlassThicknessCalc` | DL_Process | FC | 由拉引体积流量与带速算玻璃带厚度（体积守恒式） | clean-room/浮法玻璃锡槽退火 | C2 | 4 | 简单 |
| 34 | `FC_DL_LehrAnnealingScheduleCalc` | DL_Process | FC | 退火窑温降速率由带速与区间温差算，并判是否在允许退火曲线内 | clean-room/浮法玻璃锡槽退火 | C3 | 4 | 简单 |
| 35 | `FC_DL_GlassResidualStressCalc` | DL_Process | FC | 由温降速率与膨胀系数估算残余应力并判安全阈值 | clean-room/浮法玻璃锡槽退火 | C2 | 4 | 简单 |
| 36 | `FC_DL_TinBathAtmosphereCalc` | DL_Process | FC | 锡槽保护气 N2/H2 配比由氧势目标与漏入量估算 | clean-room/浮法玻璃锡槽退火 | C2 | 4 | 简单 |
| 37 | `FC_DL_FloatBathDrossCalc` | DL_Process | FC | 锡渣生成速率由锡液温度与氧势估算并算清渣周期 | clean-room/浮法玻璃锡槽退火 | C2 | 4 | 简单 |
| 38 | `FC_DL_GlassCutOptimizeCalc` | DL_Process | FC | 按两种订单长度组合算最优切裁方案与余料率（贪心，禁用动态数组） | clean-room/浮法玻璃锡槽退火 | C2 | 4 | 简单 |
| 39 | `FB_DL_LehrZoneTempSeq` | DL_Process | FB | 退火窑分区升温/降温时序：斜坡 + 保温 + 超温保护 | clean-room/浮法玻璃锡槽退火 | C2 | 4 | 简单 |
| 40 | `FB_DL_FloatBathTopRollSeq` | DL_Process | FB | 拉边机多轴同步序：就位→夹持→同步张角→跟踪带宽→退出，含多轴失步与故障兜底 | clean-room/浮法玻璃锡槽退火 | C5 | 4 | 复杂 |

## 族分布
- **族 A RO/NF 膜法水处理**（10 件：简单 9 / 复杂 1）：`FC_DL_RoRecoveryCalc`、`FC_DL_RoFluxCalc`、`FC_DL_RoOsmoticPressureCalc`、`FC_DL_RoNetDrivingPressureCalc`、`FC_DL_RoConcentrationPolarizationCalc`、`FC_DL_RoScaleSaturationIndexCalc`、`FC_DL_RoBrineFlowTargetCalc`、`FC_DL_RoStagePressureDropCalc`、`FB_DL_RoPermeateQualityWatch`、`FB_DL_RoMembraneFlushSeq`
- **族 B 压缩空气系统能效**（10 件：简单 9 / 复杂 1）：`FC_DL_AirCompSpecificPowerCalc`、`FC_DL_AirCompFreeAirDeliveryCalc`、`FC_DL_AirDewPointCalc`、`FC_DL_AirLeakRateCalc`、`FC_DL_AirReceiverSizingCalc`、`FC_DL_AirPipePressureDropCalc`、`FC_DL_AirNozzleConsumptionCalc`、`FC_DL_AirCompLoadUnloadHystCalc`、`FC_DL_AirDryerPurgeLossCalc`、`FB_DL_AirCompressorMasterSeq`
- **族 C 锂电极片涂布辊压**（10 件：简单 9 / 复杂 1）：`FC_DL_CoaterWetThicknessCalc`、`FC_DL_CoaterArealLoadingCalc`、`FC_DL_CalenderGapCalc`、`FC_DL_CalenderLineLoadCalc`、`FC_DL_ElectrodePorosityCalc`、`FC_DL_ElectrodeCompactionRatioCalc`、`FC_DL_CoaterDryZoneHeatCalc`、`FC_DL_CoaterSolventBalanceCalc`、`FC_DL_CoaterTensionZoneCalc`、`FB_DL_CoaterGapTrimSeq`
- **族 D 浮法玻璃锡槽退火**（10 件：简单 9 / 复杂 1）：`FC_DL_FloatBathTempProfileCalc`、`FC_DL_GlassRibbonWidthCalc`、`FC_DL_GlassThicknessCalc`、`FC_DL_LehrAnnealingScheduleCalc`、`FC_DL_GlassResidualStressCalc`、`FC_DL_TinBathAtmosphereCalc`、`FC_DL_FloatBathDrossCalc`、`FC_DL_GlassCutOptimizeCalc`、`FB_DL_LehrZoneTempSeq`、`FB_DL_FloatBathTopRollSeq`

## 撞名与语义三查
- 词根饱和度实测（grep 全库）：`ReverseOsmosis` 0 ／ `Nanofiltration` 0 ／ `Brine` 0 ／ `CompressedAir` 0 ／ `Coater` 0 ／ `FloatGlass` 0 ／ `TinBath` 0 ／ `ElectrodeCoating` 0 → 四族均为真空域
- 近邻件避让：`Headbox`(2)/`PaperBasisWeight`/`PaperFormationIndex`/`DryerSteamDemand` 在册 → **弃用纸机族**（原首选，因近邻密集改浮法玻璃）；`CalenderRollPress` 在册 → 本轮仅做 `CalenderGap`/`CalenderLineLoad`，语义为间隙与线载荷而非辊压机本体
- ENUM 命名隔离：四复杂件各用独立前缀 `E_DL_RoFlushState`/`E_DL_AcmState`/`E_DL_CgtState`/`E_DL_FbtState`，简单件 `E_DL_RpqwState`/`E_DL_LztState`，均与在册 1,842 名称集零交集（规避 R87 跨文件 ENUM 同名事故）
- 驳回留痕：`FC_DL_PaperPressMoistureCalc`（近邻 `FC_DL_PaperBasisWeightCalc` 已覆盖水分修正）、`FC_DL_RoMembraneAreaSizing`（与 `RoFluxCalc` 面积口径重叠）—— 2 条规划期驳回
