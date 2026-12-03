# QA_REVIEW_R92 — 审校与去重报告（40 件全量）

- 轮次：R92 ｜ 日期：2026-11-25 ｜ 席位：审校去重席（QA & Dedup）
- 范围：L2 已 PASS 的 40 件（DL_Motion 10 / DL_Process 20 / DL_Device 10）—— **全量扫查，非抽样**
- 方法：12 项定向扫查 + 三道去重；每条结论均带 `文件:行号`
- 纪律：**未修改任何 .st 文件**（只审不改，修复由编码席/主控执行）
- 机读件：`QA_REVIEW_R92.json`

## 0. 结论速览

| 指标 | 数值 |
|---|---|
| 建议入库 | **37 件**（其中 10 件 MAJOR 挂下轮修、12 件 MINOR 排低优先） |
| 必修后重过 L2（BLOCK） | **3 件** |
| 语义重复拒收 | **0 件** |
| 存疑放行提请复议 | **2 件** |
| 缺陷实例 | BLOCK 3 / MAJOR 10 / MINOR 18 |

> L2 只证语法。本批 40 件全部 L2 PASS，仍抓出 3 条 BLOCK —— 与历史「每轮 2~6 条」基线一致。
> 三条 BLOCK 全部是**量纲 / 系数错**（÷100、÷1000、÷2 各一处），语法检查与接口形状检查都无法发现，
> 只有逐式推演量纲才能抓到。这也是本轮把「除零」扫查（0 命中）升级为「除法常数量级」扫查的原因。

## 1. 汇总表（40 件）

