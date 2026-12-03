# S5 质量审校报告 · R103 · WS-05-INSPECT

| 项 | 值 |
|---|---|
| 班次 / 工单 | SH-R103 / WO-R103 |
| 席位 | S5 质量审校官（WS-05-INSPECT，dlf-inspector） |
| 审校对象 | 44 件新增件（F1 CasterOsc 10 / F2 SmtMount 10 / F3 AsphaltMix 10 / F4 AsuPlant 10 / F5 SaltCryst 4） |
| 上游输入 | S4_VERDICT_R103（44/44 PASS）＋ `_gate_R103.json`（AU-01：BLOCK 0 / MAJOR 38 / PASS 6） |
| 本席产出 | `S5_REVIEW_R103.md` ＋ 机检明细 `_s5_prefill_r103.json` / `_s5_l4b_r103.json` / `_s5_deadcodes.json` |
| 纪律 | 只审不改；不参与规划；不判自己修过的件 |
| 时间 | 2026-12-01 |

## 0. 结论汇总

| 指标 | 数值 |
|---|---|
| 审校件数 | **44** |
| PASS | **19** |
| BLOCK | **0** |
| MAJOR | **3**（件：`FB_DL_CasterWidthRampSeq` / `FB_DL_CasterStartCastSeq` / `FB_DL_SmtFeederBankGuard`） |
| MINOR | **25**（含上述 3 件；其中 22 件仅 MINOR） |
| 拒收（语义重复） | **0** |
| 三道去重命中 | ① 名称 **0** ｜ ② 语义拒收 **0**（27 件有邻接，全判有效变体）｜ ③ 指纹：签名同构 **19 件**（软指纹，不判重）、词根全同 **0** |
| 数值回代 | **12 件**（F1 3 / F2 2 / F3 3 / F4 2 / F5 2）；最大偏差 **0.000 %** |

**放行结论：19 件可入库；3 件 MAJOR 派 S6 修后回本席复检（复检人须声明非同一人）；22 件 MINOR 可带缺陷入库并登入技术债台账；拒收 0 件，S0 无需越位裁定。**

---

## 1. 三道去重（全量 44 件）

### ① 名称查重 — 命中 0

- 库口径：`C:\Library\INDEX_REGISTRY.json`，`total_components = 2285`（**不采用目录扫描口径**——44 件已落库，目录扫描会把自身误判为库内存量，v1 脚本即因此得 44/44 假命中，已废弃）。
- 比对方式：全名精确（区分大小写）＋ 规范化同义（去前缀 `FB_`/`FC_`/`I_`、去 `DL_` 域标、驼峰拆词后小写拼接）＋ 大小写变体。
- 结果：44 件在 2285 名中**全部无命中**。
- 附注：注册表 120 件缺 `file_path` 字段，按 6 个 category 目录（`DL_Base/DL_MathData/DL_Algo/DL_Device/DL_Motion/DL_Process`）回退解析成功，可解析 2285/2285。

### ② 语义查重 — 拒收 0（27 件有邻接，逐条判有效变体）

筛选口径：`function_tags` 交集 ≥2 **或** 名称词根交集 ≥2 → 得 27 件邻接候选，逐条比对"物理对象 / 量纲 / 域闸 / 判据阶"。

| 本批件 | 对照库内件 | 重叠面 | 差异面（判有效变体依据） | 结论 |
|---|---|---|---|---|
| `FB_DL_CasterOscTableAxisLimit` | `FB_DL_AxisSoftLimitGuard` / `FB_DL_AxisSoftLimitPredict` | 软限位 + 跟随误差 + 钳位骨架同构 | 物理对象：结晶器振动台双轴（Z 位置 mm + θ 角 °），含角速度抑制与压装力碰撞回退；通用件只有单轴位置 | 有效变体 |
| `FB_DL_CasterOscSyncGuard` | `FB_DL_MultiAxisSyncErrGuard` | 多轴同步偏差锁存 + 跳闸 | 本件同步对象为"拉速-振频"跨物理量（m/min vs cpm），判据为 `fOscPerMpm` 换算后的频率偏差；通用件为同量纲轴间偏差 | 有效变体 |
| `FB_DL_CasterStartCastSeq` | `FB_DL_BushingDrawStartSeq` / `FB_DL_BofBlowCycleSeq` | 9 相冷启动时序 | 相序与判据完全不同（液位/分区温度/引锭/起步/过渡/正常/封顶）；本件含 8 区温度矩阵全零判据 | 有效变体 |
| `FB_DL_CasterWidthRampSeq` | `FB_DL_CasterStartCastSeq`（同批） | 同为 C4 状态机 + 相计数 + 相超时 | 本件为四面锥度步进 + 同拍竞态硬互斥 + 断点续行，与开浇时序无重叠相 | 有效变体（族内分工） |
| `FB_DL_SmtMountHeadAxisLimit` | `FC_DL_SwivelHeadTiltLimitCalc` | 贴装头 Z/θ 限位 | 本件为 FB（跨拍保持 `_fZCmd/_fThCmd` + 碰撞锁存），对照件为无状态 FC 纯计算 | 有效变体 |
| `FB_DL_SmtPickBlowSeq` | `FB_DL_BofBlowCycleSeq` | 吹气时序 + TON 相位 | 本件对象为吸嘴拾取吹气（真空-正压切换），相序与压力判据不同 | 有效变体 |
| `FB_DL_SmtNozzleSwapSeq` | `FB_DL_TireCurePressSeq`（饱和换域件） | 换装/换模时序 | 对象已由轮胎硫化换域为吸嘴轮换；本件含轮换索引与库存在位判据 | 有效变体（换域即为去重手段） |
| `FC_DL_AsphaltBinderFilmCalc` | `FC_DL_PaintFilmThicknessCalc` / `FC_DL_IceWaterFilmThkCalc` | 膜厚 = 体积/面积 | 本件为沥青胶浆裹附膜厚（油石比 → 比表面积 → μm），量纲链与材料常数完全不同 | 有效变体 |
| `FB_DL_AsphaltDrumTempCtrl` | `FB_DL_StarchJetCookerTempCtrl` / `FB_DL_PeltierTempCtrl` | 温度闭环 + 分程阀 | 本件含"湿料低温联锁"与老化双区，执行器为燃烧器开度 %，非电加热 | 有效变体 |
| `FB_DL_AsphaltBinderTankCtrl` | `FB_DL_TankN2BlanketCtrl` | 罐区双区温控 | 本件为沥青罐（老化高温 + 罐位低联锁），对照件为 N2 惰化压力 | 有效变体 |
| `FC_DL_AsuProductYieldCalc` | `FC_DL_WortExtractYieldCalc` / `FC_DL_ReProductPurityCalc` | 收率/提取率 | 本件含物料平衡反推废氮流量与氩潜力，判据为 `_bBalance` | 有效变体 |
| `FB_DL_AsuLowerTowerLevelCtrl` | `FB_DL_TankLevelCtrl` / `FB_DL_SyrupEvaporatorLevelCtrl` | 液位闭环 | 本件判据为"下塔压差过低 → 阀位强迫"，非常规液位 PID | 有效变体 |
| `FC_DL_SaltCrystMagmaDensityCalc` | `FC_DL_UnderflowDensityCalc` / `FC_DL_PowderFillDensityCalc` | 密度 → 固含量 | 本件为盐浆三相（晶浆/母液/饱和）体积分数 + 饱和度，含 `fDensity >= fLiquor` 域闸 | 有效变体 |
| `FC_DL_SaltCrystUniformityCalc` | `FC_DL_DepositionUniformityCalc` / `FC_DL_BlendUniformityCalc` | 均匀度指标 | 本件为筛分级配 D10/D50/D90 + 加权变异系数 CV，输入为筛孔/筛余双数组 | 有效变体 |
| 其余 13 件 | 邻接件 | 均为 "C2 计算 + 三段闸" 结构层邻接 | 物理对象/量纲/域闸常数各不相同 | 有效变体 |

