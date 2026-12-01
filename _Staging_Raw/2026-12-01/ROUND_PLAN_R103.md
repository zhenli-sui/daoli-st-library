# ROUND PLAN R103 — 2026-12-01 · 补差冲刺 44 件

> **规划席**：S1 规划查重官（WS-01-PLAN 工艺规划位）｜**班次**：SH-R103 ｜**工单**：WO-R103
> **交付目标**：44 件（5 族连号 1-10 / 11-20 / 21-30 / 31-40 / 41-44）
> **配额执行**：复杂 **C4 = 8 件**（上限 8，用满不超）｜简单 **C2/C3 = 36 件**
> **唯一输入**：本表 + `r103_targets.json`（44 条，机器可读）。WS-03 按 `no` 序号、**每族一次调用**批量写盘。
> **本席只做规划，未写任何 `.st` 代码。**

---

## 〇、前置状态（全部实跑取证，非记忆）

| 项 | 实测值 | 取证命令 / 出处 |
|---|---|---|
| `INDEX_REGISTRY.json` 在册组件 | **2285**（`total_components`=2285，`len(components)`=2285，一致） | `python -c "json.load(...)['total_components']"` |
| 磁盘 `.st` 实际文件 | **2285** | `ls -1 DL_Base/*.st DL_MathData/*.st DL_Algo/*.st DL_Device/*.st DL_Motion/*.st DL_Process/*.st \| wc -l` |
| 分目录：Base/MathData/Algo/Device/Motion/Process | 266 / 483 / 252 / 392 / 234 / 658 | `counts` 字段与磁盘逐目录计数一致 |
| **磁盘差集（registry ↔ 磁盘）** | **reg-disk = 0 / disk-reg = 0** | `_names_r103.txt` 与 registry 名称集合双向差集，均空 |
| 名称清单 | `_Staging_Raw/2026-12-01/_names_r103.txt` **2285 行** | `wc -l` |
| 库版本 | v2.89.0（`last_updated` 2026-12-01T06:35） | registry 头部 |
| 本轮 44 名与在册交集 | **0**（区分大小写全字匹配 = 0；小写匹配 = 0） | 见 §四 ① |
| 候选队列 `candidate_queue.jsonl` | ⚠ **当日目录无此文件**（R100 起队列落在 `_Staging_Raw/candidate_queue.jsonl` 旧路径，2026-12-01 目录未派生当日副本） | `ls _Staging_Raw/2026-12-01/ \| grep -i queue` → 空；改以 `HARVEST_2026-12-01.md` 台账取证 |
| 候选池现值（替代取证） | 总 **319** 条 ｜ green **236**（74.0%）/ yellow 83 / red 0 ｜ 可用未消费 **303** | `_Staging_Raw/HARVEST_2026-12-01.md` §三 |
| 当日采集产出 | 仓 20 ｜ 文件 0 ｜ **新增候选 0**（检索式已饱和） | 同上 §二、§五 |
| 源矩阵尾部 | 已读 `SOURCE_HUNTING_MATRIX.md` 尾 100 行（R73~R77+ 采集台账，绿区占比 70~100%） | `tail -100` |

> **结论**：本轮 44 件**不可能依赖开源增量**（当日新增候选 0），全部走「自研原创 / 行业族」标签，与本轮族域真空度一致；库内 2285 件与磁盘零差集，规划不存在「规划已存在文件」的风险。

---

## 一、班次信息与目标

| 项 | 内容 |
|---|---|
| 班次 / 工单 | SH-R103 / WO-R103（LINE-A 补差冲刺） |
| 目标件数 | 44（F1~F4 各 10 + F5 微型族 4） |
| 复杂上限 | C4 = 8（F1~F4 各 2，F5 = 0） |
| 简单下限 | 36（F1~F4 各 8 + F5 全 4） |
| 分类落点 | DL_Motion 20 / DL_Algo 10 / DL_Process 10 / DL_Base 4（六目录中四目录，未堆单一目录） |
| 形态 | FC 23 / FB 21 |
| 写盘总预算 | **7200 行**（区间 7000~8000，逐族预算见 §五） |
| 落盘产物 | `ROUND_PLAN_R103.md`（本文件）+ `r103_targets.json`（44 条）+ `_gen_r103_targets.py`（生成与取证脚本，可复跑） |

---

## 二、族清单与真空域证据

### 2.1 判据

族级真空判据沿用本席守则：**族核心词根在全库 2285 条名称中小写子串命中 = 0** 为真空；命中 1~2 且有明确工艺区分 → 可用但须逐件规避；**命中 ≥3 → 族级饱和，整族换域**（R93 教训：3 条族级冲突即整族废弃重排）。

实测口径：`_names_r103.txt` 2285 条，`python` 小写子串计数，非记忆。

### 2.2 采用 5 族