| # | 文件名 | 裁决 | BLOCK | MAJOR | MINOR | 关键行号 |
|---|---|---|---|---|---|---|
| 1 | `FC_DL_MecanumWheelInverseCalc` | **MAJOR** | 0 | 1 | 1 | L59 fK 分母; L61-62 出口闸不完整; L13/L50 fRadius 死入参 |
| 2 | `FC_DL_MecanumWheelForwardCalc` | **PASS** | 0 | 0 | 0 | L36-41 六入参非有限闸; L54-55 三出口全量复核 |
| 3 | `FC_DL_DiffDriveOdometryCalc` | **MINOR** | 0 | 0 | 1 | L77-80 归一化未收敛 RETURN 不清输出 |
| 4 | `FC_DL_PurePursuitCurvatureCalc` | **MAJOR** | 0 | 1 | 0 | L67 κ 无上限/无饱和标志 |
| 5 | `FC_DL_StanleySteerAngleCalc` | **PASS** | 0 | 0 | 0 | L48-50 分母硬下限; L53-61 ±0.6 限幅 |
| 6 | `FC_DL_AckermannSteerPairCalc` | **MINOR** | 0 | 0 | 1 | L55 边界 1e-6 处内轮可达 ~90° |
| 7 | `FC_DL_WheelSlipRatioCalc` | **MINOR** | 0 | 0 | 1 | L44-48 分母 0.05 兜底; s 无上限 |
| 8 | `FC_DL_AgvSpeedLimitProfileCalc` | **PASS** | 0 | 0 | 0 | L37-40 域闸; L53 出口非负复核 |
| 9 | `FC_DL_AgvChargeDockAlignCalc` | **PASS** | 0 | 0 | 0 | L55-73 对齐判据; L75-82 出口复核 |
| 10 | `FB_DL_AgvPathTrackSeq` | **MAJOR** | 0 | 1 | 1 | L119/L161 0.3*fDist 无下界; L138-145 AVOID 缺故障分支 |
| 11 | `FC_DL_PotlineBathRatioCalc` | **BLOCK** | 1 | 0 | 0 | L50 过剩 AlF3 除数 2 应为 3 |
| 12 | `FC_DL_PotlineAluminaFeedRateCalc` | **PASS** | 0 | 0 | 0 | L45-48 损耗率上界; L50-52 当量式 |
| 13 | `FC_DL_PotlineAnodeEffectEnergyCalc` | **MINOR** | 0 | 0 | 1 | L49 效应系数纯透传 |
| 14 | `FC_DL_PotlineCellVoltageBudgetCalc` | **MINOR** | 0 | 0 | 1 | L56 预算漏阳极/阴极/母降压 |
| 15 | `FC_DL_PotlineCurrentEfficiencyCalc` | **MINOR** | 0 | 0 | 1 | L56 仅查 CE>105 上限 |
| 16 | `FC_DL_PotlineBathTempDeviationCalc` | **MAJOR** | 0 | 1 | 0 | L50-51 添加剂灵敏度被 /8 削弱 |
| 17 | `FC_DL_PotlineMetalLevelCalc` | **MINOR** | 0 | 0 | 1 | L49 占位替换条件 <=1.0 与注释不符 |
| 18 | `FC_DL_PotlineBusbarShuntCalc` | **MINOR** | 0 | 0 | 1 | L52 分流比区间复核不可达 |
| 19 | `FC_DL_PotlineCrustBreakerEnergyCalc` | **PASS** | 0 | 0 | 0 | L49-51 kN·mm/1000=kJ; kJ/h/3600=kW |
| 20 | `FB_DL_PotlineAnodeChangeSeq` | **MAJOR** | 0 | 1 | 1 | L184-216 NEWANODE/COVER 无超时; L229 60s 死码 |
| 21 | `FC_DL_MashStepInfusionCalc` | **PASS** | 0 | 0 | 0 | L47 热损率上界; L52-53 热量/蒸汽 |
| 22 | `FC_DL_WortAerationRateCalc` | **MAJOR** | 0 | 1 | 0 | L56/L63 缺省算得 105 mg/L > 自身 20 mg/L 界 |
| 23 | `FC_DL_WortBoilEvaporationCalc` | **PASS** | 0 | 0 | 0 | L38-45 体积单调闸; L47-48 蒸发率 |
| 24 | `FC_DL_FermentAttenuationCalc` | **PASS** | 0 | 0 | 0 | L37-44 序闸; L46-47 0.51 因数 |
| 25 | `FC_DL_YeastPitchRateCalc` | **BLOCK** | 1 | 0 | 1 | L59 体积 L 当 mL（1000 倍）; L65 1e9 cells/g |
| 26 | `FC_DL_DiacetylRestWindowCalc` | **MAJOR** | 0 | 1 | 0 | L52 EXP 无温度窗→时长塌陷且 bValid TRUE |
| 27 | `FC_DL_KegFillingCounterPressureCalc` | **MINOR** | 0 | 0 | 1 | L53 亨利线性近似; 无酒温窗 |
| 28 | `FC_DL_CipCausticStrengthCalc` | **BLOCK** | 1 | 0 | 0 | L54/L56 补碱体积 100 倍偏小 |
| 29 | `FC_DL_BeerCoolingLoadCalc` | **PASS** | 0 | 0 | 0 | L53-54 质量流量/冷负荷 |
| 30 | `FB_DL_BrewFermentTempRampSeq` | **MINOR** | 0 | 0 | 2 | L218-223 互锁不锁存; L146-172 三相缺使能闸 |
| 31 | `FC_DL_BushingTempZoneCalc` | **PASS** | 0 | 0 | 0 | L45-46 中心对称偏移; L53 工艺窗 |
| 32 | `FC_DL_BushingDwellFlowCalc` | **MINOR** | 0 | 0 | 1 | L44 fDeltaP 未入域闸 |
| 33 | `FC_DL_FiberDiameterFromDrawRateCalc` | **PASS** | 0 | 0 | 0 | L50 补入 3600 h→s（头注释自证） |
| 34 | `FC_DL_WinderTraversePitchCalc` | **MAJOR** | 0 | 1 | 0 | L56 fReversalPerMin 实为卷绕转速（31 倍） |
| 35 | `FC_DL_SizeApplicatorPickupCalc` | **PASS** | 0 | 0 | 0 | L48-49 干基量/上胶率 |
| 36 | `FC_DL_StrandTensionAtWinderCalc` | **MINOR** | 0 | 0 | 1 | L48 m'·a 量纲 kg/s² 非 N |
| 37 | `FC_DL_BushingPowerBalanceCalc` | **MAJOR** | 0 | 1 | 0 | L56 缺省 2.7 kW vs 散热 120.3 kW → eff=-43.6 |
| 38 | `FC_DL_FiberCoolingAirflowCalc` | **PASS** | 0 | 0 | 0 | L44-47 温差下限; L49 风量 |
| 39 | `FC_DL_CakeMoistureDryCalc` | **PASS** | 0 | 0 | 0 | L63 湿基反解; L65-68 待除水/时长 |
| 40 | `FB_DL_BushingDrawStartSeq` | **MAJOR** | 0 | 1 | 1 | L144-174 四相缺 NOT xEnable; L226 出口闪断 |