**防误杀说明**：同族不同阶（C2/C3/C4）、REAL/LREAL 精度变体、不同协议方言未计入重复。本批无跨协议方言件。

### ③ 指纹 / 签名查重

- 指纹口径：`kind + 排序后输入前缀序列 + 输出前缀序列 + 入出数 + CASE 相数` → sha1[:16]；另建词根集指纹（api）。
- **接口签名全同 19 件**（均为 FC 类结构桶）：`b,ff f | 4 出` ×7、`b,b,f,f,n | 5 出` ×4、`b,b,f,f,f,n | 6 出` ×5、`b,f,f,f,f | 5 出` ×1。
  - 例：`FC_DL_AsphaltGradationPassCalc` / `FC_DL_SaltCrystUniformityCalc` 签名完全一致（皆为 `bEnable, 数组入, 数组出, bValid, bFault, nErrCode`）——**二者物理对象不同（沥青矿料级配 vs 盐结晶筛分），不判重**。
  - 判定：**结构性软指纹，不可单独判重**（本库 2285 件中该桶本身已有上百件），须叠加语义才成立。
- **词根集全同 0 件**（api 指纹无碰撞）。
- 结论：指纹层**拒收 0**。

---

## 2. L4 静态出口分析（五子项，全量 44 件）

> 这是 L2 100% PASS 下仍能抓出缺陷的唯一防线。逐件建出口赋值图＋顶层 IF 分支配对，机检明细见 `_s5_l4b_r103.json`。

### ① 每个 `VAR_OUTPUT` 在每条返回路径上是否都有赋值

- 机检初筛：20 件存在"某分支未写某出口"缺口，共 38 个 (件, 变量) 对。
- 逐个人工回查后 **真缺口 0 个**，分类如下：

| 类型 | 件数 | 证据（行号） | 判定 |
|---|---|---|---|
| 段 1 常量预置覆盖 | 17 件 | `FC_DL_CasterNegStripRatioCalc:97` `bFault := FALSE`；`FC_DL_CasterOscWaveformCalc:101-102,108`（两表 + bFault）；`FC_DL_SmtPlaceTactTimeCalc:76`；`FC_DL_AsphaltBinderFilmCalc:79`；`FC_DL_AsphaltGradationPassCalc:95`；`FC_DL_AsuO2PurityCalc:76-79`；`FB_DL_AsphaltHotBinGuard:93-94`（bFault/nErrCode）等 | **FP**（预置即安全值，故障分支无需重写） |
| 裁决块外无条件单点写 | 4 件 | `FB_DL_AsphaltMixDesignSeq:473` / `FB_DL_AsphaltRapTransitionSeq:455` / `FB_DL_AsuMolecularSieveSwitchSeq:516` / `FB_DL_AsuColdBoxCooldownSeq:549` 均为 `eState := _eState`（FB 末行，无条件执行） | **FP**（`eState` 不在裁决块内写，是设计） |
| 多行语句漏识别 | 1 件 | `FB_DL_SmtMountHeadAxisLimit:218-219` `bInPos := bEnable AND (...)`＋续行 `AND (...)`——实为一条跨行赋值，机检正则只匹配单行 | **FP**（三分支均有写：L206 / L212 / L218） |

- **结论：① 0 缺陷。**

### ② 故障分支的出口值是否引用了原始入参（禁止）

- 机检命中 8 件 9 处，逐处回查：

| 件:行 | 赋值 | 是否真缺陷 | 依据 |
|---|---|---|---|
| `FB_DL_CasterWidthRampSeq:393` | `afNarrowFaceSp[_nIdx] := afNarrowFacePos[_nIdx]` | **真缺陷（MAJOR）** | 见 §5-M1 |
| `FB_DL_CasterOscSyncGuard:182` | `fCastSpeedOut := fCastSpeedSp` | 否 | 位于 ELSE **正常分支**（L179），段 3 已过闸 |
| `FB_DL_CasterOscTableAxisLimit:240` | `bInPos := bEnable AND (...)` | 否 | ELSE 正常分支；`bEnable` 为 BOOL 许可位，无 NaN 可能 |
| `FB_DL_CasterSecondaryWaterCtrl:235` / `FB_DL_AsphaltBinderTankCtrl:263` / `FB_DL_AsphaltDrumTempCtrl:210` / `FB_DL_AsuLowerTowerLevelCtrl:229` | `bReady := bEnable AND _bFin AND _bDom` | 否 | 均为 ELSE 正常分支的就绪判据，BOOL |
| `FB_DL_SmtFeederBankGuard:208` | `bDegrade := (_nAlarmCnt >= nDegradeCnt)` | 否 | 报警分支但输出为 BOOL，入参 INT 无 NaN |
| `FB_DL_CasterWidthRampSeq:406` | `afNarrowFaceSp[_nIdx] := afNarrowFacePos[_nIdx]` | 否 | ELSE 正常分支，闸后执行（`_bFin/_bDom/_bOutFin` 全过） |

- **结论：② 真缺陷 1 处**（`FB_DL_CasterWidthRampSeq:393`）。

### ③ 出口赋值是否只有一个最终裁决段

- 机检：35 件存在"裁决块外出口写点"。逐点分类（常量字面量 / 非常量表达式）：
  - 非常量外部写点仅 5 处：`FB_DL_AsphaltHotBinGuard:236`（`nErrCode := _nCode`，实位于段 9 裁决 IF 内，机检把段 10 当裁决块所致）、`MixDesign:473` / `RapTransition:455` / `AMS:516` / `ColdBox:549`（`eState := _eState` 单一出口映射）。
  - 其余全部为段 1 常量预置（`:= 0.0` / `:= FALSE` / `:= 0` / `:= E_DL_xxx.eIdle`）。
- 抽查 9 件 C3/C4 件的裁决段结构，均为"**段 N 唯一裁决：故障侧 → 正常侧**"，典型：
  - `FB_DL_SmtMountHeadAxisLimit:195-222`（三分支，5 出口全覆盖）
  - `FB_DL_AsphaltBinderTankCtrl:233-265`（四分支，4 出口全覆盖）
  - `FB_DL_SmtBoardMountSeq:370-392`（两分支，5 出口全覆盖）
  - `FB_DL_AsphaltHotBinGuard:219-237 段 9 定标志 + 239-258 段 10 单点写出口`（两段职责分离，非双裁决）
- **结论：③ 0 缺陷。**

### ④ 使能 / 超时 / 许可三者的互斥关系

8 件 C4 逐件核验（相超时判据形态）：

| 件 | 相超时判据行 | 形态 | 互斥性核验 |
|---|---|---|---|
| `FB_DL_CasterStartCastSeq` | L346 | `tonPhase.Q AND (NOT _bFaultLatch) AND (_eState <> eCssFault)` | 三量齐备 |
| `FB_DL_CasterWidthRampSeq` | L341 | 同上（eCwrFault） | 三量齐备 |
| `FB_DL_SmtNozzleSwapSeq` | L308 | 同上（eSnsFault） | 三量齐备 |
| `FB_DL_SmtBoardMountSeq` | L342 | 同上（eSbmFault） | 三量齐备 |
| `FB_DL_AsuMolecularSieveSwitchSeq` | L439 | `tonWatch.Q AND (_nToCode <> 0)` | 码闸互斥成立 |
| `FB_DL_AsuColdBoxCooldownSeq` | L480 | 同上 | 码闸互斥成立 |
| `FB_DL_AsphaltRapTransitionSeq` | L392 | 同上 | 码闸互斥成立 |
| `FB_DL_AsphaltMixDesignSeq` | L413 | 同上 | 码闸互斥成立 |