| 族 | 工艺域 | 分类 | 件数 | 核心词根实测 | 真空判定 |
|---|---|---|---|---|---|
| **F1** | 连铸结晶器非正弦振动与二冷水量控制 | DL_Motion | 10 | `caster` **0** / `continuouscast` **0** / `moldosc` **0** | ✅ 真空。`mold` 6 命中全为注塑模/轮胎模/砂型（`InjectionMoldClampSeq`、`MoldCoolingZoneSeq`、`MoldingLineSandSeq`、`TireCure*`×3），无一件连铸结晶器；`oscillat` 1 = `FC_DL_OscillationIndex`（控制回路振荡指标，非机械振动）；`strand` 2 = 电缆绞合 → **本族禁用 `Strand` 词**，铸坯一律 `Shell`/`Slab` |
| **F2** | **SMT 表面贴装（贴片机）** — *原定「轮胎硫化机液压合模与胶囊定型」整族换域* | DL_Motion | 10 | `smt` **0** / `smd` **0** / `stencil` **0** / `pickplace` **0** / `placement` **0** | ✅ 真空。辅助词 `feeder` 5（物料给料类，非编带飞达）、`nozzle` 3（喷淋/气嘴）、`vision` 2（通用视觉）、`gantry` 6（通用龙门）均为**通用件**，无一件 SMT 工艺件 |
| **F3** | 沥青混合料配合比与马歇尔指标 | DL_Algo | 10 | `asphalt` **0** / `marshall` **0** / `gradation` **0** / `bitumen` **0** / `aggregate` 0（`aggreg` 3 全为 `*Aggregator` 统计类假阳性） | ✅ 真空。`void` **0** / `paver` **0** / `screed` **0** / `pugmill` **0**；`compaction` 3 为药片压片/电极压实，非同轴 |
| **F4** | 空分装置深冷精馏与膨胀机（ASU） | DL_Process | 10 | `cryogen` **0** / `expander` **0** / `coldbox` **0** / `airsep` **0** / `nitrogen` **0** / `argon` **0** / `turbine` **0** | ✅ 真空。`asu` 7 命中**全为假阳性**（`CoatingGapMeasure`/`CycleTimeMeasure`/`DutyCycleMeasure`/`FrequencyMeasure`/`MeasureInputLatch`/`CaSulfurMolarRatioCalc` 等 `Measu` 子串），ASU 三字母作为整词 **0 命中** |
| **F5** | 真空制盐蒸发结晶与盐浆密度（微型族） | DL_Base | 4 | `vacuumsalt` **0** / `saltcryst` **0** / `magma` **0** / `motherliquor` **0** / `salt` **0** / `halite` **0** | ✅ 真空（族根）。但**邻件 1 件需规避**：`crystal` 1 = `FB_DL_CrystallizerVacuumCtrl`（结晶罐真空控制 + 按锤度算沸点升高），`evaporat` 2 = 糖浆/麦汁蒸发 → 本族**不碰「真空泵分级投运 / 沸点升高」**，改打盐浆密度、晶粒均匀度、介稳区、母液富集 4 个空白面 |

### 2.3 整族换域记录（F2）— 必须记账，不许偷偷改单件

| 项 | 内容 |
|---|---|
| 原定族 | **F2 轮胎硫化机液压合模与胶囊定型**（主控交底：`vulcaniz=0`、相关词根 ≤1） |
| 实测否决依据 | **`tirecure` = 10 命中**，恰为一整套已交付族；`tire` = 10；`bladder` = 1；`mold` 6（含轮胎模 3 件）；`press` 64（通用压力域饱和）。已存在件：`FB_DL_TireCurePressSeq`（**硫化机合模序状态机**，含装胎→合模→一次定型→二次定型→硫化→泄压→开模→卸胎十相）、`FC_DL_TireCurePressForceCalc`（**合模力**）、`FC_DL_TireCureBladderSteamCalc`（**胶囊定型蒸汽**）、`FC_DL_TireCureMoldTempWatch`、`FC_DL_TireCureMoldCycleTimeCalc`、`FC_DL_TireCureDegreeCalc`、`FC_DL_TireCureEquivalentTimeCalc`、`FC_DL_TireCureSteamQualityCalc`、`FC_DL_TireCureTempGradientCalc`、`FB_DL_TireCureBlowdownWatch` |
| 判定 | 原定 F2 的 4 个核心工艺面（合模 / 胶囊定型 / 硫化 / 泄压）**与既有 10 件逐一对应**，属 **族级饱和 10 ≥ 3**，按 R93 教训判「整族换域」，不做单件换名抢救 |
| 处置 | **整族换域 → F2′ SMT 表面贴装（贴片机）**，分类沿用交底的 `DL_Motion`（贴片机即高速多轴平台，域-层匹配），件数 10、2 C4 + 8 简单保持不变 |
| 影响面 | 仅族域与名称变更；分类、件数、复杂度配比、连号区间（11-20）均不变，不影响 S0 配额 |

### 2.4 族域间交叉预检

`Caster` / `Smt` / `Asphalt` / `Asu` / `SaltCryst` 五族根两两无子串包含关系，族内共享同一族根 token，**族级冲突 = 0**，不存在跨族抢域；亦不触碰 R102 已占的 `Bof` / `Galv` / `Gasif` / `Grain` 四根。

---

## 三、44 件明细表

> 复杂度判档：C2 = 20~130 行纯函数或单状态机 FB；C3 = 多段 CASE / 多相 FB（≤200 行）；C4 = 多状态机 / 多段 CASE / ≥25 错误码。
> 「档」= 复杂（C4）/ 简单（C2/C3）。同族连号，S3 可一次调用整族派生。

### F1 · 连铸结晶器非正弦振动与二冷水量控制（batch=`CasterOsc`，no 1-10，DL_Motion）

| 序号 | 组件名 | 分类 | kind | 族 | 复杂度 | 用途（一句话） | 档 |
|---|---|---|---|---|---|---|---|
| 1 | FC_DL_CasterOscWaveformCalc | DL_Motion | FC | CasterOsc | C2 | 非正弦振动波形离散化：振幅/振频/偏斜率→上下行时间比与位移-速度-加速度曲线表 | 简单 |
| 2 | FC_DL_CasterNegStripRatioCalc | DL_Motion | FC | CasterOsc | C2 | 负滑脱时间与负滑脱率由波形+拉速反算，附振痕深度经验估算 | 简单 |
| 3 | FC_DL_CasterOscLeadRateCalc | DL_Motion | FC | CasterOsc | C2 | 振动领先率与同步误差计算，给出最佳振频匹配区间 | 简单 |
| 4 | FC_DL_CasterMoldSlagFeedCalc | DL_Motion | FC | CasterOsc | C2 | 保护渣消耗速率与渣膜厚度：断面周长/拉速/渣耗 kg/t → L/min 与 mm | 简单 |
| 5 | FB_DL_CasterOscTableAxisLimit | DL_Motion | FB | CasterOsc | C3 | 振动台伺服轴运动封装：软限位、加速度/加加速度限幅、跟随误差分级 | 简单 |
| 6 | FB_DL_CasterOscSyncGuard | DL_Motion | FB | CasterOsc | C3 | 振动-拉速同步偏差守护：超限降速并跨拍锁存待复位（R20） | 简单 |
| 7 | FB_DL_CasterSecondaryWaterCtrl | DL_Motion | FB | CasterOsc | C3 | 二冷水比水量随拉速比例给定，四段冷却区独立参数化，低水量联锁 | 简单 |
| 8 | FC_DL_CasterShellThicknessCalc | DL_Motion | FC | CasterOsc | C2 | 坯壳厚度平方根定律与冶金长度，mm/min↔m 双向换算（R23） | 简单 |
| 9 | **FB_DL_CasterStartCastSeq** | DL_Motion | FB | CasterOsc | **C4** | **开浇全序状态机：准备-引锭-起步-拉速爬坡-过渡坯-正常浇注-封顶，28 项错误码、断点续行** | **复杂** |
| 10 | **FB_DL_CasterWidthRampSeq** | DL_Motion | FB | CasterOsc | **C4** | **结晶器在线调宽过渡序状态机：窄面松开-步进调宽-夹紧-锥度复核，26 项错误码、同拍竞态防误动** | **复杂** |

