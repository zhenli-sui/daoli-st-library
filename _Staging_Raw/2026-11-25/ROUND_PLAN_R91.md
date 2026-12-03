# ROUND_PLAN_R91 ｜ 2026-11-25 第 4 轮（冲刺轮）

- 轮次：R91 ｜ 计划开始 10:17 ｜ 目标 40（复杂 4 + 简单 36）｜ 规划落盘 2026-11-25 10:52:33
- 冲刺判定：今日累计 118 < 4x38=152 → **复杂件上限 4**，其余全部简单件（铁律一/冲刺模式）
- 修复名额：**0**（非当日首轮，铁律一）；本轮新件自身回修不计配额
- 磁盘差集：registry 1882 ≡ 磁盘 .st 1882，双向差集 0，无重复写盘风险
- 族模板：四族各 10 件（9 简单 + 1 复杂），编码席按族一次调用批量写盘，严禁一件一调用（铁律三）
- 撞名与语义三查：40 名对 1882 在册名精确零撞名；difflib≥0.88 近邻命中 0 条，逐条已人工确认非同义
- 族域选择依据：A/B/C/D 四族词根全库饱和度实测 preheater=0 / gratecooler=0 / lyophil=0 / freezeDry=0 / vulcaniz=0 / curingpress=0 / jigger=0 / mercer=0 / kier=0，属真空域（非重复开发）