- 计时器 IN 一律自复位（R188）：`... AND (NOT tonPhase.Q)` / `AND (NOT tonWatch.Q)` 出现在 8/8 件（如 `StartCast:133-137`、`MixDesign:239-246`）。
- 计时器与 R_TRIG 全部在 CASE 外无条件刷新（R7/R6）：`StartCast:130-137`、`WidthRamp:131-134`、`BoardMount:125-131`。
- `_bPhaseAct`（仅 AMS/ColdBox/Rap/Mix 四件使用）= `(state <> Idle) AND (state <> Done)`，Fault 相亦为 TRUE，但 `tonWatch` 出口另受 `_nToCode <> 0` 闸控，Fault 相 `_nToCode = 0`（`AMS:219` / `MixDesign:235`）→ 不会误报。
- **结论：④ 0 缺陷。**

### ⑤ 状态变量是否被多个 CASE 分支重复写

- 机检：8 件 C4 的 `_eState` 在 8~9 个 CASE 标签内各有写点（如 `BoardMount`：Idle[212,215] / BoardIn[226] / Clamp[238] / MarkId[262] / Mount[285] / Recheck[298] / BoardOut[311] / Done[317] / Fault[322,325]）。
- **CASE 分支天然互斥**（每拍只执行一个标签），多标签各写 `_eState` 是状态机正确范式，不构成重复写缺陷。
- 真正的风险点是"CASE 内 + 段 7 锁存段都写 `_eState`"，逐件核验执行顺序：
  - `BoardMount:348-355`（撤使能 → Idle）**先于** `356-363`（锁存 → Fault），锁存后写胜出，与注释"锁存迁相（解除段之后）"一致 → 正确。
  - `WidthRamp:355-363`、`StartCast:351-368`、`NozzleSwap`、`AMS:455-470`、`ColdBox:498-510`、`Rap:410-420`、`MixDesign:430-445` 同构，顺序一致。
- `_nCode` 亦按同一顺序：CASE 内先赋 → 段 6/7 超时码覆盖 → 段 8 锁存回放（首因优先 `_nCodeLatch`）。
- **结论：⑤ 0 缺陷。**

---

## 3. 定点深查 A 项：R19 出口闸三集合并集（51 条机检告警逐条定性）

> 机检 33 条 `R19_EXIT_FROZEN` + 17 条 `R19_NF_UNGUARDED` + 1 条 `R19_EXIT_MISS`，逐条交叉核验（明细 `_s5_prefill_r103.json`）。

### A-1 `R19_EXIT_FROZEN` 33 条 → 真缺陷 1 条

| 定性 | 条数 | 判据 | 代表件:行 |
|---|---|---|---|
| 假阳性 · 段 1 预置覆盖 | 20 | 首个入参闸之前，全部被点名出口已写常量安全值 | `FC_DL_CasterNegStripRatioCalc:93-98`（6 出口全预置）→ 机检 L47；`FC_DL_SmtTapeIndexCalc:70-75`→L42；`FC_DL_SmtStencilSqueegeeCalc:90-95`→L49；`FB_DL_AsuMolecularSieveSwitchSeq:147-152`→L91 |
| 假阳性 · FC 无独立故障分支 | 9 | 本批 FC 用 `IF 可信 THEN 计算 ELSE 写安全值`，ELSE 即安全侧，无"故障分支"概念 | `FC_DL_AsuProductYieldCalc:141-151`（ELSE L147-150 三出口 + bValid 全写）；`FC_DL_SaltCrystMagmaDensityCalc:146-156`；`FC_DL_SaltCrystUniformityCalc`、`FC_DL_SaltCrystMetastableWidthCalc`、`FC_DL_AsuTraceImpurityCalc`、`FC_DL_AsuExpanderIsentropicCalc`、`FC_DL_AsuO2PurityCalc`、`FC_DL_AsuCooldownRateCalc`、`FC_DL_AsphaltMixTempWindowCalc` |
| 假阳性 · 无预置但裁决块全分支覆盖 | 3 | C3/C4 件在裁决块内三分支各写全部出口，不依赖预置 | `FB_DL_SmtMountHeadAxisLimit:195-222`；`FB_DL_SmtBoardMountSeq:370-392`；`FB_DL_CasterStartCastSeq:381-404` |
| **真缺陷** | **1** | 故障分支出口直写原始入参 | `FB_DL_CasterWidthRampSeq:393`（→ M1） |

### A-2 `R19_NF_UNGUARDED` 17 条 → 真缺陷 0 条

16 条为**机检按变量名匹配、未展开数组元素**所致——这 16 个入参均为数组，其非有限双判写在 `FOR` 循环内按元素执行：

| 件 | 入参 | 双判行号 |
|---|---|---|
| `FB_DL_CasterSecondaryWaterCtrl` | `afRatioLkg` | L124-125 |
| `FB_DL_CasterStartCastSeq` | `afZoneTemps` | L183-184 |
| `FB_DL_CasterWidthRampSeq` | `afNarrowFacePos` | L190-191 |
| `FB_DL_SmtBoardMountSeq` | `afPtVision` | L172-173 |
| `FC_DL_AsphaltGradationPassCalc` | `afSieveMm` / `afRetainPct` | L104-105 / L108-109 |
| `FB_DL_AsphaltBinderTankCtrl` | `afTempSpC` / `afTempActC` | L123,126-127 / L124,128-129 |
| `FB_DL_AsphaltHotBinGuard` | `afBinLevelPct` | L125-132 |
| `FB_DL_AsphaltMixDesignSeq` | `afMarshall` / `afVoidReq` | L188-195 / L190-198 |
| `FB_DL_AsuPerliteGuard` | `afSkinTempC` | L120-133 |
| `FB_DL_AsuMolecularSieveSwitchSeq` | `afBedTempC` | L183-186 |
| `FB_DL_AsuColdBoxCooldownSeq` | `afTempC` | L200-210 |
| `FC_DL_SaltCrystUniformityCalc` | `afSieveMm` / `afRetainPct` | L111-126 / L115-134 |

第 17 条 `FB_DL_AsuPerliteGuard:50` `fColdLossMaxPct`（标量 REAL）确无 `x<>x` 双判，但组态域闸 `L137 (fColdLossMaxPct > DL_APG_EPS) AND (fColdLossMaxPct <= 100.0)` 对 NaN（`NaN > EPS` = FALSE）与 Inf（`Inf <= 100` = FALSE）**等效拦截**，且该值只在本闸内参与比较/乘法 → **无直穿路径，判 FP**，但列 MINOR 记录口径不一致（见 §6-M26）。

### A-3 `R19_EXIT_MISS` 1 条 → 假阳性

`FB_DL_AsphaltBinderTankCtrl:53` 指 `afValveOutPct` 故障分支未赋值、闸前无预置。实查段 8（L233-265）四分支全部写 `afValveOutPct[1]/[2]`：故障侧 L235-236（0.0 全冷却）、老化 L246-247、罐位低 L253-254、正常 L260-261。→ **FP**。

### A-4 R19 补充核验（本席主动扩查）

