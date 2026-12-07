# ROUND_PLAN_R92（2026-11-25 当日第 5 轮 · 冲刺轮）

- 轮次开始：2026-11-25T12:55:30+08:00　｜　目标 40　｜　复杂上限 4（冲刺口径）｜　修复名额 0（非当日首轮）
- 当日基数：共库 1,922 / 10,000（19.22%）· 今日 158/300（52.7%）· 冲刺判定 158 < 5×38=190 → 复杂上限降为 4
- 距 300 差 142 件；按 39~40 件/轮需再 4 轮（R92~R95）方可收口

## 一、盘点结论

| 指标 | 数值 |
|---|---|
| 总库 | 1,922 / 10,000（19.22%） |
| 今日累计 | 158 / 300（52.7%） |
| 分类分布 | Base 223 / MathData 454 / Algo 194 / Device 329 / **Motion 171（最薄）** / Process 551 |
| 复杂度分布 | C1 203 / C2 596 / C3 395 / C4 273 / C5 189 / C6 131 / C7 75 / C8 38 / C9 22 |
| SFT JSONL | 1,961 行 |
| 磁盘 .st | 1,922（与 registry 双向差集 0） |
| 开源队列 | 236 行 / 绿 172 / 黄 64 / 红 0 |
| 上轮 L2 | R91 40/40 PASS，零 FAIL，连续第 14 轮 |
| 存量缺陷 | 跨文件 ENUM 同名旧账 **11 处**（挂账第 3 轮）；R5 英文注释 13 处；R19 二阶变体待扩面 |

## 二、族组织（4 族 × 10 件，每族 9 简单 + 1 复杂）

### 族 A — AGV/AMR 移动底盘运动学（DL_Motion · 补最薄子库）

| 序号 | 组件名 | 分类 | 前缀 | 功能 | 来源标签 | 复杂度 | 批次 | 档 |
|---|---|---|---|---|---|---|---|---|
| 1 | FC_DL_MecanumWheelInverseCalc | DL_Motion | FC_DL | 麦轮底盘逆运动学：给定vx/vy/omega求四轮线速度 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 2 | FC_DL_MecanumWheelForwardCalc | DL_Motion | FC_DL | 麦轮底盘正运动学：四轮线速度合成底盘速度 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 3 | FC_DL_DiffDriveOdometryCalc | DL_Motion | FC_DL | 差速轮里程计增量：左右轮增量求位姿增量 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 4 | FC_DL_PurePursuitCurvatureCalc | DL_Motion | FC_DL | 纯追踪曲率：预瞄点横向偏差求曲率 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 5 | FC_DL_StanleySteerAngleCalc | DL_Motion | FC_DL | Stanley前轮转角：航向偏差加横向偏差 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 6 | FC_DL_AckermannSteerPairCalc | DL_Motion | FC_DL | 阿克曼内外轮转角分解 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 7 | FC_DL_WheelSlipRatioCalc | DL_Motion | FC_DL | 轮速滑移率与打滑判定 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 8 | FC_DL_AgvSpeedLimitProfileCalc | DL_Motion | FC_DL | 路径曲率限速包络 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 9 | FC_DL_AgvChargeDockAlignCalc | DL_Motion | FC_DL | 充电桩对接横向与角度偏差及对准量 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 10 | FB_DL_AgvPathTrackSeq | DL_Motion | FB_DL | AGV路径跟踪状态机：对准/跟踪/避让/对接/故障 | clean-room 自研 | C4 | 1-复杂 | 复杂 |

### 族 B — 铝电解槽 potline 工艺（DL_Process）