| 序号 | 组件名 | 分类 | 前缀 | 功能 | 来源标签 | 复杂度 | 批次 | 档 |
|---|---|---|---|---|---|---|---|---|
| 1 | `FC_DL_GrateCoolerHeatRecoveryCalc` | DL_Process | FC | 篦冷机热回收效率：由二次/三次风带出热与熟料显热算回收率，含热容与流量零闸、0~100% 物理域钳制 | clean-room/水泥窑篦冷机与预热器 | C2 | 1 | 简单 |
| 2 | `FC_DL_GrateCoolerBedResistanceCalc` | DL_Process | FC | 篦床料层阻力：由料层厚度、篦板开孔率与风量算压损，含开孔率零闸与压损上限 | clean-room/水泥窑篦冷机与预热器 | C2 | 1 | 简单 |
| 3 | `FC_DL_GrateCoolerAirBalanceCalc` | DL_Process | FC | 篦冷机风量平衡：各风室风量求和与窑头抽风比对，给多余/亏缺风量与不平衡率 | clean-room/水泥窑篦冷机与预热器 | C2 | 1 | 简单 |
| 4 | `FC_DL_GrateCoolerClinkerTempCalc` | DL_Process | FC | 出篦冷机熟料温度：由比热、风料比与入口温度算出口温度，含比热零闸与温度下限 | clean-room/水泥窑篦冷机与预热器 | C2 | 1 | 简单 |
| 5 | `FC_DL_PreheaterStageEfficiencyCalc` | DL_Process | FC | 预热器单级换热效率：由进出口气温与物料温度算，含温差零闸与效率物理域校验 | clean-room/水泥窑篦冷机与预热器 | C3 | 1 | 简单 |
| 6 | `FC_DL_PreheaterCyclonePressureCalc` | DL_Process | FC | 旋风筒压损：由入口风速与阻力系数算，附风速上限与堵塞风险判据 | clean-room/水泥窑篦冷机与预热器 | C2 | 1 | 简单 |
| 7 | `FC_DL_KilnBypassRatioCalc` | DL_Process | FC | 窑尾旁路放风比：由旁路风量与窑尾总风量算，含碱氯负荷约束下的推荐区间 | clean-room/水泥窑篦冷机与预热器 | C3 | 1 | 简单 |
| 8 | `FC_DL_ClinkerCoolingRateCalc` | DL_Process | FC | 熟料冷却速率：由两测温点温差与停留时间算 K/min，含时间零闸与速率上下限 | clean-room/水泥窑篦冷机与预热器 | C2 | 1 | 简单 |
| 9 | `FB_DL_GrateCoolerStrokeWatch` | DL_Process | FB | 篦床行程监视：行程超限/不同步/停滞三判据去抖计时，输出报警等级与停机建议 | clean-room/水泥窑篦冷机与预热器 | C3 | 1 | 简单 |
| 10 | `FB_DL_GrateCoolerStartupSeq` | DL_Process | FB | 篦冷机启动状态机：待机→风机启动→篦床低速→投料升速→正常，含故障兜底与总超时 | clean-room/水泥窑篦冷机与预热器 | C4 | 1 | 复杂 |
| 11 | `FC_DL_LyoIceVaporPressureCalc` | DL_Process | FC | 冰面饱和蒸气压：Goff-Gratch 简化式按温度算 Pa，含温度域校验（-60~0℃）与非有限闸 | clean-room/制药冻干真空冷冻干燥 | C3 | 2 | 简单 |
| 12 | `FC_DL_LyoSublimationRateCalc` | DL_Process | FC | 升华速率：由蒸气压差、传质系数与面积算 kg/h，含压差负值判失效与系数零闸 | clean-room/制药冻干真空冷冻干燥 | C3 | 2 | 简单 |
| 13 | `FC_DL_LyoShelfHeatDutyCalc` | DL_Process | FC | 搁板加热功率：由升华潜热与速率算 kW，附加热效率与功率上限 | clean-room/制药冻干真空冷冻干燥 | C2 | 2 | 简单 |
| 14 | `FC_DL_LyoPrimaryDryingTimeCalc` | DL_Process | FC | 一次干燥时间估算：由初始含水量、升华速率与瓶数算小时，含速率零闸与收敛判据 | clean-room/制药冻干真空冷冻干燥 | C3 | 2 | 简单 |
| 15 | `FC_DL_LyoChamberLeakRateCalc` | DL_Process | FC | 腔体泄漏率：压力升试验法由升压与时间算 mbar·L/s，含时间零闸与合格判据 | clean-room/制药冻干真空冷冻干燥 | C2 | 2 | 简单 |
| 16 | `FC_DL_LyoCollapseTempMarginCalc` | DL_Process | FC | 塌陷温度裕度：制品温度与塌陷温度之差，含裕度不足分级与冰点以下约束 | clean-room/制药冻干真空冷冻干燥 | C2 | 2 | 简单 |
| 17 | `FC_DL_LyoResidualMoistureCalc` | DL_Process | FC | 残余水分估算：由终压升速率与干重比算百分比，含比值域校验 | clean-room/制药冻干真空冷冻干燥 | C2 | 2 | 简单 |
| 18 | `FB_DL_LyoShelfTempRampCtrl` | DL_Process | FB | 搁板升温速率控制：斜坡发生器 + 超调抑制 + 速率上下限，含周期入参与 NaN 闸 | clean-room/制药冻干真空冷冻干燥 | C3 | 2 | 简单 |
| 19 | `FB_DL_LyoPressureRiseTestSeq` | DL_Process | FB | 压力升测试序列：隔离→稳压→计时→记录→判定→复压，含泄漏超限中止与总超时 | clean-room/制药冻干真空冷冻干燥 | C3 | 2 | 简单 |
| 20 | `FB_DL_LyoVacuumPullSeq` | DL_Process | FB | 抽真空状态机：粗抽→精抽→保持→就绪，含泵故障兜底、真空度保持判据与总超时 | clean-room/制药冻干真空冷冻干燥 | C4 | 2 | 复杂 |
| 21 | `FC_DL_TireCureEquivalentTimeCalc` | DL_Process | FC | 等效硫化时间：Arrhenius 温度积分折算 140℃ 基准当量分钟，含活化能与基准温度零闸 | clean-room/轮胎硫化 | C3 | 3 | 简单 |
| 22 | `FC_DL_TireCureBladderSteamCalc` | DL_Process | FC | 胶囊蒸汽耗量：由胶囊容积、升温与冷凝量算 kg/周期，含容积零闸 | clean-room/轮胎硫化 | C2 | 3 | 简单 |
| 23 | `FC_DL_TireCurePressForceCalc` | DL_Process | FC | 合模力：由胶囊压力与投影面积算 kN，附机台额定上限与不足判据 | clean-room/轮胎硫化 | C2 | 3 | 简单 |
| 24 | `FC_DL_TireCureTempGradientCalc` | DL_Process | FC | 胎面温差：由外温、内温与导热路径算 ΔT，含温差超限分级 | clean-room/轮胎硫化 | C3 | 3 | 简单 |
| 25 | `FC_DL_TireCureDegreeCalc` | DL_Process | FC | 硫化程度：活化能积分与目标积分之比，给百分比与欠硫/过硫判定 | clean-room/轮胎硫化 | C3 | 3 | 简单 |
| 26 | `FC_DL_TireCureMoldCycleTimeCalc` | DL_Process | FC | 模压周期：合模+升温+保温+排凝+开模分段落求和，含各段零值容错 | clean-room/轮胎硫化 | C2 | 3 | 简单 |
| 27 | `FC_DL_TireCureSteamQualityCalc` | DL_Process | FC | 蒸汽干度：由焓差法估算干度 0~1，含超范围判饱和/过热 | clean-room/轮胎硫化 | C2 | 3 | 简单 |
| 28 | `FB_DL_TireCureMoldTempWatch` | DL_Process | FB | 模温监视：上下模温差、超限去抖、加热失效判据，输出报警与趋势方向 | clean-room/轮胎硫化 | C2 | 3 | 简单 |
| 29 | `FB_DL_TireCureBlowdownWatch` | DL_Process | FB | 排凝监视：按周期累计冷凝水量与排凝阀动作次数比对，判阀堵/泄漏 | clean-room/轮胎硫化 | C3 | 3 | 简单 |
| 30 | `FB_DL_TireCurePressSeq` | DL_Process | FB | 硫化机合模状态机：装胎→合模→一次定型→二次定型→硫化→泄压→开模→卸胎，含故障兜底与每相超时 | clean-room/轮胎硫化 | C5 | 3 | 复杂 |
| 31 | `FC_DL_JiggerLiquorRatioCalc` | DL_Process | FC | 浴比：由液量与被染物重量算 L/kg，含重量零闸与工艺区间判定 | clean-room/间歇式溢流染色与丝光整理 | C2 | 4 | 简单 |
| 32 | `FC_DL_JiggerRampRateCalc` | DL_Process | FC | 升温速率：由温差与设定时间算 ℃/min，含时间零闸与纤维允许速率上限 | clean-room/间歇式溢流染色与丝光整理 | C2 | 4 | 简单 |
| 33 | `FC_DL_OverflowDyeFlowCalc` | DL_Process | FC | 溢流循环流量：由喷嘴数、孔径与泵压算 m³/h，含孔径零闸 | clean-room/间歇式溢流染色与丝光整理 | C2 | 4 | 简单 |
| 34 | `FC_DL_MercerCausticPickupCalc` | DL_Process | FC | 丝光碱液带液率：由轧余率与碱浓算带碱量 g/kg 布，含浓度零闸 | clean-room/间歇式溢流染色与丝光整理 | C3 | 4 | 简单 |
| 35 | `FC_DL_MercerShrinkageCalc` | DL_Process | FC | 丝光收缩率：由处理前后经纬密度算收缩百分比，含密度零闸与负值判异常 | clean-room/间歇式溢流染色与丝光整理 | C2 | 4 | 简单 |
| 36 | `FC_DL_BleachChemicalDoseCalc` | DL_Process | FC | 漂白剂投加量：由浴比、目标浓度与有效氯含量算 kg，含有效氯零闸 | clean-room/间歇式溢流染色与丝光整理 | C3 | 4 | 简单 |
| 37 | `FC_DL_DyeExhaustionCalc` | DL_Process | FC | 上染率：由初始与残液吸光度（浓度）算百分比，含初始浓度零闸与超 100% 判异常 | clean-room/间歇式溢流染色与丝光整理 | C3 | 4 | 简单 |
| 38 | `FC_DL_DyeShadeDeltaCalc` | DL_Process | FC | 色差 ΔE：CIE76 Lab 欧氏距离，附判定阈值分级（合格/返修/回修） | clean-room/间歇式溢流染色与丝光整理 | C3 | 4 | 简单 |
| 39 | `FB_DL_MercerCausticConcWatch` | DL_Process | FB | 碱浓度监视：超限去抖、补水联动请求、连续失效计数，输出报警 | clean-room/间歇式溢流染色与丝光整理 | C2 | 4 | 简单 |
| 40 | `FB_DL_JiggerBatchRecipeSeq` | DL_Process | FB | 染缸批次运行状态机：进布→进液→升温→保温→降温→水洗→出布，含步序跳转保护、故障兜底与总超时 | clean-room/间歇式溢流染色与丝光整理 | C4 | 4 | 复杂 |