- **出口非有限闸是否真覆盖三集合并集**：抽查 12 件，`_bOutFin` 均枚举了全部中间量（如 `FC_DL_AsuProductYieldCalc:128-138` 枚举 8 个中间量；`FB_DL_SmtMountHeadAxisLimit:181-184` 枚举 3 个；`FB_DL_CasterWidthRampSeq:369-378` 枚举 `_fTaperTmp` + 4 个 `_afSpTmp` 元素）。
  - **发现**：`FB_DL_CasterWidthRampSeq` 的 `_bOutFin` **未覆盖 `afNarrowFaceSp` 的另一个写源 `afNarrowFacePos`**——这正是 M1 能逃过出口闸的原因（闸只查 `_afSpTmp`，而 L393 写的是 `afNarrowFacePos`）。此项并入 M1 修法要求。
- **R4 除零 23 条**：逐条看除子——13 条为 `DL_*` 常量（`DL_CWF_S2MIN=60.0`、`DL_CWF_M2MM`、`DL_STC_HALF_MM`、`DL_RT_STEPSF=5.0`、`DL_APG_POINTSF=8.0`），7 条有显式 `IF 除子 > EPS` 闸（`FC_DL_SaltCrystUniformityCalc:235` 守 L242/L250；`FC_DL_CasterOscWaveformCalc:206` 守时间比），3 条有域闸（`fSlagDensity`、`_nHead`、`_fAngleUse`）。
  - 重点核 `FC_DL_CasterOscWaveformCalc:141-144`：`_fRUp = 0.5 + _fSkew`，`_fSkew` 钳位 `±DL_CWF_SKEW_MAX = ±0.45`（L92）→ `_fRUp ∈ [0.05,0.95]`、`_fRDown ∈ [0.05,0.95]`，**绝不为 0** → FP。
  - **结论：R4 23 条 0 真缺陷。**

---

## 4. 定点深查 B 项：R20 锁存清零（328 条机检告警抽样定性）

机检 `MINOR:R20_LATCH_NO_CLEAR` 328 条，集中于"首扫/复位沿/撤使能三类清零作用域无注释标注"。8 件 C4 + 3 件 C3 逐件核验清零作用域：

| 件 | 首扫清零 | 复位沿清零 | 撤使能清零 | 换相清零 | 判定 |
|---|---|---|---|---|---|
| `FB_DL_CasterStartCastSeq` | L146（`_nPhaseCnt`） | L157（作用域三） | L352-360 | L212（Idle 相） | 齐备 |
| `FB_DL_CasterWidthRampSeq` | L155 | L166 | L352-358 | L214 | 齐备 |
| `FB_DL_SmtNozzleSwapSeq` | L136 | L147 | L315 附近 | L188 | 齐备 |
| `FB_DL_SmtBoardMountSeq` | L150 | L160 | L349（`_nPhaseCnt`）+ L350（`_nScanCnt`） | CASE 内各相 | 齐备（`_nPtDoneRun` 按设计"不清以不伪造进度"，L347 注释+L382） |
| `FB_DL_AsuMolecularSieveSwitchSeq` | L169-171（`_nPhaseCnt/_nLatch/_tWatchLim`） | L176 | L463 | CASE 各相 L323~L412 | 齐备 |
| `FB_DL_AsuColdBoxCooldownSeq` | L181-183 | L192 | L504 | CASE 各相 L346~L447 | 齐备 |
| `FB_DL_AsphaltRapTransitionSeq` | L174 | L183 | L416 | CASE 各相 L277~L365 | 齐备 |
| `FB_DL_AsphaltMixDesignSeq` | L171 | L180 | L437 | CASE 各相 L271~L388 | 齐备 |
| `FB_DL_AsphaltHotBinGuard`（C3） | L107-117（`_abAlarmTmp/_afLevelTmp/_bOverLatch/_bCrossLtch`） | L118-120 | L201/L205 带回差解除 | — | 齐备（解除路径可到达，带 5 % 回差） |
| `FB_DL_AsphaltBinderTankCtrl`（C3） | L107-114 | L116-118 | L188-193 回差解除 | — | 齐备 |
| `FB_DL_AsuPerliteGuard`（C3） | L107-112 | L114-116 | L188-189 失能即解除 | — | 齐备 |

- **结论：B 项 0 真缺陷。** 328 条属"注释未逐条标注作用域"的版式级告警，不升降级处理（S4 已在 R103 判定中说明本批采用"三类作用域注释"写法，比机检期望更细）。

---

## 5. 定点深查 C 项：R21 保持量安全初值（11 条逐条定性）

| # | 件:行 | 变量 | 类型 | 安全初值来源 | 判定 |
|---|---|---|---|---|---|
| 1 | `FB_DL_CasterSecondaryWaterCtrl:56` | `_afWaterTmp` | `ARRAY[1..4] OF REAL` | **段 1 每拍无条件清零** L89-95（`FOR ... _afWaterTmp[_nIdx] := 0.0`，无 IF 包裹） | FP |
| 2 | `FB_DL_CasterWidthRampSeq:89` | `_afSpTmp` | `ARRAY[1..4] OF REAL` | 段 1 每拍无条件清零 L136-142 | FP |
| 3 | `FB_DL_SmtFeederBankGuard:56` | `_aTapeIn` | `ARRAY[1..16] OF BOOL` | 段 3 每拍无条件派生 L124 | FP（BOOL，FALSE 即安全） |
| 4 | `FB_DL_SmtFeederBankGuard:57` | `_aErrIn` | `ARRAY[1..16] OF BOOL` | 段 3 每拍无条件派生 L125 | FP |
| 5 | `FB_DL_SmtFeederBankGuard:58` | `_abTapeLat` | `ARRAY[1..16] OF BOOL` | 首扫 `IF NOT _bInit` L99-108 → L102 | FP |
| 6 | `FB_DL_SmtFeederBankGuard:59` | `_abErrLat` | 同上 | L99-108 → L103 | FP |
| 7 | `FB_DL_AsphaltBinderTankCtrl:60` | `_afErr` | `ARRAY[1..2] OF REAL` | 首扫 L107-115 → L108-109 | FP |
| 8 | `FB_DL_AsphaltBinderTankCtrl:61` | `_afValve` | `ARRAY[1..2] OF REAL` | 首扫 L107-115 → L110-111（取 `DL_ABT_MID` 中立位） | FP |
| 9 | `FB_DL_AsphaltHotBinGuard:60` | `_afLevelTmp` | `ARRAY[1..5] OF REAL` | 首扫 L107-117 → L110 | FP |
| 10 | `FB_DL_AsphaltHotBinGuard:61` | `_abAlarmTmp` | `ARRAY[1..5] OF BOOL` | 首扫 L107-117 → L111 | FP |
| 11 | `FB_DL_AsuMolecularSieveSwitchSeq:99` | `_afValveTmp` | `ARRAY[1..8] OF REAL` | 首扫 L162-167 → L165（取 `DL_AMS_V_CLOSE` 关阀位） | FP |

- 判据：R21 的实质风险是"上电首拍读到未被赋过的 0.0 并当成有效指令下发"。11 个变量全部在**首个读点之前**由无条件清零段或首扫段赋值，且初值取**工艺安全侧**（关阀/中立/零水量/零料位）→ **真缺陷 0 条，BOOL 误报 3 条（#3/#4/#5/#6 中 3 个 BOOL 数组 + 1 个派生量）**。
- 声明处无 `:=` 初始化器属本库既定范式（"首扫段显式安全初值 + 注释声明"），不额外扣级。