**裁决分布**：BLOCK 3 ｜ MAJOR 10 ｜ MINOR 12 ｜ PASS 15（合计 40）

## 2. BLOCK 与 MAJOR 详细条目

### B1. `FC_DL_CipCausticStrengthCalc:56` — BLOCK

```st
fAddVol := fAlkaliGap / (fConcStock - fConcTarget);
```

**为什么错**：fAlkaliGap 已在 L54 除 100（得到 L·% 量纲的 10.0），此处在除子处又用百分数 28 而非小数 0.28，整式等效少 100 倍。缺省组态（1.5%→2.0%，2000 L，浓碱 30%）算得 0.357 L，精确物料衡算应为 35.71 L；按 0.357 L 补碱后实测浓度 1.505%，永远到不了 2.0% 目标。CIP 碱液长期欠配 → 清洗强度不足（食品安全侧）。

**建议修法**：
```st
fAlkaliGap := (fConcTarget - fConcNow) * fVolNow / 100.0;
IF fAlkaliGap > 1.0E-6 THEN
    fAddVol := fAlkaliGap / ((fConcStock - fConcTarget) / 100.0);   // 除子取小数差
END_IF
```

### B2. `FC_DL_YeastPitchRateCalc:59` — BLOCK

```st
fCellsNeed := fPitchRate * fPlato * (fWortVol * 100.0);
```

**为什么错**：fPitchRate*fPlato 的量纲是「百万/mL」，与体积相乘必须用 mL；此处 fWortVol[hL]*100 得到的是 L（20000），不是 mL（2e7），少 1000 倍。缺省组态算得 2.4e6 百万个，反推浓度 0.12 百万/mL，而本件自己声明的目标接种浓度 pitchRate*plato=120 百万/mL —— 内部自相矛盾 1000 倍。输出酵母泥 2.4 kg /200 hL = 0.012 kg/hL，工程实需 0.5~1.5 kg/hL（240 kg），实际投加量仅为需求量的 1%，接种严重不足。

**建议修法**：
```st
fCellsNeed := fPitchRate * fPlato * (fWortVol * 1.0E5);        // hL→mL（1 hL = 1e5 mL）
fYeastMass := fCellsNeed * 1.0E6 / 1.0E10 / 1000.0;          // 泥浆按 1e10 cells/g 折算 → 240 kg
```

### B3. `FC_DL_PotlineBathRatioCalc:50` — BLOCK

```st
fExcessAlF3 := fAlF3Wt - (fNaFWt * 83.97 / 41.99) / 2.0;
```

**为什么错**：过剩 AlF3 的基准是 CR=3（冰晶石 Na3AlF6，3 mol NaF : 1 mol AlF3），需除以 3；写 2.0 使基准变为 CR=2。锚点校验：纯冰晶石（NaF 60%/AlF3 40%，CR=3.000）本件输出 −19.99%（应为 0）；典型电解质（NaF 45%/AlF3 40%，CR=2.250）本件输出 −4.99%，工程值 +10%。符号与量级双错 → 过剩 AlF3 这一出口无工程意义（下游按它调 AlF3 配料会把电解质越调越酸）。CR 出口本身正确。

**建议修法**：
```st
fExcessAlF3 := fAlF3Wt - (fNaFWt * 83.97 / 41.99) / 3.0;   // 基准 CR=3
```

## 3. MINOR 条目（18 条）