**F1 简单件签名骨架（8 件同骨架，只变工艺段/量程）**
`FC`：`IN(fValA,fValB,fValC,fSpeed, nSegCnt) OUT(fOut1,fOut2,bValid)`；
`FB`：`IN(bEnable,bReset,fSp,fAct,fLim,tHold) OUT(fOut,bReady,bFault,nErrCode)`。

### F2 · SMT 表面贴装（batch=`SmtMount`，no 11-20，DL_Motion）

| 序号 | 组件名 | 分类 | kind | 族 | 复杂度 | 用途（一句话） | 档 |
|---|---|---|---|---|---|---|---|
| 11 | FC_DL_SmtPlaceTactTimeCalc | DL_Motion | FC | SmtMount | C2 | 贴装节拍与理论产能：XY 梯形曲线+取放时间 → s/点 与 CPH（R23） | 简单 |
| 12 | FC_DL_SmtTapeIndexCalc | DL_Motion | FC | SmtMount | C2 | 编带飞达步距推进与剩余料数：4/8/12mm 编带、空料计数、跨拍剩余锁存（R20） | 简单 |
| 13 | FC_DL_SmtPickDepthCalc | DL_Motion | FC | SmtMount | C2 | 吸嘴取料下压深度与 Z 补偿：元件厚度+盖膜厚度+基板翘曲叠加 | 简单 |
| 14 | FC_DL_SmtVisionOffsetCalc | DL_Motion | FC | SmtMount | C2 | 视觉对中偏差→XYθ 补偿量：像素↔mm 标定与旋转中心解耦（R23） | 简单 |
| 15 | FB_DL_SmtMountHeadAxisLimit | DL_Motion | FB | SmtMount | C3 | 贴装头 Z/θ 轴限幅封装：软限位、碰撞探测、吸嘴偏摆抑制 | 简单 |
| 16 | FB_DL_SmtFeederBankGuard | DL_Motion | FB | SmtMount | C3 | 飞达组料尽/编带断裂/供料异常联锁：位号级报警+整机降速，跨拍锁存（R20/R21） | 简单 |
| 17 | FB_DL_SmtPickBlowSeq | DL_Motion | FB | SmtMount | C3 | 吸嘴吸取/吹卸四相时序与真空度闭环：真空不足重取、吹卸残余吸附检测 | 简单 |
| 18 | FC_DL_SmtStencilSqueegeeCalc | DL_Motion | FC | SmtMount | C2 | 锡膏印刷刮刀速度/压力与开口面积比 → 锡膏转移量（R23） | 简单 |
| 19 | **FB_DL_SmtNozzleSwapSeq** | DL_Motion | FB | SmtMount | **C4** | **吸嘴自动更换序状态机：回库-吹卸-对位-插拔-校验-复位，25 项错误码、多库位轮换与同拍竞态防护** | **复杂** |
| 20 | **FB_DL_SmtBoardMountSeq** | DL_Motion | FB | SmtMount | **C4** | **整板贴装批次序状态机：进板-夹紧-标记识别-逐点贴装-复检-出板，30 项错误码、断点续贴** | **复杂** |

**F2 简单件签名骨架**：`FC` = `IN(fGeom/fSpd/fTol 等 4 REAL + nCnt) OUT(fOut1,fOut2,bValid)`；`FB` = `IN(bEnable,bReset,fSp,fAct,fLim,tS) OUT(eState,fOut,bDone,bFault,nErrCode)`。族内变体维度：**编带规格 4/8/12 mm**、**吸嘴数 4/8/12 支**、**贴装头相数 2/4/6 相**。

### F3 · 沥青混合料配合比与马歇尔指标（batch=`AsphaltMix`，no 21-30，DL_Algo）

| 序号 | 组件名 | 分类 | kind | 族 | 复杂度 | 用途（一句话） | 档 |
|---|---|---|---|---|---|---|---|
| 21 | FC_DL_AsphaltGradationPassCalc | DL_Algo | FC | AsphaltMix | C2 | 级配通过率与级配曲线：12 级筛孔累计通过率、级配指数、规范包络越界判定 | 简单 |
| 22 | FC_DL_AsphaltMarshallModulusCalc | DL_Algo | FC | AsphaltMix | C2 | 马歇尔稳定度/流值 → 马歇尔模数 kN/mm，含温度与加载速率修正 | 简单 |
| 23 | FC_DL_AsphaltVoidParamCalc | DL_Algo | FC | AsphaltMix | C2 | 空隙率 VV/VMA/VFA：毛体积密度、理论最大密度与沥青用量三算 | 简单 |
| 24 | FC_DL_AsphaltBinderFilmCalc | DL_Algo | FC | AsphaltMix | C2 | 沥青膜厚 μm：比表面积与有效沥青含量量纲换算（R23，算例 11.1 μm） | 简单 |
| 25 | FB_DL_AsphaltDrumTempCtrl | DL_Algo | FB | AsphaltMix | C3 | 骨料烘干滚筒出口温度闭环：燃烧器前馈+超温切断+湿料低温联锁 | 简单 |
| 26 | FB_DL_AsphaltBinderTankCtrl | DL_Algo | FB | AsphaltMix | C3 | 沥青罐双区加热保温：导热油阀分程、高温老化保护、罐位联锁 | 简单 |
| 27 | FB_DL_AsphaltHotBinGuard | DL_Algo | FB | AsphaltMix | C3 | 热料仓料位/溢料/串仓联锁：五仓分级、满仓禁卸、串仓锁存（R20） | 简单 |
| 28 | FC_DL_AsphaltMixTempWindowCalc | DL_Algo | FC | AsphaltMix | C2 | 拌和与压实温度窗口：黏温曲线（Saal 式）反算等黏温度区间与施工裕度（R23） | 简单 |
| 29 | **FB_DL_AsphaltMixDesignSeq** | DL_Algo | FB | AsphaltMix | **C4** | **配合比设计试验序状态机：试拌-成型-击实-养生-稳定度/流值-体积指标-报告，27 项错误码** | **复杂** |
| 30 | **FB_DL_AsphaltRapTransitionSeq** | DL_Algo | FB | AsphaltMix | **C4** | **RAP 再生料掺配过渡序状态机：新旧料比例切换、温度补偿、阶梯过渡，26 项错误码** | **复杂** |