---

## 6. 定点深查 D 项：R23 头注数字与实现一致性

> 每族 ≥2 件，共 **12 件**；把头注算例逐数字代入实现重算，偏差 >0.1 % 即报 MAJOR。**最大偏差 0.000 %**。

| # | 族 | 件 | 头注算例组数 | 复算关键量 | 手算值 | 头注值 | 偏差 |
|---|---|---|---|---|---|---|---|
| 1 | F1 | `FC_DL_CasterOscWaveformCalc` | 6 | T=60/120、rUp=0.6/rDn=0.4、比 1.500、KUp=π/(0.6×0.5)、Kdn=π/(0.4×0.5)、峰值 3.0×Kdn | 0.5 s / 0.6 / 0.4 / 1.500000 / 10.471976 / 15.707963 / 47.123890 | 同 | 0.000 % |
| 2 | F1 | `FC_DL_CasterNegStripRatioCalc` | 9 | 频率换算、周期、Kdn、负滑脱时间、负滑脱率 | 与头注逐位一致（实现 `DL_NSR_S2MIN` 常量链核过） | 同 | 0.000 % |
| 3 | F1 | `FB_DL_CasterSecondaryWaterCtrl` | 8 | 0.24×7.40×1000×1.2＝2131.2 kg/min；四区 852.48/745.92/532.80/426.24；2557.44 L/min；153.446400 m³/h | 2131.2 / 852.48 / 745.92 / 532.80 / 426.24 / 2557.44 / 153.446400 | 同 | 0.000 % |
| 4 | F2 | `FC_DL_SmtPlaceTactTimeCalc` | 5 | 0.6/30 → 2×0.141421=0.282843；节拍 0.306843 s；11732.4 CPH；4 头 0.076711 s → 46929.6 CPH | 0.282843 / 0.306843 / 11732.4 / 0.076711 / 46929.6 | 同 | 0.000 % |
| 5 | F2 | `FC_DL_SmtVisionOffsetCalc` | 7 | 0.5/−0.3 mm、−15°：RotX 0.56060864、RotY −0.16036823、EccX 0.27259336、EccY 2.07055240、补偿 (0.83320200, 1.91018417) | 逐位一致（实现用 `DL_SVO_SIN15/COS15` 常量链） | 同 | 0.000 % |
| 6 | F3 | `FC_DL_AsphaltBinderFilmCalc` | 4 | 4.9/95.1=0.0515247；5.00240E−05 m³；1.11164E−05 m；11.1164 μm | 0.0515247 / 5.00240E−05 / 1.11164E−05 / 11.1164 | 同 | 0.000 % |
| 7 | F3 | `FB_DL_AsphaltBinderTankCtrl` | 7 | 70.0/42.0 %、均值 153.5 ℃、老化 0.0/8052、罐位低 50.0/42.0/8053 | 逐位一致 | 同 | 0.000 % |
| 8 | F3 | `FB_DL_AsphaltMixDesignSeq` | 7 | 12.5 kN≥5.0；28.0≤40.0；4.0∈[3.0,5.0]；16.0≥14.0；OAC=5.2+0.5×(4.0−5.0)=4.70；试件 6 件 | 12.5 / 28.0 / 4.0 / 16.0 / **4.70** / 6 | 同 | 0.000 %（`L376 fOacSpPct + DL_AMD_OAC_GAIN*(_fVoidTmp-afVoidReq[2])` 与算例一致） |
| 9 | F4 | `FC_DL_AsuProductYieldCalc` | 7 | 98000×20.95%=20531；18780×99.6%=18704.88；91.105548 %；废氮反推 79396.5217；氩潜力 915.32 | 20531 / 18704.88 / 91.105548 / 79396.5217 / 915.32 | 同 | 0.000 % |
| 10 | F4 | `FC_DL_AsuCooldownRateCalc` | 7 | 100000 kJ/K×220 K=22,000,000 kJ；净 125 kW → 450000 kJ/h → 4.500000 K/h；220/4.5=48.888889 h | 22,000,000 / 125 / 450000 / 4.500000 / 48.888889 | 同 | 0.000 % |
| 11 | F5 | `FC_DL_SaltCrystMagmaDensityCalc` | 6 | 90/960=0.093750→9.3750 %vol；0.09375×2160=202.5000 g/L；(1200−1000)/7.65=26.1438 %；饱和度 99.4817 % | 0.093750 / 9.3750 / 202.5000 / 26.1438 / 99.4817 | 同 | 0.000 % |
| 12 | F5 | `FC_DL_SaltCrystMetastableWidthCalc` | 6 | Cs=32.6150、S=1.042465、dTeq=7.651934、基准 21.213203、折减 20.576807、指数 0.371872 | 逐位一致 | 同 | 0.000 % |

**D 项结论：12 件 / 65 组数字，偏差 0.000 %，无 MAJOR。** 本库三次 R23 事故（"12 步实现 4 相"/"25h vs 2h"/"1e-6 vs 1e-3"）类型在本批**未复现**——头注算例与实现常量链一致。

> 附带发现（不计 R23 数字偏差）：`FB_DL_CasterStartCastSeq` 头注 L21 称"相计数 2 超时窗 120 s"，实现 `tTimeout` 默认 `T#180S`（L84），头部 L27 又写"相超时窗 180 s"——**同一头注内两处超时窗不一致**，L21 的 120 s 为引锭相特例说明但实现无引锭相专用超时。归入 MINOR（M5 同族）。

---

## 7. 定点深查 E 项：相超时与相计数上限（8 件 C4 逐件）

| 件 | `_nPhaseCnt` 累加行 | 累加作用域 | 类型 | 上限判据 | 超限动作 | 判定 |
|---|---|---|---|---|---|---|
| `FB_DL_CasterStartCastSeq` | L339 | `IF _bPrevState`（L337）内 | 迁移计数 | `L338 _nPhaseCnt < DL_CSS_CNT_HARD`(=200) | L342 码 7822 + 锁存 | ✔ 迁移一次加一 |
| `FB_DL_CasterWidthRampSeq` | L338 | `IF _bPrevState`（L336）内 | 迁移计数 | L337 `< DL_CWR_CNT_HARD` | L343 码 7838 + 锁存 | ✔ |
| `FB_DL_SmtNozzleSwapSeq` | L301 | `IF _bPrevState`（L299）内 | 迁移计数 | L300 `< DL_SNS_CNT_HARD` | L308 相超时 / 计数码 | ✔ |
| `FB_DL_SmtBoardMountSeq` | L335 | `IF _bPrevState`（L333）内 | 迁移计数 | L334 `< DL_SBM_CNT_HARD` | L338 码 7973 + 锁存 | ✔ |
| `FB_DL_AsuMolecularSieveSwitchSeq` | L233 | `IF _bPhaseAct`（L231）内 | **相驻留拍数** | L232 `< DL_AMS_PHASE_MAX` | L439 `tonWatch.Q AND _nToCode<>0` → 码回放 | ✔ 语义为驻留拍 |
| `FB_DL_AsuColdBoxCooldownSeq` | L326 | `IF _bPhaseAct`（L324）内 | 相驻留拍数 | L325 `< DL_CB_PHASE_MAX` | L480 同构 | ✔ |
| `FB_DL_AsphaltRapTransitionSeq` | L237 | `IF _bPhaseAct`（L235）内 | 相驻留拍数 | L236 `< DL_RT_PHASE_MAX` | L392 同构 | ✔ |
| `FB_DL_AsphaltMixDesignSeq` | L251 | `IF _bPhaseAct`（L249）内 | 相驻留拍数 | L250 `< DL_AMD_PHASE_MAX`(=200000) | L413 同构 | ✔ |

