# ROUND_PLAN R89（2026-11-25 第 2 轮 · 冲刺模式）

- 生成时间：2026-11-25 05:07:11
- 当日累计 39 件 < 2×38=76 → **冲刺模式**：复杂上限 4，其余全简单
- 存量修复名额 **0**（铁律一：仅当日首轮可修，R88 已用首轮）
- 目标：复杂 4 + 简单 36 = 40（简单 90%）

| 序号 | 组件名 | 分类 | 前缀 | 功能 | 来源标签 | 复杂度 | 批次 | 档 |
|---|---|---|---|---|---|---|---|---|
| 1 | FC_DL_CrusherThroughputCalc | DL_Process | FC_DL_ | 颚式/圆锥破碎机产能与循环负荷率(给料粒度-排矿口-硬度三因数) | clean-room（族 A 矿山破碎筛分，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 2 | FC_DL_ScreenEfficiencyCalc | DL_Process | FC_DL_ | 振动筛筛分效率(筛下实际/理想透过率) | clean-room（族 A，ST 开源实测 0 命中） | C1 | B1 | 简单 |
| 3 | FC_DL_ThickenerSettlingAreaCalc | DL_Process | FC_DL_ | 浓密机沉降面积与上升流速校核 | clean-room（族 A，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 4 | FB_DL_CrusherGapAdjustSeq | DL_Process | FB_DL_ | 破碎机排矿口液压调整顺序(卸压-调整-锁定) | clean-room（族 A，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 5 | FB_DL_ScreenPanelWearMonitor | DL_Process | FB_DL_ | 筛板磨损量与换板预警(累计过料量法) | clean-room（族 A，ST 开源实测 0 命中） | C1 | B1 | 简单 |
| 6 | FC_DL_BallMillPowerDrawCalc | DL_Process | FC_DL_ | 球磨机轴功率与比能耗(kWh/t) | clean-room（族 A，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 7 | FB_DL_ThickenerFlocDoseCtrl | DL_Process | FB_DL_ | 浓密机絮凝剂投加比例控制(给矿量前馈+底流浓度反馈) | clean-room（族 A，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 8 | FC_DL_UnderflowDensityCalc | DL_Process | FC_DL_ | 底流质量浓度由压力/密度换算 | clean-room（族 A，ST 开源实测 0 命中） | C1 | B1 | 简单 |
| 9 | FB_DL_CrusherLubeInterlockSeq | DL_Process | FB_DL_ | 破碎机润滑站启动联锁顺序(油压-流量-回油温度三重确认) | clean-room（族 A，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 10 | FC_DL_StripTensionRefCalc | DL_Device | FC_DL_ | 带钢张力设定(单位张力×断面) | clean-room（族 B 板带剪切卷取，ST 开源实测 0 命中） | C1 | B1 | 简单 |
| 11 | FC_DL_SlitterKnifeClearanceCalc | DL_Device | FC_DL_ | 分条圆盘刀侧间隙(按厚度与强度) | clean-room（族 B，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 12 | FB_DL_CoilCarIndexSeq | DL_Device | FB_DL_ | 钢卷小车行走定位顺序(快进-慢进-落卷) | clean-room（族 B，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 13 | FB_DL_CoilTaperTensionSeq | DL_Device | FB_DL_ | 卷取锥度张力斜坡控制序列 | clean-room（族 B，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 14 | FC_DL_StripLengthAccumCalc | DL_Device | FC_DL_ | 带长累计(编码器脉冲+辊径磨损补偿) | clean-room（族 B，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 15 | FB_DL_ShearBladeGapSeq | DL_Device | FB_DL_ | 剪切刀间隙调整与锁定顺序 | clean-room（族 B，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 16 | FC_DL_CoilWeightEstCalc | DL_Device | FC_DL_ | 钢卷重量估算(带长×断面×密度) | clean-room（族 B，ST 开源实测 0 命中） | C1 | B1 | 简单 |
| 17 | FB_DL_UncoilerMandrelSeq | DL_Device | FB_DL_ | 开卷机卷筒胀缩与压辊顺序 | clean-room（族 B，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 18 | FC_DL_StripCrownCalc | DL_Device | FC_DL_ | 板凸度与平直度指数计算 | clean-room（族 B，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 19 | FC_DL_ForgeBilletHeatTimeCalc | DL_Process | FC_DL_ | 坯料加热时间(透热厚度经验式) | clean-room（族 C 锻造加热退火，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 20 | FC_DL_AnnealSoakTimeCalc | DL_Process | FC_DL_ | 退火保温时间(厚度+装炉系数) | clean-room（族 C，ST 开源实测 0 命中） | C1 | B1 | 简单 |
| 21 | FB_DL_FurnaceZoneHeatSeq | DL_Process | FB_DL_ | 多区加热炉分区升温顺序(防热应力) | clean-room（族 C，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 22 | FC_DL_ForgeLoadTonCalc | DL_Process | FC_DL_ | 锻造载荷(投影面积×变形抗力) | clean-room（族 C，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 23 | FB_DL_AnnealCoolRateCtrl | DL_Process | FB_DL_ | 退火冷却速率控制(分段降温+超温保护) | clean-room（族 C，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 24 | FC_DL_BilletTempUniformCalc | DL_Process | FC_DL_ | 坯料截面温度均匀性(表心温差) | clean-room（族 C，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 25 | FB_DL_ForgeDieLubeSeq | DL_Process | FB_DL_ | 锻模润滑喷涂顺序(吹扫-喷涂-吹干) | clean-room（族 C，ST 开源实测 0 命中） | C1 | B1 | 简单 |
| 26 | FC_DL_QuenchDelayCalc | DL_Process | FC_DL_ | 淬火转移延迟允许上限(防止过冷) | clean-room（族 C，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 27 | FB_DL_FurnaceDoorInterlockSeq | DL_Process | FB_DL_ | 炉门与气氛/温度联锁开关顺序 | clean-room（族 C，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 28 | FC_DL_PaintFilmThicknessCalc | DL_Device | FC_DL_ | 漆膜厚度(流量×固含/面积) | clean-room（族 D 涂装喷涂线，ST 开源实测 0 命中） | C1 | B1 | 简单 |
| 29 | FC_DL_SprayFlowRateCalc | DL_Device | FC_DL_ | 喷枪流量与雾化压力匹配 | clean-room（族 D，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 30 | FB_DL_BoothExhaustDamperSeq | DL_Device | FB_DL_ | 喷房排风风门开度顺序(起机-生产-清洗) | clean-room（族 D，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 31 | FC_DL_PaintConsumptionCalc | DL_Device | FC_DL_ | 单件涂料消耗与利用率 | clean-room（族 D，ST 开源实测 0 命中） | C1 | B1 | 简单 |
| 32 | FB_DL_OvenCureProfileSeq | DL_Device | FB_DL_ | 烘干炉固化温度曲线执行顺序(升温-保温-冷却) | clean-room（族 D，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 33 | FC_DL_ElectrostaticVoltageCalc | DL_Device | FC_DL_ | 静电喷涂电压-电流-距离关系校核 | clean-room（族 D，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 34 | FB_DL_ColorChangeSeq | DL_Device | FB_DL_ | 换色清洗顺序(吹扫-溶剂-吹干-试喷) | clean-room（族 D，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 35 | FC_DL_BoothFilterLifeCalc | DL_Device | FC_DL_ | 过滤棉剩余寿命(压差累积法) | clean-room（族 D，ST 开源实测 0 命中） | C1 | B1 | 简单 |
| 36 | FB_DL_PaintRobotPathSeq | DL_Device | FB_DL_ | 喷涂机器人轨迹段执行顺序(含枪距补偿) | clean-room（族 D，ST 开源实测 0 命中） | C2 | B1 | 简单 |
| 37 | FB_DL_RotaryKnifeCutSyncCtrl | DL_Motion | FB_DL_ | 旋转刀同步定尺剪切:虚轴跟随+刀轴相位锁+剪切窗口判定 | clean-room（族 E 复杂·运动，ST 开源实测 0 命中） | C5 | B2 | 复杂 |
| 38 | FB_DL_ElectronicLineShaftSeq | DL_Motion | FB_DL_ | 电子线轴多从站同步:主轴相位广播+从轴偏置+使能时序 | clean-room（族 E，ST 开源实测 0 命中） | C4 | B2 | 复杂 |
| 39 | FB_DL_CamSlavePhaseOffsetSeq | DL_Motion | FB_DL_ | 凸轮从动相位偏置在线切换:偏置斜坡+接合点判定 | clean-room（族 E，ST 开源实测 0 命中） | C4 | B2 | 复杂 |
| 40 | FC_DL_SCurveTimeOptCalc | DL_Algo | FC_DL_ | S 曲线七段最短时间规划(含速度/加速度/加加速度三重约束) | clean-room（族 E，ST 开源实测 0 命中） | C3 | B2 | 复杂 |