| # | 文件:行号 | 现象 | 分级 |
|---|---|---|---|
| 1 | `FC_DL_MecanumWheelInverseCalc:13,50` | fRadius 被域闸检查却全函数未使用（与 MAJOR 同源，修 MAJOR 时一并处理） | MINOR |
| 2 | `FC_DL_DiffDriveOdometryCalc:77-80` | 归一化守卫 iGuard>=64 的 RETURN 发生在四出口已赋值之后，输出保留计算值（bValid=FALSE 兜住，非危险但与本件段 4「回绝对零」口径不一致） | MINOR |
| 3 | `FC_DL_AckermannSteerPairCalc:55,60` | 几何可达闸取 (R−T/2)>1e-6，边界处 fInner=ATAN(L/1e-6) 逼近 90°，无输出转角上限/饱和标志；建议按 δin≤δmax 加闸 | MINOR |
| 4 | `FC_DL_WheelSlipRatioCalc:48` | s=(vw−vv)/max(|vv|,0.05) 无上限，静止时 vw=3 m/s 可得 s=60（物理域应 −1~1），仅置告警不影响 bValid | MINOR |
| 5 | `FC_DL_PotlineAnodeEffectEnergyCalc:49` | fEffectCoefficient := fEffectsPerDay 为纯透传：既无独立计算，也无「次/槽日」合理性窗（段 2 只拦负值，1e6 次/日也判有效） | MINOR |
| 6 | `FC_DL_PotlineCellVoltageBudgetCalc:56` | 预算只含 EMF+浓差+活化+欧姆=3.45 V，漏阳极/阴极/母线压降约 0.75 V（实测 4.1~4.3 V）；2.0~8.0 V 窗过宽，发现不了这个缺口 | MINOR |
| 7 | `FC_DL_PotlineCurrentEfficiencyCalc:56` | 只判 CE>105% 上限，无下窗；缺省（1000 kg / 400 kA / 24 h）得 CE=31% 仍 bValid=TRUE，工程 CE 应 88~96% | MINOR |
| 8 | `FC_DL_PotlineMetalLevelCalc:49` | 头注释称「密度为 1.0 时替换」，实现是 <=1.0 一律替换；另铝水平无 15~25 cm 工程窗 | MINOR |
| 9 | `FC_DL_PotlineBusbarShuntCalc:52` | 出口 `fShuntRatio<=0 OR >=1` 在两电阻均>0 时数学上不可达（死防御）；不影响正确性 | MINOR |
| 10 | `FB_DL_PotlineAnodeChangeSeq:229` | tonVerifyTo(60 s) 被 L225 的 `_fElapsed > 35.0` 抢先命中，60 s 分支不可达（死码）；头注释码表列的 60 s 实际永不生效 | MINOR |
| 11 | `FC_DL_YeastPitchRateCalc:60-64` | fLiveConc 算出后只做「近零」判，未与 fCellsNeed 做可达性校核（注释称「作可达性校核」但未校核） | MINOR |
| 12 | `FC_DL_KegFillingCounterPressureCalc:53` | 0.02/°C 温度修正系数无溯源说明（头注释自认「工程近似」），fHenryK 为 bar/体积倍数 的集总系数，换温度基准须重标定；主缺陷是 fBeerTemp 无工程窗——段 2 只查 CO2/亨利/密度/高度，−40 °C 仍得正压并置 bValid=TRUE | MINOR |
| 13 | `FB_DL_BrewFermentTempRampSeq:218-223` | 双阀互锁分支因 ELSIF 结构不可达，且命中时只置 xFault 不置 _bFault（不锁存），与头注释「互锁复核失败…并锁存」不符 | MINOR |
| 14 | `FB_DL_BrewFermentTempRampSeq:146-172` | REST/COOL/HOLD 三相缺 NOT xEnable 分支（PITCH/MAIN 有），使能撤销在还原/降温/贮酒相无效；因相内均有 TON 出口，危险度低于 BushingDrawStart 同型问题 | MINOR |
| 15 | `FC_DL_BushingDwellFlowCalc:44` | 域闸列了黏度/孔径/孔长/密度，漏 fDeltaP（头注释声明 >0）；Δp=0 时流量 0 仍置 bValid=TRUE | MINOR |
| 16 | `FC_DL_StrandTensionAtWinderCalc:48` | 惯性项 m'·a 的量纲是 kg/m·m/s² = kg/s²，不是 N；正确形式应为 m'·v²（默认 15 m/s 时 4.5 N）。数值占比 0.017%（0.01 vs 60 N），不改变结论但术语错误 | MINOR |
| 17 | `FB_DL_AgvPathTrackSeq:138-145` | AVOID 相是五相中唯一没有 `IF _bFault` 分支的相：AVOID 期间出现的故障只置锁存位不进 FAULT 相，需等障碍解除下一拍由 TRACK 相转 FAULT；本拍出口因 `OR _bFault` 仍零速故不危险，属相机构完整性缺口 | MINOR |
| 18 | `FB_DL_BushingDrawStartSeq:226-231` | 出口复核失败分支置 xFault:=TRUE 但不置 _bFault → 故障不锁存，下一拍可能自愈（单拍闪断）；BrewFerment 同型 | MINOR |