**关键核验点（WS-03 曾修过"相计数按每拍累加"缺陷，本批须验证修法）**：
- 4 件纯迁移型（StartCast / WidthRamp / NozzleSwap / BoardMount）累加**严格包在 `IF _bPrevState THEN` 内**，`_bPrevState` 只在转相拍置 TRUE（`StartCast:240/250/263` 等），故"迁移一次加一"成立。
- 4 件驻留型（AMS / ColdBox / Rap / MixDesign）**每拍 +1 是设计语义**（注释"相驻留拍数累加"），并有三重防护：① `< PHASE_MAX` 上限；② 每个相分支内 `_nPhaseCnt := 0` 复位（AMS 8 处、ColdBox 8 处、Rap 6 处、MixDesign 9 处）；③ `tonWatch` 看门狗独立计时。
- **结论：E 项 0 真缺陷，"相计数每拍累加"类缺陷未复现，WS-03 修法（迁移拍 +1 / 驻留拍 +1 分型）正确。**

---

## 8. 数值回代（12 件，四族各 ≥2；最大偏差 0.000 %）

见 §6 表。补充"出口值与手算值逐位对照"的 3 组关键链路：

1. **F1 `FC_DL_CasterOscWaveformCalc`**：输入 `fAmpMm=3.0, fFreqCpm=120.0, fSkewRatio=0.10` → 实现 L139 `_fFreqHz=120/60=2.0 Hz` → L140 `_fPeriodS=1/2=0.5 s`（头注①）→ L141 `_fRUp=0.5+0.10=0.6`（头注②）→ L143 `_fKUp=π/(0.6×0.5)=10.471976`（头注④）→ L144 `_fKDown=π/(0.4×0.5)=15.707963`（头注⑤）→ L145 `_fVelPeakDn=3.0×15.707963=47.123890`（头注⑤）。**6 组全对。**
2. **F3 `FB_DL_AsphaltMixDesignSeq`**：`fOacSpPct=5.2, _fVoidTmp=4.0, afVoidReq[2]=5.0` → L376 `_fOacActTmp = 5.2 + 0.5×(4.0−5.0) = 4.70`（头注⑤）。成型相 `DL_AMD_SPEC_TICK=2`（L153）→ 6 件试件在 `_nPhaseCnt = 2,4,6,8,10,12` 推进完毕，`tonMold` 窗 30 s（L140）充裕（头注⑥ `nSpecDone=6` 成立）。
3. **F4 `FC_DL_AsuCooldownRateCalc`**：`100000×220=22,000,000 kJ`；净功率 125 kW = 450,000 kJ/h；÷100000 kJ/K = **4.500000 K/h**；220 K ÷ 4.5 = **48.888889 h**。实现出口 `fRateKh / fDurationH` 与头注逐位一致。

---

## 9. 缺陷清单

### 9.1 MAJOR（3 条 / 3 件）→ 派 S6

| 编号 | 件:行 | 级别 | 扫查项 | 现象（证据） | 一行修法 |
|---|---|---|---|---|---|
| **M1** | `FB_DL_CasterWidthRampSeq.st:393` | MAJOR | L4-② / R19 | 段 9 故障分支（L379 `IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) OR _bFaultLatch`）内写 `afNarrowFaceSp[_nIdx] := afNarrowFacePos[_nIdx]`，而 `afNarrowFacePos` 正是入参闸 L190-192 判定的对象：该数组任一元素为 NaN/Inf 时 `_bFin := FALSE`（L192）→ 恰好进入本分支 → **NaN/Inf 原样写入四面给定出口**。段 9 的 `_bOutFin`（L369-378）只检查 `_fTaperTmp` 与 `_afSpTmp`，**不覆盖 `afNarrowFacePos`**，故出口闸无法兜底。下游调宽执行机构收到 NaN 位置给定。 | 故障分支改为写已闸安全值：`afNarrowFaceSp[_nIdx] := _afSpTmp[_nIdx];`（段 1 L136-142 已预置 0.0），或引入 `_afSpKeep[_nIdx]` 保存上拍已闸给定并回放；同时在 `_bOutFin`（L369）追加 4 个 `_afSpTmp` 元素已在内、无需再加——**关键是删掉对 `afNarrowFacePos` 的直写**。 |
| **M2** | `FB_DL_CasterStartCastSeq.st:265,269` | MAJOR | L4-② / 码位唯一性 | 同一码 `7812` 承担两种语义与两种级别：L265 `_nCode := 7812; // 信息级：起步拉速偏低，继续等待`；L269 `_nCode := 7812; // 故障级复用：重试耗尽（R90 复用最接近码）` 且紧接着 `_bFaultLatch := TRUE`（L270）。上位机/运维仅凭码 7812 无法判断是"继续等待"还是"已锁存停机"。码表 L32 仅一行 `7812 起步拉速偏低`，"重试耗尽"无独立码位。 | L269 改用独立码位（本件死码 7826「断点续行数据非法」在本 FB 无对应功能，可改注为「起步重试耗尽」；或启用 7828 未定义兜底位）；同步修订码表 L37-38。 |
| **M3** | `FB_DL_SmtFeederBankGuard.st:172` | MAJOR | R23 码表-实现一致性 | `_abTapeLat`（料尽）与 `_abErrLat`（供料异常）两类报警统一落到 L172 `_nCode := 7881; // 信息级：位号级报警`；码表 L27 声明的 `7882 信息级 位号供料异常（去抖到期）` **全文无赋值点**（全文仅 L27 注释出现）。L143 `_abErrLat[_nIdx] := TRUE` 成立的供料异常事件最终报成"料尽"，运维按码 7881 会去换料盘，而真实原因是供料机构故障需维修——处置动作完全相反。 | L170-175 的码判定按锁存来源分流：`IF _abErrLat[_nSlotFirst] THEN _nCode := 7882 ELSE _nCode := 7881`（或在 FOR 内先判 `_abErrLat` 优先），使两码各自可达。 |

### 9.2 MINOR（25 件 / 55 条）→ 可带缺陷入库，登记技术债
> 构成：52 个死码位（M4~M28）＋ 3 条头注声明不符（M29~M31，附于已计入的 3 件内，不新增件数）。

**M4~M28：码表死码位（头注 `错误码表` 段声明、正文全文无赋值点）—— 25 件 / 52 个码位**