## 近邻比对声明（difflib 0.88 以上）

- 无 ≥0.88 近邻。

## 未被采纳候选（留痕）

- `FC_DL_KilnSpecificHeatCalc` 类：在册已有 `FC_DL_KilnSpecificHeatCalc`，撞名驳回。
- `FC_DL_CementMillLoadCalc` 类：在册已有，撞名驳回。
- `FB_DL_EwmaFilter`/`FC_DL_ExpMovingAvgCalc` 族（工业 SPC 方向）：在册已有 EWMA 2 件 + 移动平均 2 件 + 直方图 3 件 + 离群 2 件，语义邻域拥挤，整族驳回改期。
- `FC_DL_DyeLiquorRatioCalc`：在册已有同义件（浴比），本轮 D 族改用 `FC_DL_JiggerLiquorRatioCalc` 并以「间歇式染缸 + 工艺区间判定」为差异点，见近邻声明。

## 编码席派单要点

- 批次 1=A 族 10 件、批次 2=B 族 10 件、批次 3=C 族 10 件、批次 4=D 族 10 件；每批一次调用内按序号顺序写盘。
- 全部 DL_Process，路径 `C:\Library\DL_Process\<Name>.st`。
- 每件文件头 4 行：`(* 名称 / 分类 / 复杂度 / 开源溯源：clean-room 自研，无外部代码 *)`。
- 硬规则 R1~R16 全适用；本族重点：R4 防除零/非有限、R5 同行中英双语注释、R6 状态机 ENUM+CASE 含 ELSE、R7 TON/R_TRIG 无条件刷新。
- **R19 强化（连续 3 轮同型）**：判据层与出口实值通路必须同源；非有限闸不得只置 xValid，必须闸断 REAL 输出。
- **R24（R90 新增）**：禁止「先 LIMIT 夹到工艺量程再判是否超量程」，判据必须取原始值。
- **R25（R90 新增）**：所有锁存状态量必须有安全初值（冷启动专项），待机相必须显式赋值。