**F3 简单件签名骨架**：`FC` = `IN(afSieve/afRetain 数组 + fPct/fSg 等 4 REAL) OUT(fR1,fR2,fR3,bValid)`；`FB` = `IN(bEnable,bReset,fSp,fAct,fLim,tS) OUT(fOut,fErr,bReady,bFault,nErrCode)`。族内变体维度：**筛孔级数 8/12 级**、**试件组数 3/4/6 组**、**料仓数 4/5/6 仓**。

### F4 · 空分装置深冷精馏与膨胀机 ASU（batch=`AsuPlant`，no 31-40，DL_Process）

| 序号 | 组件名 | 分类 | kind | 族 | 复杂度 | 用途（一句话） | 档 |
|---|---|---|---|---|---|---|---|
| 31 | FC_DL_AsuProductYieldCalc | DL_Process | FC | AsuPlant | C2 | 进塔空气量与氧氮氩物料平衡：Nm³/h 标态换算与氧提取率（R23，算例 91.1%） | 简单 |
| 32 | FC_DL_AsuTraceImpurityCalc | DL_Process | FC | AsuPlant | C2 | 分子筛出口微量杂质（CO₂/碳氢）残留裕度与露点当量折算，ppm/ppb↔℃ | 简单 |
| 33 | FC_DL_AsuExpanderIsentropicCalc | DL_Process | FC | AsuPlant | C2 | 透平膨胀机等熵效率与制冷量：进出口 p/T → 焓降与单位制冷量 kJ/kg | 简单 |
| 34 | FC_DL_AsuO2PurityCalc | DL_Process | FC | AsuPlant | C2 | 产品氧纯度与粗氩馏分氧含量关系：上塔回流比与氩提取率联算 | 简单 |
| 35 | FB_DL_AsuExpanderSpeedGuard | DL_Process | FB | AsuPlant | C3 | 膨胀机超速/喘振/带液三路判据分级保护，超速即切并跨拍锁存（R20） | 简单 |
| 36 | FB_DL_AsuLowerTowerLevelCtrl | DL_Process | FB | AsuPlant | C3 | 下塔液空液位闭环：节流阀分程+高低限联锁，防液泛与抽空 | 简单 |
| 37 | FB_DL_AsuPerliteGuard | DL_Process | FB | AsuPlant | C3 | 冷箱珠光砂保温监测：温度梯度、结霜点定位、跑冷率分级报警（R20 锁存） | 简单 |
| 38 | FC_DL_AsuCooldownRateCalc | DL_Process | FC | AsuPlant | C2 | 冷箱冷却降温速率与积液时间估算：℃/h 与 h 换算（R23，算例 4.5 K/h → 49 h） | 简单 |
| 39 | **FB_DL_AsuMolecularSieveSwitchSeq** | DL_Process | FB | AsuPlant | **C4** | **分子筛纯化器切换再生序状态机：吸附-卸压-加热-冷吹-充压-并列，25 项错误码、双塔同拍互斥** | **复杂** |
| 40 | **FB_DL_AsuColdBoxCooldownSeq** | DL_Process | FB | AsuPlant | **C4** | **冷箱冷却积液开车序状态机：吹扫-降温-下塔积液-上塔积液-调纯-出氧，31 项错误码、断点续行** | **复杂** |

**F4 简单件签名骨架**：`FC` = `IN(fP/fT/fFlow/占位比 4 REAL + nCnt) OUT(fR1,fR2,fR3,bValid)`；`FB` = `IN(bEnable,bReset,fSp,fAct,fLim,tS) OUT(fOut,bReady,bFault,nErrCode)`。族内变体维度：**塔器数（下塔/上塔/氩塔）1/2/3 塔**、**膨胀机台数 1/2 台**、**分子筛塔数 2/3 塔**。

### F5 · 真空制盐蒸发结晶与盐浆密度（batch=`SaltCryst`，no 41-44，DL_Base）

| 序号 | 组件名 | 分类 | kind | 族 | 复杂度 | 用途（一句话） | 档 |
|---|---|---|---|---|---|---|---|
| 41 | FC_DL_SaltCrystMagmaDensityCalc | DL_Base | FC | SaltCryst | C2 | 盐浆（晶浆）密度↔固含量互算：NaCl 溶解度温度修正 + 母液夹带（R23，算例 1290 kg/m³ ↔ 9.4 %vol / 203 g/L） | 简单 |
| 42 | FC_DL_SaltCrystUniformityCalc | DL_Base | FC | SaltCryst | C2 | 晶粒分级粒径分布：筛分级数组 → D10/D50/D90、变异系数 CV 与均匀度指数 | 简单 |
| 43 | FC_DL_SaltCrystMetastableWidthCalc | DL_Base | FC | SaltCryst | C2 | 介稳区宽度与过饱和度裕度：饱和浓度温变曲线 → 可用过饱和窗口与晶核爆发判据（R23） | 简单 |
| 44 | FB_DL_SaltCrystMotherLiquorGuard | DL_Base | FB | SaltCryst | C3 | 母液排放与杂质富集联锁：SO₄²⁻/Ca²⁺Mg²⁺ 富集累计、定时定量排放、跨拍锁存（R20/R21） | 简单 |