| # | 件 | 死码位 | 说明 |
|---|---|---|---|
| M4 | `FC_DL_CasterOscWaveformCalc` | 7701 | 声明「段数越界**已钳位**」，实现 L124 是把 `nSegCnt` 纳入域闸（越界即拒算报 7704），从不钳位 |
| M5 | `FC_DL_CasterOscLeadRateCalc` | 7722 | 声明「领先率设定越界已钳位」，同 M4 形态 |
| M6 | `FC_DL_CasterMoldSlagFeedCalc` | 7731 | 声明「渣耗越界已钳位」，同 M4 形态 |
| M7 | `FB_DL_CasterOscTableAxisLimit` | 7746 | 声明「出口量非有限」独立码，实现 L222 并入 7744「入参**或出口**非有限」→ 出口污染无法与入参污染区分 |
| M8 | `FB_DL_CasterOscSyncGuard` | 7755 | 同 M7 形态（L165-166 并入 7753） |
| M9 | `FB_DL_CasterSecondaryWaterCtrl` | 7765 | 同 M7 形态 |
| M10 | `FB_DL_CasterStartCastSeq` | 7809, 7818, 7819, 7826, 7828 | 7809「引锭未到位」（实现只有 L252 超时 7810）；**7818「振频未跟随」——接口 L63-85 无任何振频反馈入参，声称的保护不可实现**；7819「拉速实测非有限」并入 7802；7826「断点续行数据非法」本件无续行功能；7828「未定义兜底」实际 ELSE 兜底写 7804 |
| M11 | `FB_DL_CasterWidthRampSeq` | 7839, 7851, 7853, 7854, 7856 | 同族形态（出口非有限并入、兜底并入） |
| M12 | `FC_DL_SmtPlaceTactTimeCalc` | 7781 | 出口非有限并入 |
| M13 | `FC_DL_SmtTapeIndexCalc` | 7792 | 同上 |
| M14 | `FB_DL_SmtMountHeadAxisLimit` | 7875 | 同上（L197-203 并入 7872） |
| M15 | `FB_DL_SmtFeederBankGuard` | 7887 | 声明「位号索引越界」，实现索引为固定 `FOR 1..16` 内循环，无外部索引入参 → 该判据无输入源；另 7882 见 M3 |
| M16 | `FB_DL_SmtNozzleSwapSeq` | 7922, 7930, 7932, 7933, 7934, 7935 | 7922 插拔力异常、7932 轮换索引越界、7933/7934 吸嘴不在库、7930 断点续行非法、7935 未定义兜底——六码全文仅注释出现，**无对应赋值点**；是否已并入他码需 S6 逐条确认（本席已核到 7929「相超时（通用）」承担了兜底职责，7935 必为冗余） |
| M17 | `FB_DL_SmtBoardMountSeq` | 7964, 7971, 7979, 7980 | 7964 单点节拍超限、7971 断点续贴数据非法、7979 整板中断、7980 未定义兜底——四码全文仅注释出现，**无对应赋值点**（本件确有断点续贴功能 `_nPtDoneRun`，7971 的缺失意味着续贴起点非法无专用码，已被 L276 的 7965「点数越界」覆盖） |
| M18 | `FB_DL_AsphaltDrumTempCtrl` | 8047 | 声明「出口量非有限」独立码，实现 L190 并入 8044「入参**或出口**非有限」→ 出口污染无法与入参污染区分 |
| M19 | `FB_DL_AsphaltBinderTankCtrl` | 8056 | 同上（L239-240 并入 8054） |
| M20 | `FB_DL_AsphaltHotBinGuard` | 8067 | 同上（L223-224 并入 8065） |
| M21 | `FB_DL_AsphaltMixDesignSeq` | 8085 | 同上 |
| M22 | `FB_DL_AsphaltRapTransitionSeq` | 8115, 8133, 8134 | 8115 出口非有限并入 8113；**8133「含水率读数非有限」/8134「滚筒温度读数非有限」被全局 8113 吞掉**——运维无法定位是哪一路传感器送坏值 |
| M23 | `FB_DL_AsuExpanderSpeedGuard` | 8197 | 出口非有限并入入参非有限码 |
| M24 | `FB_DL_AsuLowerTowerLevelCtrl` | 8206 | 同上 |
| M25 | `FB_DL_AsuPerliteGuard` | 8216, 8218 | 8216 出口非有限并入 8214（L212）；**8218「环境温度超出量程」被并入 8215「组态域越界」（L214）**——把"传感器量程外"误归为"组态参数非法"，处置动作相反 |
| M26 | `FB_DL_AsuMolecularSieveSwitchSeq` | 8235, 8236, 8237, 8254 | 8235 出口非有限并入 8233；**8236 塔号非法被并入 8234「组态域越界或塔号非法」，运维无法区分**；8237 双塔同拍再生冲突、8254 床层温度读数非有限 无实现 |
| M27 | `FB_DL_AsuColdBoxCooldownSeq` | 8265, 8268, 8275, 8288, 8290 | 8265/8268 并入；8275 液位低于下限无判据（只有 8276 超上限）；8288 膨胀机负荷越界——实现 L282-284 是**静默钳位**不报码；8290 积液总时长超限无判据 |
| M28 | `FB_DL_SaltCrystMotherLiquorGuard` | 8337 | 出口非有限并入入参非有限码 |

**M29~M31：头注自检声明与实现不符（不计入件数，附于对应件）**

| 编号 | 件:行 | 现象 | 修法 |
|---|---|---|---|
| M29 | `FC_DL_CasterOscWaveformCalc:36` | 红线自检称"故障侧两条模拟出口（位移表/速度表）与时间比全部改写安全值"，实现 L187-200 故障侧**只写** `fUpDownRatio`/`bValid`，两表靠段 1 L101-102 预置（效果等价，但声明与实现路径不符） | 改注释为"故障侧两表依赖段 1 预置零点，时间比改写安全值 1.0" |
| M30 | `FB_DL_CasterStartCastSeq:21` | 头注称"相计数 2 超时窗 **120 s**"，实现 `tTimeout` 仅 `T#180S`（L84），同头注 L27 又写 180 s | 删除 L21 的 120 s 表述，或为引锭相增设专用超时常量 |
| M31 | `FB_DL_AsuPerliteGuard:50` | `fColdLossMaxPct`（标量 REAL 入参）未做非有限双判，仅靠域闸 L137 `> DL_APG_EPS AND <= 100.0` 等效拦截 | 在段 3 L120-133 补 `fColdLossMaxPct` 的 `x<>x` 与 `(x−x)<>…` 双判，统一口径 |

### 9.3 机检告警定性汇总（供 S0 校准 AU-01 规则）

| 机检码 | 条数 | 真缺陷 | 假阳性 | 假阳性主因 |
|---|---|---|---|---|
| `R19_EXIT_FROZEN` | 33 | **1** | 32 | 未识别"段 1 出口预置"范式与"FC 单 IF/ELSE 安全侧"范式 |
| `R19_NF_UNGUARDED` | 17 | **0** | 17 | 按变量名匹配，未展开数组元素（16 条双判实写在 FOR 内） |
| `R19_EXIT_MISS` | 1 | 0 | 1 | 未识别"四分支全覆盖但无预置" |
| `R21_NO_SAFE_INIT` | 11 | **0** | 11 | 未识别"首扫 `IF NOT _bInit` 段安全初值"范式 |
| `R20_LATCH_NO_CLEAR` | 328 | **0** | 328 | 未识别"三类作用域注释"写法（首扫/复位沿/撤使能分列） |
| `R4_DIV_UNGUARDED` | 23 | **0** | 23 | 未识别常量除子与 `ABS(x)>EPS` 前置闸 |
| `R5_NO_BILINGUAL` | 89 | 0 | 89 | 本批注释 100 % 中英双写，属正则误判 |
| 合计 | 502 | **1** | 501 | 机检真阳性率 **0.2 %**，规则需按本批范式重校准 |

---

## 10. 系统性漏洞与规则建议（供 S0 写入红线）

**S-1｜"码位声明-实现"缺少机器强制校验（本批 52 个死码位 / 25 件，占比 57 %）**
本批所有件都写了详尽码表，但 25 件的码表条目在实现中永不产生，其中 4 处已造成运维语义损失（M3 换料 vs 维修、M26 塔号非法被吞、M7 出口非有限与入参非有限同码、M2 信息/故障同码）。
**建议红线 R23-B**：`错误码表` 段声明的每个码位必须在正文出现至少一次 `:= <code>;`，由脚本强制（本席已实现 `_s5_deadcodes.py` 口径，可直接并入 AU-01）；违反者 MINOR，若该码对应**不同运维处置动作**则升 MAJOR。