## 族结构
- A 矿山破碎筛分（DL_Process）9 件 #1-9
- B 板带剪切卷取（DL_Device）9 件 #10-18
- C 锻造加热退火（DL_Process）9 件 #19-27
- D 涂装喷涂线（DL_Device）9 件 #28-36
- E 复杂运动/算法 4 件 #37-40（DL_Motion×3 / DL_Algo×1）

## 撞名与语义三查（已执行）
- 精确撞名剔除 1：`FB_DL_WinderTensionTaperCtrl`（在册）→ 改 `FB_DL_CoilTaperTensionSeq`
- 语义近邻剔除 3：`FB_DL_FlyingShearSyncCtrl`（近在册 `FB_DL_FlyingShearSync`）→ 改 `FB_DL_RotaryKnifeCutSyncCtrl`；`FB_DL_SprayBoothAirBalCtrl`（近 `FB_DL_PaintBoothAirBalance`）→ 改 `FB_DL_BoothExhaustDamperSeq`；`FB_DL_GantryCrossCoupleCtrl`（近 `GantrySyncAxis`/`GantryDualDriveTorqueBalance`/`FB_DL_CamPhaseTrim`）→ 改 `FB_DL_ElectronicLineShaftSeq` + `FB_DL_CamSlavePhaseOffsetSeq`
- 终版 40 名 difflib(0.80) 零命中；词根 Crusher/Thickener/Slitter/Forge/Anneal/ColorChange 全库 0 命中

## 磁盘差集前置
- registry 1,803 ≡ 磁盘 .st 1,803，双向差集 0，无重复写盘风险