### 3.5 分布自检

| 维度 | 实测 | 判定 |
|---|---|---|
| 件数 | 10 + 10 + 10 + 10 + 4 = **44** | ✅ |
| 复杂度 | C2 23 / C3 13 / **C4 8** | 复杂 8 = 上限，简单 36 ✅ |
| 每族配比 | F1~F4 均 8 简单 + 2 C4（C4 固定落在各族 9、10 号）；F5 全 4 件简单（C2/C3） | ✅ |
| kind | FC 23 / FB 21 | ✅ |
| 分类 | DL_Motion 20 / DL_Algo 10 / DL_Process 10 / DL_Base 4 | ✅ 未堆单目录 |
| 借号区间 | 1-10 / 11-20 / 21-30 / 31-40 / 41-44 五段连续无空洞 | ✅ S3 可整族一次调用 |
| 模拟量出口 | **44/44** 均有 REAL 或 REAL 数组输出（脚本断言 `无OUT模拟量: []`） | ✅ 硬约束 6 |
| 跨拍锁存件 | F1 no6、F2 no12/16、F3 no27、F4 no35/37、F5 no44（共 7 件） | ✅ 每族 ≥1（R20/R21） |
| 量纲换算件（带算例） | F1 no8、F2 no11/14/18、F3 no24/28、F4 no31/38、F5 no41/43 | ✅ 每族 ≥1（R23） |

---

## 四、四查结论（逐条留痕，证据为数字）

### ① 名称查重 — 命中 **0**

```
库内在册名称条数 = 2285
本表件数 = 44
名称全字匹配命中(区分大小写) = 0
名称小写匹配命中(不区分大小写) = 0
本表内部去重后条数 = 44 (应=44)
```
- 取证：`_names_r103.txt`（2285 条，由六个目录 `ls *.st` 去扩展名生成）与 `INDEX_REGISTRY.json` 的 `components[].name` **双向差集均为 0**，故名称清单与在册索引等价。
- 另加 **令牌级近似查重**：按 CamelCase 切段，滤掉通用命名词（`calc/ctrl/seq/guard/limit/axis/time/rate/temp/level/param/ratio/offset…`）后，比较**工艺宾语段**，判据「非通用宾语段交集 ≥1 且 Jaccard > 0.34」→ **疑似条数 = 0**。初版曾有 12 个名字触发（如 `SmtPlaceCycleTimeCalc` 与 `TireCureMoldCycleTimeCalc`/`AsrsCycleTimeCalc` 共用 `cycle+time` 三词），已全部改名规避，见 §六 驳回清单。

### ② 语义查重 — 同宾语/同工艺邻件逐族核

| 族 | 最接近的库内件（实测命中数） | 判定 |
|---|---|---|
| F1 | `mold` **6**：`InjectionMoldClampSeq` / `MoldCoolingZoneSeq` / `MoldingLineSandSeq` / `TireCureMoldTempWatch` / `MoldClampForceCalc` / `TireCureMoldCycleTimeCalc` | 全为**注塑模 / 砂型 / 轮胎模**，无连铸结晶器 → 不重叠 |
| F1 | `oscillat` **1**：`FC_DL_OscillationIndex`（控制回路振荡指标，统计量） | 本族为**机械振动波形与负滑脱**，参数体系（振幅 mm / 振频 cpm / 偏斜率）完全不同 → 不重叠 |
| F1 | `strand` **2**：`CableStrandingLayLengthCalc`、`StrandTensionAtWinderCalc`（电缆绞合） | **token 撞域**，故本族**全面禁用 `Strand`**，铸坯一律用 `Shell` → 已规避 |
| F1 | `tundish` **0** / `slab` **0** / `mould` **0** | 连铸专有词全空 → 新增可占 |
| F2 | `pick` **6**（`PickAndPlaceStation` 通用拾放工站）、`gantry` **6**（`GantrySyncAxis` 等通用龙门）、`vision` **2**（`VisionLightBank`/`VisionResultGate`）、`nozzle` **3**（喷淋/气嘴）、`feeder` **5**（粘结剂/玻璃/失重给料） | 全为**通用平台级**件；本族 10 件均为 SMT 专有工艺面（编带步距、吸嘴取放深度、锡膏刮刀面积比、贴装节拍 CPH）→ 不重叠，且无一件复用其名称宾语 |
| F3 | `compaction` **3**（`TabletCompactionSeq` 压片 / `CompactionPressureCalc` / `ElectrodeCompactionRatioCalc`）、`roller` **7**（全为 `*Controller` 子串假阳性）、`mix` **5**、`batch` **15**、`weigh` **29** | 马歇尔指标域（稳定度/流值/VV/VMA/VFA/膜厚/级配）**全空**；已刻意**不碰称量/配料称量**（`weigh` 29 已饱和），只做计算与温控 → 不重叠 |
| F3 | `binder` **1**（`BinderFeederSeq` 粘结剂给料）、`film` **4**（漆膜/冰膜/薄膜电阻） | 沥青结合料 ≠ 粘结剂给料；沥青膜 ≠ 漆膜 → 宾语不同，不重叠 |
| F4 | `column` **3**：`ColumnDpCtrl`（**石化精馏塔压差**）、`ColumnDpSteadyWatch`、`DistillColumnStartupSeq`（全回流建立→稳定→切产品） | 石化精馏 ≠ 深冷空分（本族为分子筛纯化 + 冷箱积液 + 膨胀机制冷，无回流比概念）。为彻底避让，本族**不用 `Column`/`Startup` 词**，改 `LowerTower`/`Cooldown`/`Switch` → 已规避 |
| F4 | `oxygen` **2**：`BofOxygenFlowCalc`（转炉吹氧）、`GasifOxygenCoalRatioCalc`（氧煤比） | 均为**耗氧侧**计量，本族为**产氧侧**纯度/提取率 → 方向相反，不重叠 |
| F4 | `distillat` **0** / `rectif` **0** / `expander` **0** / `coldbox` **0** | 空分专有词全空 |
| F5 | `crystal` **1**：`FB_DL_CrystallizerVacuumCtrl`（结晶罐真空控制 + 锤度算沸点升高 + 真空泵分级投运） | **本族唯一实质邻件**。已规避：本族 4 件**不碰真空泵/沸点升高**，改做盐浆密度、晶粒均匀度、介稳区、母液富集 → 功能面正交 |
| F5 | `evaporat` **2**（糖浆/麦汁蒸发）、`brine` **1**（RO 浓水流量）、`salt` **0** / `magma` **0** / `halite` **0** | 食品/水处理蒸发 ≠ 真空制盐；`magma`（晶浆）为制盐专有词 0 命中 |