## 4. 三道去重

### 道 1 — 名称（对 `INDEX_REGISTRY.json` 1,922 件在册名）

- 规范化：去 `FB_/FC_/I_/ST_/E_` 与 `DL_` 前缀后小写，再做「精确 + `difflib` 0.90」双判。
- **精确命中 0 件；`difflib` ≥ 0.90 命中 0 件。**
- 最高相似度（均低于阈值，留痕备查）：

| 新件 | 最接近在册件 | difflib |
|---|---|---|
| FC_DL_WheelSlipRatioCalc | FC_DL_RollerSlipRatioCalc | 0.757 |
| FC_DL_PotlineCurrentEfficiencyCalc | FC_DL_ScreenEfficiencyCalc | 0.750 |
| FC_DL_StanleySteerAngleCalc | FC_DL_StatsRangeCalc | 0.743 |
| FC_DL_PotlineBathRatioCalc | FC_DL_TimeRatioCalc | 0.727 |

- 族前缀普查：`Potline / Mecanum / Stanley / PurePursuit / Ackermann / Bushing / Odometry / Attenuation / Diacetyl / Keg` 在册均 **0 命中**，属真正新族，非改名重投。

### 道 2 — 签名指纹

- 指纹定义：**剥离 boilerplate**（`bValid` / `uErrorId` / `xFault`）后的接口类型序列 `sig` + **参数名集合哈希** `pn`。
- **同 `sig` 桶 24 个 → 全部落在「全 REAL 入参 + 同参数量」桶 → 按 R90/R91 实证排除为假阳性。**
  实测依据：桶内参数名集合重合度最高仅 **0.17**，远低于 0.70 判重线：

| 新件 | 同桶在册件数 | 最高参数名重合 | 处置 |
|---|---|---|---|
| FC_DL_PotlineBathTempDeviationCalc | 11 | 0.00 | 排除（纯 REAL 同型桶） |
| FC_DL_AckermannSteerPairCalc | 5 | 0.08 | 排除 |
| FC_DL_PotlineBathRatioCalc | 5 | 0.08 | 排除 |
| FC_DL_WortBoilEvaporationCalc | 5 | 0.08 | 排除 |
| FC_DL_CipCausticStrengthCalc | 3 | 0.14 | 排除 |
| FC_DL_PurePursuitCurvatureCalc | 3 | 0.14 | 排除 |

- **参数名集合完全相同（`pn` 命中）0 件。**

> 若不剥离 boilerplate，24 个 FC 会因 `REAL×n + bValid + uErrorId` 全部撞进同一签名而互判重复 ——
> 这正是 R90/R91 记录的假阳性机理。本轮已把该排除规则写进脚本（`_tmp_r92/lane2_r92.py`），可复现。

### 道 3 — 语义同义（40 件全量判定）

- **判重拒收 0 件**；有效变体 38 件；**存疑放行 2 件**。