**S-2｜"故障分支出口直写原始入参"能绕过出口非有限闸（M1）**
`_bOutFin` 只枚举"意图量/中间量"，而故障分支若直接写原始入参，出口闸看不见它。
**建议红线 R19-B**：`_bOutFin` 必须枚举**所有出口的实际写源**（含故障分支的写源）；且故障分支右值中禁止出现 `VAR_INPUT` 标识符（本席已实现该检测，见 `_s5_l4b_r103.json` 字段 `fault_ref_input`）。

**S-3｜"首扫段安全初值"与 R21"声明处初值"双轨并存，机检无法收敛（11 条全假阳性）**
**建议红线 R21-B**：承认两条等价路径——(a) 声明 `:= <safe>`；(b) `IF NOT _bInit` 段内无条件赋 `<safe>` 且首扫标志 `_bInit` 声明处带初值。AU-01 应同时接受 (b)，否则 R21 长期 100 % 假阳性，掩盖真缺陷。

**S-4｜"段 1 出口预置 + 段 N 唯一裁决"是有效反范式，但当前机检把它当缺陷（R19 82 % 假阳性）**
**建议红线 R19-C**：允许"预置安全值 + 故障分支不重写"，前提是 ① 预置段在首个入参闸之前；② 预置均为工艺安全侧常量；③ 出口闸 `_bOutFin` 覆盖全部出口写源。三条齐备即 PASS。

**S-5｜头注"红线自检"段落有自我美化倾向（M29/M30）**
自检段声明"故障侧全部改写安全值""超时窗 120 s"，与实现不符但机检不查自检段。
**建议红线 R23-C**：AU-01 增设"自检段陈述 vs 实现"抽检——自检段中出现的**数字**与**动作动词**（改写/钳位/清零/拒算）须能在实现中找到对应行；抽查比例不低于 30 %。

---

## 11. 放行 / 拒收结论

### 11.1 放行入库（19 件，PASS）

> 口径：44 − 25（§9.2 死码位件）= 19。这 19 件无 MAJOR、无死码位、L4 五子项与 A~E 五项全过。

| # | 件 | 族 | 复杂度 | 关键放行依据 |
|---|---|---|---|---|
| 1 | `FC_DL_CasterNegStripRatioCalc` | F1 | C2 | R19 段 1 预置 6/6（L93-98）＋段 6 唯一裁决（L181-205）；R23 9 组数字逐位一致 |
| 2 | `FC_DL_CasterShellThicknessCalc` | F1 | C2 | 裁决块 L138-162 全分支覆盖；常量除子 `DL_STC_HALF_MM` |
| 3 | `FC_DL_SmtPickDepthCalc` | F2 | C2 | 裁决块 L121-142；R4 除子为域闸后量 |
| 4 | `FC_DL_SmtVisionOffsetCalc` | F2 | C2 | R23 7 组旋转/偏心数字逐位一致；出口闸 L169-193 全覆盖 |
| 5 | `FB_DL_SmtPickBlowSeq` | F2 | C3 | 与 `FB_DL_BofBlowCycleSeq` 判有效变体；相计数为迁移型 |
| 6 | `FC_DL_SmtStencilSqueegeeCalc` | F2 | C2 | `_fAngleUse` 已判非零（L137 除子安全） |
| 7 | `FC_DL_AsphaltGradationPassCalc` | F3 | C2 | 双数组入参在 FOR 内双判（L104-109）；裁决块 L218-254 |
| 8 | `FC_DL_AsphaltMarshallModulusCalc` | F3 | C2 | 裁决块 L131-152；R4 常量除子 |
| 9 | `FC_DL_AsphaltVoidParamCalc` | F3 | C2 | 裁决块 L134-158 |
| 10 | `FC_DL_AsphaltBinderFilmCalc` | F3 | C2 | R23 4 组（0.0515247 → 11.1164 μm）逐位一致 |
| 11 | `FC_DL_AsphaltMixTempWindowCalc` | F3 | C2 | 无独立故障分支但 ELSE 全覆盖（A-1 已核） |
| 12 | `FC_DL_AsuProductYieldCalc` | F4 | C2 | ELSE L147-150 三出口 + bValid 全写；R23 7 组一致 |
| 13 | `FC_DL_AsuTraceImpurityCalc` | F4 | C2 | 裁决块 L154-164 |
| 14 | `FC_DL_AsuExpanderIsentropicCalc` | F4 | C2 | 裁决块 L146-156 |
| 15 | `FC_DL_AsuO2PurityCalc` | F4 | C2 | 段 1 预置 L76-79 ＋裁决 L123-133 |
| 16 | `FC_DL_AsuCooldownRateCalc` | F4 | C2 | R23 7 组（4.5 K/h / 48.888889 h）逐位一致 |
| 17 | `FC_DL_SaltCrystMagmaDensityCalc` | F5 | C2 | R23 6 组（9.3750 %vol / 202.5 g/L / 26.1438 % / 99.4817 %）逐位一致 |
| 18 | `FC_DL_SaltCrystUniformityCalc` | F5 | C2 | 双数组 FOR 内双判（L111-134）；`_fTotalTmp > EPS` 守 L242/L250 |
| 19 | `FC_DL_SaltCrystMetastableWidthCalc` | F5 | C2 | R23 6 组逐位一致；裁决块全分支覆盖 |

### 11.2 派 S6 修复（3 件 MAJOR）

| 件 | 缺陷 | 修复后要求 |
|---|---|---|
| `FB_DL_CasterWidthRampSeq.st` | M1 L393 NaN 直穿出口 | 复检须验证：`afNarrowFacePos` 注入 NaN 后，`afNarrowFaceSp` 四个元素全为 0.0（或上拍安全值），无 NaN |
| `FB_DL_CasterStartCastSeq.st` | M2 码 7812 双语义 | 复检须验证：`_nRetry` 达 `DL_CSS_RETRY_MX` 时报的码 ≠ L265 的信息码，且码表已增行 |
| `FB_DL_SmtFeederBankGuard.st` | M3 料尽/供料异常同码 | 复检须验证：仅 `abFeedErr[5]=TRUE` 时 `nErrCode=7882`；仅 `abTapeEnd[5]=TRUE` 时 `nErrCode=7881` |

### 11.3 带缺陷入库（22 件仅 MINOR）

死码位属"头注冗余 + 运维可读性"缺陷，不影响控制逻辑正确性，可按技术债入库，建议并入 R104 统一清理批次（一次性脚本比对码表-实现差异，成批修）。

### 11.4 拒收（0 件）

三道去重全部 0 命中，**无拒收件**。S0 不得以"结构相似"为由越位改判本席 0 拒收结论——本批 19 件签名同构属 FC 类结构桶常态（库内该桶已有上百件），已逐件给出物理对象/量纲/域闸差异面（见 §1-②）。

---

## 12. 复检声明与接口

- 本席**未修改任何被审件**；本轮所有机检脚本仅读取。
- 本席**未参与** R103 的规划与生成（S2/S3 席位产出），符合"不判自己修过的件"。
- S6 修复后回本席复检，复检人须声明"非修复同一人"；复检只需重跑 `_s5_l4b_r103.py` + `_s5_prefill_r103.py` + 人工验证 §11.2 三条注入用例。
- 本席 PASS 是本批入库的最后一道授权；S0 汇总不得跳过 §11.4 与 §11.2。

**签署：S5 质量审校官（dlf-inspector）· SH-R103 · WO-R103 · 2026-12-01**