### ③ 量纲/单位合理性（每族关键单位 + R23 算例）

| 族 | 关键单位（逐件标注于 `interface` 与注释要求） | R23 算例（S3 必须写进注释） |
|---|---|---|
| F1 | 振幅 **mm**、振频 **cpm**(次/min)、偏斜率 **-**、拉速 **m/min** 与 **mm/s** 双写、比水量 **L/kg** 与 **L/min**、坯壳 **mm**、冶金长度 **m**、渣耗 **kg/t**、渣膜 **mm** | no8：拉速 1.2 m/min=20 mm/s，凝固系数 24 mm/min^0.5，停留 60 s → 坯壳 = 24×√1 = **24 mm**，冶金长度 = 20×24²/… ⇒ 报 **~10.7 m**（S3 按 √t 展开并给中间量） |
| F2 | 行程 **mm**、加速度 **m/s²**、节拍 **s/点** 与 **CPH**、编带步距 **mm**（4/8/12）、吸嘴下压 **mm**、真空 **kPa**、锡膏体积 **mm³**、面积比 **-**、像素标定 **px/mm** | no11：行程 600 mm、加速度 30 m/s² → 梯形段 2√(0.6/30)=**0.283 s**，加取放 2×12 ms=0.024 s → 0.307 s/点 → **11 700 CPH** |
| F3 | 筛孔 **mm**（0.075~37.5，12 级）、通过率 **%**、稳定度 **kN**、流值 **mm**、模数 **kN/mm**、毛体积密度 **g/cm³**、比表面积 **m²/kg**、膜厚 **μm**、油石比 **%**、温度 **℃** | no24：比表面积 4.5 m²/kg、有效沥青 4.9 %、沥青密度 1030 kg/m³ → 每 kg 集料沥青体积 5.0×10⁻⁵ m³ ÷ 4.5 m² = **11.1 μm** |
| F4 | 空气/产品 **Nm³/h**、压力 **bar(a)**、温度 **K** 与 **℃** 双写、等熵效率 **%**、制冷量 **kJ/kg** 与 **kW**、露点 **℃** / 杂质 **ppm, ppb**、降温速率 **K/h** | no31：进塔空气 110 000 Nm³/h（O₂ 20.95 %）→ 氧资源 23 045 Nm³/h，产氧 21 000 Nm³/h → 提取率 **91.1 %**；no38：220 K 温降 ÷ 4.5 K/h → **48.9 h ≈ 49 h** |
| F5 | 密度 **kg/m³**、固含 **%vol** 与 **g/L**、温度 **℃**、粒径 **mm**、CV **%**、过饱和度 **-**、介稳区 **K**、富集比 **-** | no41：盐浆 1290 kg/m³，母液 1200、盐晶 2160 → 固含 = (1290−1200)/(2160−1200) = **9.4 %vol** = **203 g/L** |

> 写盘硬要求：所有 `REAL` 入参/出参在声明行用 `//` 标注物理量与单位，**禁止无单位裸数值**；`Nm³/h` 与 `m³/h` 必须显式区分并给出标态条件（0 ℃、101.325 kPa）。

### ④ 复杂度分布

| 族 | 件数 | C2 | C3 | **C4** | 简单小计 | 档位判定 |
|---|---|---|---|---|---|---|
| F1 CasterOsc | 10 | 5 | 3 | **2** | 8 | ✅ |
| F2 SmtMount | 10 | 5 | 3 | **2** | 8 | ✅ |
| F3 AsphaltMix | 10 | 5 | 3 | **2** | 8 | ✅ |
| F4 AsuPlant | 10 | 5 | 3 | **2** | 8 | ✅ |
| F5 SaltCryst | 4 | 3 | 1 | **0** | 4 | ✅ |
| **合计** | **44** | **23** | **13** | **8** | **36** | ✅ 复杂 8 / 简单 36 |

C4 八件 = no9、10、19、20、29、30、39、40，全部为「多状态机 / 多段 CASE / ≥25 错误码」的序控 FB，与 C4 判档定义逐条对齐（25~31 项错误码已在 `purpose` 写明）。

---

## 五、给 WS-03 的写盘指令

### 5.1 执行顺序与调用方式（**每族一次调用，共 5 次**）