| 存疑件 | 在册对照 | 相似度 | 差异点 | 处置 |
|---|---|---|---|---|
| `FC_DL_WheelSlipRatioCalc` | `FC_DL_RollerSlipRatioCalc` | difflib 0.757 / 词根 0.33 | 分母取车体速度并带 0.05 静止兜底（在册取辊面速度、零速判无效）；输出无量纲比（在册 ×100 限幅 ±100）；阈值可组态 0.2（在册固定 5%）；接口 bValid/uErrorId（在册 BOOL + bEnable/bErr）；m/s vs m/min | 新增工程价值 = 静止工况可定义 + 阈值可组态 → **放行，提请复议** |
| `FC_DL_CakeMoistureDryCalc` | `FC_DL_MoistureContentCalc` | difflib 0.632 / 词根 0.25 | `fMoistureNow` 与在册公式重合，但新增湿基反解目标水量、待除水量、干燥时长三个出口 | 单出口重叠、整体语义不同（干燥计划 vs 含水率）→ **放行**，重叠处建议在册件改调本件 |

**已排除的「同族不同阶 / 精度变体 / 行业方言」（按防误杀规则不得判重）**：

| 新件 | 在册邻件 | 为何是有效变体 |
|---|---|---|
| FC_DL_PotlineCellVoltageBudgetCalc | FC_DL_ElectrolyzerCellVoltageCalc | 同为槽电压分解，但铝电解（4.2 V / 2~8 V 窗）vs 水电解（1.8~2.0 V 窗），参数集完全不同 |
| FC_DL_WinderTraversePitchCalc | FB_DL_WindingTraverse | 在册 FB 以 `nPitchPerRev: LREAL` 为**入参**，本件正是其上游算件；REAL vs LREAL 属精度变体 |
| FC_DL_SizeApplicatorPickupCalc | FC_DL_PaddingPickupCalc / FC_DL_MercerCausticPickupCalc | 「Pickup」同词，但一为流量基干基比（玻纤）、一为称重基轧余率（纺织） |
| FC_DL_StrandTensionAtWinderCalc | FB_DL_WinderTensionTaperCtrl | 测量侧（实测单束张力 N→cN）vs 设定侧（锥度张力设定） |
| FC_DL_BushingTempZoneCalc | FB_DL_LehrZoneTempSeq / FB_DL_KilnTempZoneCascade | 静态分区偏移算式 vs 斜坡/串级温控 |
| FB_DL_BrewFermentTempRampSeq | FB_DL_CvdTempRamp / FB_DL_LehrZoneTempSeq | 同为升温序列机，工步判据完全不同（PITCH/MAIN/REST/COOL/HOLD + 糖度终点 + 双阀互锁）→ 同族不同阶 |
| FC_DL_PotlineBathTempDeviationCalc | FB_DL_BathTempHoldCtrl | 计算件 vs bang-bang 控制件，槽液体系亦不同 |
| FC_DL_WortAerationRateCalc | FC_DL_WortExtractYieldCalc | 同麦汁段但出口量不同（溶解氧 vs 收得率/糖化效率） |

## 5. 12 项扫查命中统计