| 序号 | 组件名 | 分类 | 前缀 | 功能 | 来源标签 | 复杂度 | 批次 | 档 |
|---|---|---|---|---|---|---|---|---|
| 11 | FC_DL_PotlineBathRatioCalc | DL_Process | FC_DL | 铝电解电解质分子比NaF/AlF3折算 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 12 | FC_DL_PotlineAluminaFeedRateCalc | DL_Process | FC_DL | 氧化铝下料速率：按电流与效应余量 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 13 | FC_DL_PotlineAnodeEffectEnergyCalc | DL_Process | FC_DL | 阳极效应能耗与效应系数折算 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 14 | FC_DL_PotlineCellVoltageBudgetCalc | DL_Process | FC_DL | 槽电压分解：极化/欧姆/反电动势 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 15 | FC_DL_PotlineCurrentEfficiencyCalc | DL_Process | FC_DL | 铝电解电流效率（法拉第） | clean-room 自研 | C2 | 1-简单 | 简单 |
| 16 | FC_DL_PotlineBathTempDeviationCalc | DL_Process | FC_DL | 槽温偏离与过热度 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 17 | FC_DL_PotlineMetalLevelCalc | DL_Process | FC_DL | 铝水平与结壳厚度推算 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 18 | FC_DL_PotlineBusbarShuntCalc | DL_Process | FC_DL | 母线分流与单槽电流分配 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 19 | FC_DL_PotlineCrustBreakerEnergyCalc | DL_Process | FC_DL | 打壳锤头单次冲击能耗 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 20 | FB_DL_PotlineAnodeChangeSeq | DL_Process | FB_DL | 换极作业序列：定位/松夹/提升/退出/下极/压实/电流确认 | clean-room 自研 | C5 | 1-复杂 | 复杂 |

### 族 C — 玻璃纤维拉丝 bushing drawing（DL_Device）

| 序号 | 组件名 | 分类 | 前缀 | 功能 | 来源标签 | 复杂度 | 批次 | 档 |
|---|---|---|---|---|---|---|---|---|
| 21 | FC_DL_BushingTempZoneCalc | DL_Device | FC_DL | 漏板分区温度设定与梯度 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 22 | FC_DL_BushingDwellFlowCalc | DL_Device | FC_DL | 漏板孔口流量（泊肃叶） | clean-room 自研 | C2 | 1-简单 | 简单 |
| 23 | FC_DL_FiberDiameterFromDrawRateCalc | DL_Device | FC_DL | 拉丝速度与纤维直径换算 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 24 | FC_DL_WinderTraversePitchCalc | DL_Device | FC_DL | 络纱排线节距与换向点 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 25 | FC_DL_SizeApplicatorPickupCalc | DL_Device | FC_DL | 浸润剂上胶率 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 26 | FC_DL_StrandTensionAtWinderCalc | DL_Device | FC_DL | 卷绕段丝束张力 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 27 | FC_DL_BushingPowerBalanceCalc | DL_Device | FC_DL | 漏板电功率平衡与热损 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 28 | FC_DL_FiberCoolingAirflowCalc | DL_Device | FC_DL | 纤维冷却风量与换热 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 29 | FC_DL_CakeMoistureDryCalc | DL_Device | FC_DL | 原丝饼含水率与干燥时间 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 30 | FB_DL_BushingDrawStartSeq | DL_Device | FB_DL | 拉丝启动序列：升温/滴料/引丝/上卷/提速/断丝回退 | clean-room 自研 | C4 | 1-复杂 | 复杂 |

### 族 D — 啤酒酿造糖化发酵与 CIP（DL_Process）