| 步 | 族 | no 区间 | 分类目录 | 文件数 | 行数预算 | 调用方式 |
|---|---|---|---|---|---|---|
| 1 | F1 CasterOsc | 1-10 | `C:\Library\DL_Motion\` | 10 | **1710** | 一次调用整族派生（1 个族模板 + 10 组工艺参数） |
| 2 | F2 SmtMount | 11-20 | `C:\Library\DL_Motion\` | 10 | **1710** | 同上 |
| 3 | F3 AsphaltMix | 21-30 | `C:\Library\DL_Algo\` | 10 | **1710** | 同上 |
| 4 | F4 AsuPlant | 31-40 | `C:\Library\DL_Process\` | 10 | **1710** | 同上 |
| 5 | F5 SaltCryst | 41-44 | `C:\Library\DL_Base\` | 4 | **360** | 同上（微型族，一次调用 4 件） |
| — | **合计** | 1-44 | 4 个目录 | **44** | **7200** | 5 次调用 |

行数预算拆解（每族 F1~F4 同构）：5 件 FC/C2 × 90 行 = 450；3 件 FB/C3 × 120 行 = 360；2 件 FB/C4 × 450 行 = 900 ⇒ **1710 行/族**。F5：3 × 80 + 1 × 120 = 360。**总预算 7200 行，落在 7000~8000 区间中段**，上浮 10 % 仍不超 8000。

### 5.2 逐件硬性写盘要求（缺失即 S4 退回）

1. **头注释七件套**：组件名 / 子库 / 类型 / 复杂度 / 版本 1.0.0 / R103 轮次 / 功能 / 开源溯源（本轮统一填「道莅 clean-room 自研，ST 开源生态实测族根 0 命中，无外部代码引入，License MIT」）/ 边界条件 / 修订历史。
2. **接口合规**：只用 `VAR_INPUT` / `VAR_OUTPUT` / `VAR_IN_OUT` / `VAR`；**禁止 `PROPERTY` / `METHOD` / `DOWNTO` / `LOWER_BOUND` / `UPPER_BOUND`**；禁止 `SHL`/`SHR` 以字面量作首参（若需移位，先赋中间变量）。
3. **注释定界**：只用半角 `(* *)` 或 `//`，**禁止全角 `（` `）` 作定界**；全角标点只允许出现在中文注释正文内。
4. **模拟量出口（R19 故障出口）**：44 件均须有 REAL 或 REAL 数组输出；每个故障出口必须**改写安全值**（阀位→0.0 / 速度给定→0.0 / 加热功率→0.0 / 水量→最低安全流量），不得只置 `bFault` 而保留危险输出。
5. **状态机铁律**：`ENUM` + `CASE` + `ELSE` 安全兜底；`TON`/`TOF`/`R_TRIG` 在 `CASE` 之外**主周期无条件刷新**；故障锁存**必证解除可达**（禁止 `IF NOT bEnable AND NOT bFault` 型恒假解除）；C4 八件的错误码段须写进头注释且与 `nErrCode` 分支一一对应。
6. **跨拍锁存（R20/R21）**：no6、12、16、27、35、37、44 七件必须有跨拍保持量 + 安全初值（上电首拍不得以未初始化值参与判据）；no12 的剩余料数、no16 的位号报警、no27 的串仓锁存、no37 的跑冷率累计、no44 的富集累计为**必须跨拍**项。
7. **量纲（R23）**：§四③ 表内算例数字**原样写入头注释**并给中间量；`Nm³/h` 须注明标态条件。
8. **族内一致性**：同族 8 件简单件**共用同一骨架**，只改工艺段/量程/相数常量；**禁止同族 10 件各写一套骨架**（S5 会判族内重复）。
9. **命名**：文件名 = POU 名；BOOLEAN 前缀统一 `b`（实测库内 `bDone` 153 件 / `bFault` 583 件占优，`xDone` 仅 27 件，故不用 `x`）；数组前缀 `af`(REAL) / `ab`(BOOL) / `an`(INT)。

### 5.3 落盘后必做

- 更新 `INDEX_REGISTRY.json`（`total_components` 2285 → 2329，各子库 `counts` 增量 +20/+10/+10/+4）。
- 更新四个子库 `VERSION.md` + `MANUAL_DL_*.md` + 顶层 `CHANGELOG.md` / `README.md` / `LIBRARY_MANUAL.md`（R103 段）。
- 回写 `ROADMAP.md` 勾选；本表 `r103_targets.json` 为唯一交付真源，若某件无法实现，**回报本席改派**，不得自行替换条目名。

---

## 六、风险与备选

### 6.1 风险清单

| # | 风险 | 等级 | 缓解 |
|---|---|---|---|
| 1 | **F2 换域未经主控复核**：原定「轮胎硫化」被实测判族级饱和 10 命中后由本席整族换为 SMT。若 S0 认为 SMT 域越出本期工艺主题，可整族回退 | **高** | §2.3 已留完整否决证据与 10 件备选名；回退代价 = 仅重生成 `r103_targets.json` 的 11-20 段，不影响其他 34 件 |
| 2 | F1 二冷水/保护渣 3 件（no4/7/8）本质偏工艺，落在 `DL_Motion` | 中 | 本席已全部按「拉速比例给定 / 速度链耦合」措辞收在运动域内；若 S5 判越层，**整族 3 件改挂 `DL_Process`**（一次性说明，不偷偷改单件） |
| 3 | F2 与通用拾放/龙门/视觉件邻接（`PickAndPlaceStation`=1、`Gantry*`=6、`Vision*`=2） | 中 | 10 件均为 SMT 专有参数面，无一件复用其宾语；§四② 已逐条留证 |
| 4 | F4 no40 `ColdBoxCooldownSeq` 与 `DistillColumnStartupSeq`（石化精馏开车序）同属「序控开车」 | 中 | 工艺段不同（冷箱积液/调纯 vs 全回流切产品），且已避开 `Column`/`Startup` 词；若 S5 判近义，备选名 `FB_DL_AsuPurificationRampSeq` |
| 5 | F5 no41/43 与 `CrystallizerVacuumCtrl` 同处结晶域 | 中 | 已严格避开真空泵/沸点升高；若仍判重，F5 可缩为 3 件并把 no43 换 `FC_DL_SaltCrystSolubilityTempCalc`（`solute` 类词根 0 命中） |
| 6 | C4 八件每件 450 行，8 件占 3600 行 = 总预算 50 % | 中 | S3 可对 no10/20/30/40 四件降为 400 行（合计省 200 行），仍 ≥7000 下限 |
| 7 | 当日无新增开源候选（hunt 新增 0），44 件全为自研原创 | 低 | 与「真空域」定位一致；溯源标签统一 `自研原创/行业族-*`，不虚构来源 |

### 6.2 驳回清单（被四查拦下的名字 / 族域）