| # | 扫查项 | 命中件数 | 命中文件 | 说明 |
|---|---|---|---|---|
| 1 | 占位符/未完成实现 | **0** | — | 40 件全文无 TODO/FIXME/略/.../空函数体 |
| 2 | 除零与近零分母 | **0** | — | 82 处除法逐条核对，分母均已有闸（fK>1e-6、WheelBase>1e-6、fDen 下限 0.05/1e-6、1−loss<100、fAbsKappa>=1e-4、iStrandCount>=1 等）；唯一「漏闸」为 BushingDwellFlow 的 fDeltaP（非除子，另计 MINOR） |
| 3 | 非有限判据形态 | **0** | — | 40/40 采用 (x<>x) OR (ABS(x)>=3.0E38) 形态并全入参枚举；INT 入参不查（天然有限）合理 |
| 4 | R19 三阶专项（闸断实值通路） | **5** | `FC_DL_DiacetylRestWindowCalc`, `FC_DL_MecanumWheelInverseCalc`, `FC_DL_AgvPathTrackSeq`, `FC_DL_PotlineBathTempDeviationCalc`, `FC_DL_DiffDriveOdometryCalc` | 命中 3 类变体：①溢出后仍写实值出口（Diacetyl EXP）；②兜底闸不完整（Mecanum 四轮速无幅值复核）；③无输入域闸使非法实值直穿（BathTempDev/AgvPathTrack 负距离）；④守卫 RETURN 不清已算值（DiffDrive）。终闸比较均用 >= / <= / <> 而非 > <，本批 0 例边界塌陷 |
| 5 | 状态机完整性 | **1** | `FB_DL_AgvPathTrackSeq` | 4 个 FB 全有 ENUM+CASE+ELSE 兜底+FAULT 执行器硬清零；AgvPathTrackSeq 的 AVOID 相缺 _bFault 分支（故障相不可达，但因出口 OR _bFault 仍零速，降为 MINOR） |
| 6 | TON/边沿无条件周期刷新（R7） | **0** | — | 4 个 FB 的 30 个 TON/R_TRIG 实例（5+9+8+8）全部在 CASE 之前无条件调用，无一置于 IF/CASE 内 |
| 7 | 冷启动/初值态（R90） | **0** | — | 锁存量均带安全初值（_ePhase:=IDLE、_fSpeed:=0.0、_bFault:=FALSE）；BrewFermentTempRampSeq 的 _fSp 初值 0.0 在首拍被 tonDev 引用，但 IDLE 相屏蔽了 IN，不构成危险态 |
| 8 | 单位与量纲一致性 | **5** | `FC_DL_CipCausticStrengthCalc`, `FC_DL_YeastPitchRateCalc`, `FC_DL_PotlineBathRatioCalc`, `FC_DL_WinderTraversePitchCalc`, `FC_DL_StrandTensionAtWinderCalc` | 3 件 BLOCK 级量纲/系数错 + 1 件输出语义错 31 倍 + 1 件惯性项 kg/s²≠N；另 FC_DL_FiberDiameterFromDrawRateCalc 主动补入 h→s 的 3600 并在头注释自证（正面样本） |
| 9 | 工艺合理性（工程窗） | **8** | `FC_DL_WortAerationRateCalc`, `FC_DL_BushingPowerBalanceCalc`, `FC_DL_PotlineBathTempDeviationCalc`, `FC_DL_DiacetylRestWindowCalc`, `FC_DL_PurePursuitCurvatureCalc`, `FC_DL_PotlineCellVoltageBudgetCalc`, `FC_DL_PotlineCurrentEfficiencyCalc`, `FC_DL_KegFillingCounterPressureCalc` | 2 件缺省组态即越出自身工艺窗（Aeration 105>20、PowerBalance eff=-43.6）；其余为无窗/窗过宽/灵敏度错 |
| 10 | 变量注释合规（R5 双语 EN>=3） | **0** | — | 497 条声明逐条扫描，缺英文或缺 / 分隔符者 0 条 |
| 11 | 接口一致性 | **0** | — | 36 FC 全带 bValid+uErrorId 且码段 92xx（9201-9209/9211-9219/9221-9229/9231-9239）；4 FB 全带 xFault+uErrorId 且码段 93xx（9311-9315/9321-9327/9331-9335/9341-9346）；无越段、无缺项 |
| 12 | 危险侧默认值 | **1** | `FB_DL_BushingDrawStartSeq` | 4 FB 的 FAULT 出口均把执行器硬清零（速度 0/阀 FALSE/天车 FALSE）；BushingDrawStart 的「使能撤销不生效」属安全侧变体，已计入其 MAJOR |


**判读**：
- 本批 **0 件** 踩中「占位符、除零、非有限判据形态、TON 刷新、R5 注释、接口码段」这 6 项 —— 这 6 项已被 L1/L2 与模板固化为机检可拦。
- 缺陷集中在 **第 4 项（R19 三阶）、第 8 项（量纲）、第 9 项（工艺窗）** —— 三项均为纯语义推演，机检拦不住，只能人工逐式演算。

## 6. 缺陷逃逸与机检锚点建议（交编译验证工程师）

本轮 3 条 BLOCK 全部是「单个字面常数量级可疑」，可机检，建议 `dl_gate.py` 增四条锚点：