| 序号 | 组件名 | 分类 | 前缀 | 功能 | 来源标签 | 复杂度 | 批次 | 档 |
|---|---|---|---|---|---|---|---|---|
| 31 | FC_DL_MashStepInfusionCalc | DL_Process | FC_DL | 糖化升温步序热量与蒸汽量 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 32 | FC_DL_WortAerationRateCalc | DL_Process | FC_DL | 冷麦汁充氧量与酵母供氧 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 33 | FC_DL_WortBoilEvaporationCalc | DL_Process | FC_DL | 麦汁煮沸蒸发强度 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 34 | FC_DL_FermentAttenuationCalc | DL_Process | FC_DL | 发酵表观降糖度 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 35 | FC_DL_YeastPitchRateCalc | DL_Process | FC_DL | 酵母接种率与活菌数 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 36 | FC_DL_DiacetylRestWindowCalc | DL_Process | FC_DL | 双乙酰还原窗口时长 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 37 | FC_DL_KegFillingCounterPressureCalc | DL_Process | FC_DL | 桶装背压与CO2溶解度 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 38 | FC_DL_CipCausticStrengthCalc | DL_Process | FC_DL | CIP碱液浓度与温度折算 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 39 | FC_DL_BeerCoolingLoadCalc | DL_Process | FC_DL | 啤酒冷负荷 | clean-room 自研 | C2 | 1-简单 | 简单 |
| 40 | FB_DL_BrewFermentTempRampSeq | DL_Process | FB_DL | 发酵温度阶梯序列：接种/主酵/后熟/降温/双还原 | clean-room 自研 | C4 | 1-复杂 | 复杂 |

## 三、撞名与语义三查（名称 / 签名 / 语义邻件）

- 名称精确查：对 registry 1,922 个在册名做 `lower()` 精确比对 → **驳回 1 名**：
  - `FC_DL_WortExtractYieldCalc`（麦汁糖化收得率）与在册同名件精确撞名 → 驳回，替换为 `FC_DL_WortAerationRateCalc`（冷麦汁充氧量），语义不重叠。
- 近似查：`difflib` cutoff 0.90 全库比对 → 终版 40 名**零命中**。
- 语义邻件查：逐族核对近邻域，说明如下：
  - 族 A：库内仅 `FB_DL_AgvDockingHandshake` 1 件涉 AGV，且为对接握手协议层；本族为**运动学解算层**（麦轮/差速/纯追踪/Stanley/阿克曼），无重叠。`mecanum`/`odometry`/`pursuit`/`stanley`/`ackermann` 关键词全库 0 命中。
  - 族 B：库内仅 `FC_DL_AnodeCurrentDensityCalc` 1 件涉阳极电流密度（通用计算）；本族为**铝电解槽整槽工艺**（分子比/下料/效应/槽电压/电流效率），无重叠。`potline`/`alumin` 0 命中。
  - 族 C：`fiberglass`/`bushing` 0 命中；`dryer` 6 件均为通用烘干设备，与漏板拉丝无关。
  - 族 D：`brew`/`ferment`/`keg` 0 命中；`FC_DL_WortExtractYieldCalc` 已属在册件，本轮避开。
- 磁盘差集前置：40 名对 6 个子库 `.st` 实际文件比对 → **零命中**，无重复写盘。

## 四、派单要点（写进编码席指令的红线加严项）

- R11：全部 VAR 声明分号结尾，行尾注释时分号在注释前。
- R10：禁 `LREAL(x)` 式构造转换，一律 `REAL_TO_LREAL` / `INT_TO_UINT`。
- R8/R9：METHOD 先声明后实现，每个 METHOD 必须 `END_METHOD`。
- R19 三阶加严（R91 教训）：**非有限闸必须闸断实值通路**，且故障侧回退源不得引用被检入参；兜底后须二阶终闸；终闸比较用 `>=` / `<=` 防边界塌陷。
- 冷启动专项（R90 教训）：所有锁存量须给安全初值，禁止上电 0.0 直穿执行器。
- R7：TON / R_TRIG 实例无条件周期刷新，不得置于 IF 内。
- 跨文件 ENUM：新增枚举名一律带族前缀且入册前比对全库 1,922 件，杜绝第 12 处同名异义。
- 文件头：`(* 开源溯源：clean-room 自研 / 族名 / ST 生态实测 0 命中 *)`。

## 五、里程碑

| 检查点 | 计划 | 内容 |
|---|---|---|
| T+15′ | 13:10 | 本规划表落盘 + 编码席派单 |
| T+40′ | 13:35 | 编码 ≥28 件交付（不足转简单件冲刺） |
| T+50′ | 13:45 | 编译闸裁决 ≥28 件 |
| T+60′ | 13:55 | 入库 + 战报 + 飞书 |