| 被拦对象 | 拦下原因 | 与谁冲突（实测数字） | 处置 |
|---|---|---|---|
| **整族：轮胎硫化 Vulcaniz** | **族级饱和** | `tirecure` **10**、`tire` **10**、`bladder` **1**、`mold` **6**；核心工艺面 4 项全被 `TireCurePressSeq`/`TireCurePressForceCalc`/`TireCureBladderSteamCalc`/`TireCureDegreeCalc` 覆盖 | **整族换域 → F2′ SMT 表面贴装** |
| 单件 `FC_DL_CasterMoldPowderFeedCalc` | token 撞域（`powder`/`feed`） | `SagFeedLimitCalc`、`PowderFillDensityCalc`、`MoldClampForceCalc` 共 3 件 | 改 `FC_DL_CasterMoldSlagFeedCalc`（`moldslag` 0 命中） |
| 单件 `FB_DL_CasterMoldWidthRampSeq` | token 撞域（`mold`+`seq`） | `MoldCoolingZoneSeq`、`InjectionMoldClampSeq` | 改 `FB_DL_CasterWidthRampSeq`（`widthramp` 0 命中） |
| 单件 `FC_DL_SmtPlaceCycleTimeCalc` | 三词撞名（`cycle`+`time`+`calc`） | `TireCureMoldCycleTimeCalc`、`AsrsCycleTimeCalc`、`VacuumPumpdownTimeCalc` | 改 `FC_DL_SmtPlaceTactTimeCalc`（`tacttime` 0 命中） |
| 单件 `FC_DL_SmtTapeAdvanceCalc` | token 撞名（`advance`） | `HelicalTurnAdvanceCalc` | 改 `FC_DL_SmtTapeIndexCalc`（`tapeindex` 0 命中） |
| 单件 `FC_DL_SmtNozzlePickDepthCalc` | token 撞名（`nozzle`） | `NozzleClogIndexCalc`、`AirNozzleConsumptionCalc` | 改 `FC_DL_SmtPickDepthCalc`（`pickdepth` 0 命中） |
| 单件 `FB_DL_SmtNozzleVacuumCtrl` | token 撞名（`ctrl`+`vacuum`） | `CrystallizerVacuumCtrl` 等 `vacuum` **17** 件 | 改 `FB_DL_SmtPickBlowSeq`（`pickblow` 0 命中） |
| 单件 `FB_DL_SmtNozzleChangeSeq` | token 撞名（`change`+`seq`） | `PotlineAnodeChangeSeq`、`ColorChangeSeq`、`ChangeoverSequence`（`change` 19 件） | 改 `FB_DL_SmtNozzleSwapSeq`（`nozzleswap` 0 命中） |
| 单件 `FB_DL_AsphaltRapBlendSeq` | token 撞名（`blend`+`seq`） | `PowderBlendDoseSeq`、`MultiTankBlendSeq` | 改 `FB_DL_AsphaltRapTransitionSeq`（`raptransition` 0 命中） |
| 单件 `FC_DL_AsuAirMassBalanceCalc` | 三词撞名（`air`+`balance`+`calc`） | `GrateCoolerAirBalanceCalc`、`SoundSpeedAirCalc`、`SaccharificationSugarBalanceCalc` | 改 `FC_DL_AsuProductYieldCalc`（`productyield` 0 命中） |
| 单件 `FC_DL_AsuDewPointMarginCalc` | 三词撞名（`dew`+`point`+`calc`） | `DewPointSurfaceRiskCalc`、`DewPointSpreadCalc`、`DewPointCalc` 共 3 件 | 改 `FC_DL_AsuTraceImpurityCalc`（`traceimpurity` 0 命中） |
| 单件 `FB_DL_AsuColdLossGuard` | token 撞名（`loss`+`guard`） | `PhaseLossGuard`、`GrainShrinkLossGuard` | 改 `FB_DL_AsuPerliteGuard`（`perlite` 0 命中） |
| 单件 `FC_DL_SaltCrystSizeSpreadCalc` | token 撞名（`size`） | `GranuleSizeD50Calc`（D50 同轴）、`SizeApplicatorPickupCalc` | 改 `FC_DL_SaltCrystUniformityCalc`（`uniformity` 3 件均非结晶域） |
| 单件 `FB_DL_CasterMoldOscAxisLimit`（初稿） | `Mold`+`Limit` 与注塑族邻接 | `FB_DL_MoldClampForceCalc`、`AxisSoftLimitGuard` | 改 `FB_DL_CasterOscTableAxisLimit`（保留设备宾语 `OscTable`，与通用轴工具区分） |
| 族域备选：湿法冶金萃取 | 邻件占位 | `mix` 5 含 `FB_DL_ReMixerSettlerSeq`（混合澄清槽）；`leach` 2 为漂白/白土 | **未采用**（备用）；选 SMT |
| 族域备选：选矿浮选 | 破碎磨矿已占 | `crusher` 3、`mill` 4、`thicken` 2 | **未采用**（备用，族根 `flotation` 0 仍可用，留作下轮） |
| 族域备选：真空制盐扩族至 10 件 | 邻件冲突超限 | `crystal` 1 + `evaporat` 2 + `brine` 1 = 4，扩族必撞真空/沸点面 | **缩为 4 件微型族**（本轮配额即如此） |

### 6.3 备选池（若 S3 回报某件不可实现，本席按下表替换，不改序号）

| 原序号 | 备选名 | 分类 | 复杂度 |
|---|---|---|---|
| 3 | FC_DL_CasterOscFreqOptCalc（振频寻优） | DL_Motion | C2 |
| 14 | FC_DL_SmtVisionPixelScaleCalc（像素标定） | DL_Motion | C2 |
| 28 | FC_DL_AsphaltMarshallFlowCalc（流值单算） | DL_Algo | C2 |
| 34 | FC_DL_AsuArYieldCalc（氩提取率） | DL_Process | C2 |
| 43 | FC_DL_SaltCrystSolubilityTempCalc（溶解度温变） | DL_Base | C2 |

—— **R103 规划完毕。本席未写任何 `.st`；44 件唯一性、族真空度、量纲与复杂度配比均以实测数字留痕，交 WS-03 写盘。**