1. **除法常数量级**：扫 `/<literal>`，若同文件内 `/2.0` 与「CR=3 基准」语义混用、或出现 `/100` 与 `%` 量并列运算，告警；
2. **量纲推断**：对 `A*B*C/D` 按变量注释里的 `[单位]` 做量纲相加，与目标量纲不符即告警 —— 能直接抓到「L 当 mL」这类 1000 倍错；
3. **缺省组态自检**：把 VAR_INPUT 默认值代入公式实跑一遍，若结果越过本件自己的工艺窗（本轮 Aeration 105 > 20、PowerBalance eff = −43.6 两例），判 BLOCK；
4. **恒等变换残差**：对 `系数 * (x/100*100) / 8.0` 这类含 `x/100*100` 的写法直接告警（BathTempDeviation 即此型，÷8 是残留归一化）。

## 6.5 扩面复审触发（报总监）

本轮触发席位规则第 6 条（同型 ≥3 件）与 R721（同族同型 ≥2 件即全族复扫），**两簇必须扩面**：

| 簇 | 件数 | 构成 | 建议动作 |
|---|---|---|---|
| **常数量纲/系数错**（3 条 BLOCK 的同一根因） | 3 | `FC_DL_CipCausticStrengthCalc`（÷100）、`FC_DL_YeastPitchRateCalc`（体积 L 当 mL）、`FC_DL_PotlineBathRatioCalc`（÷2 应为 ÷3） | 对全库「含除法的工程量 FC」做系数专项复扫（DL_Process 551 件 / DL_Device 329 件为高风险区），**只扫公式行 + 头注释单位**，不扫控制逻辑，成本可控 |
| **FB 相机构缺出口** | 2 | `FB_DL_PotlineAnodeChangeSeq`：NEWANODE/COVER 无 TON（COVER 相执行器无限期给定）；`FB_DL_BushingDrawStartSeq`：DRIP/ATTACH/RAMP/BREAK 缺 `NOT xEnable` | 对全库 FB 做「相 × 出口」矩阵复扫：**每相必须同时具备「超时出口」与「使能出口」**，缺一即 MAJOR |

> 两簇的共同点：都是**结构性缺口**，不依赖具体工艺参数，因此可跨族批量机检，是当前投入产出比最高的两条扩面方向。

## 7. 挂账清单（按下轮优先级排序）

| 优先级 | 件 | 待办 |
|---|---|---|
| P0 | FC_DL_CipCausticStrengthCalc / FC_DL_YeastPitchRateCalc / FC_DL_PotlineBathRatioCalc | 3 条 BLOCK 修完 → 重过 L2 → 复审 |
| P1 | FB_DL_PotlineAnodeChangeSeq / FB_DL_BushingDrawStartSeq | 相超时补全 + 使能闸补全（安全侧，建议先修） |
| P1 | FB_DL_AgvPathTrackSeq 负距离闸 / FC_DL_MecanumWheelInverseCalc 出口闸补全 | 边界塌陷 / 兜底不完整 |
| P2 | FC_DL_WortAerationRateCalc / FC_DL_BushingPowerBalanceCalc | 缺省组态自相矛盾 → 改缺省值 + 加组态自检 |
| P2 | FC_DL_PotlineBathTempDeviationCalc | 需工艺负责人确认 961.0 基准后重标定灵敏度 |
| P3 | 其余 12 件 MINOR 裁决件（13 条）；另 5 条 MINOR 附于上列 BLOCK/MAJOR 件内 | 排低优先，随批修复 |

## 8. 存疑放行（提请总监复议）

1. **`FC_DL_WheelSlipRatioCalc`** —— 族内最接近的同义邻件（difflib 0.757）。判放行的依据是「静止工况可定义 + 阈值可组态」属新增边界；若总监认为该边界不足以支撑新件，应拒收并改在册件加参数。
2. **`FC_DL_CakeMoistureDryCalc`** —— `fMoistureNow` 与 `FC_DL_MoistureContentCalc` 公式重复，建议在册件反向调用本件，消除双份实现。

---
*本报告只审不改。行号对应当前工作区 .st 快照（40 件合计 3,441 行）。*
