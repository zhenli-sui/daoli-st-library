# ROUND PLAN R102 — 2026-12-01

> 规划席：S1 规划查重官 ｜ 轮次：R102 ｜ 交付目标：40 件（4 族 × 10 件连号 1-10 / 11-20 / 21-30 / 31-40）
> 配额执行：**复杂 C3~C4 = 4 件（≤8 达标）／简单 C1~C2 = 36 件（≥32 达标）**，每族严格 9 简单 + 1 复杂。
> 本表 + `r102_targets.json` 是 S3 的唯一输入，S3 按 no 序号整族一次调用批量派生。

## 0. 前置状态（实跑，非记忆）

| 项 | 实测值 | 取证方式 |
|---|---|---|
| registry 在册组件 | **2245** | `INDEX_REGISTRY.json` → `components` 长度（`total_components`=2245 一致） |
| 磁盘 `.st` 实际文件 | **2245** | `glob DL_*/*.st` 计数 |
| 差集（registry ↔ 磁盘） | **0 / 0** | 与 S0 交底一致，本轮只按名称去重 |
| 名称清单 | `_names_r102.txt` 共 **2245** 行 | `wc -l` |
| 本轮 40 名与在册交集 | **0**（逐名全字匹配 grep） | 见 §3 四查① |

## 1. 族域选择理由（为什么这 4 族是真空域）

### 1.1 实测方法
统一口径：`_names_r102.txt` 2245 条名称**小写子串全文匹配**，`python` 计数，非记忆、非猜。判据按任务书：**核心英文词根 ≥3 即废弃换域，0~1 最优**。

### 1.2 最终采用 4 族（核心词根全部 **0 命中**）

| 族 | 族名域 | 核心词根实测命中 | 辅助词根实测 | 真空论证 |
|---|---|---|---|---|
| **F1** | 转炉炼钢（BOF 吹炼/出钢） | `bof` **0** / `converter` **0** / `decarb` **0** / `slag` **0** / `alloy` **0** / `oxygen` **0** / `offgas` **0** | `steel` **0** / `ladle` **1**（`FB_DL_LadlePourWeightCtrl` 仅倒包称重） | 8 个词根全 0，全库无一件炼钢吹炼件；`ladle` 唯一命中为称重，非吹炼/倾动 |
| **F2** | 热镀锌·酸洗镀锌线 | `galv` **0** / `pickle` **0** / `zinc` **0** / `wiper` **0** / `sinkroll` **0** / `fume` **0** | `coating` **3**（涂布/涂胶，非气刀镀层） | 6 词根全 0；`coating` 3 命中全为涂布类，与本族"气刀抹拭克重"不同工序 |
| **F3** | 煤气化（气化炉/合成气） | `gasif` **0** / `syngas` **0** / `slurry`（8 为浆料通用）/ `equil` **0** / `heatup` **0** | `burner` **1**（火焰监测）/ `hoppper→hopper` **2**（称量斗） | 气化炉本体、合成气组分、氧煤比三链全 0；`hopper`/`burner` 命中件功能不同（见 §3） |
| **F4** | 粮食仓储（筒仓通风/粉尘防爆） | `grain` **0** / `fumig` **0** / `explos` **0** / `equil` **0** / `auger` **0** | `silo` **1**（`FB_DL_SiloLevelInterlock`）/ `airflow` **3**（光纤/机柜风量） | 粮种、平衡水分、通风判据、熏蒸、粉尘防爆五链全 0；`silo` 唯一件已规避（见 §4 换名） |

四族域间无词根交叉（炼钢 / 镀锌 / 气化 / 粮储），**族级冲突预检为空**，不存在 R93 型整族撞车。

### 1.3 整族换域记录（不留偷偷改单件的账）

| 原定族 | 否决实测依据 | 处置 |
|---|---|---|
| 制药冻干（Lyophil） | `lyo` **10 命中**（`FC_DL_LyoSublimationRateCalc`、`FC_DL_LyoShelfHeatDutyCalc`、`FC_DL_LyoChamberLeakRateCalc`…）→ 族级饱和 10≥3 | **整族废弃**，换为 F3 煤气化 |
| 冷链冷库（ColdStore） | `coldstor` 0 但 `chiller` **9**、`frost` **4**（含 `FB_DL_RefDefrostCycleSeq` 除霜时序）、`freez` **4** → 拟件的"除霜/压缩机分级"与既有件同义 | **整族废弃**（改报前先弃），换为 F4 粮食仓储 |
| 铝电解（Potline） | `potline` **10 命中** | 整族废弃 |
| 烧结球团（Sinter/Pellet） | `sinter` **3 命中**、`bentonite` 1 | 整族废弃 |
| 热处理淬火（Quench） | `quench` **4 命中**（油温/槽搅拌/温度线） | 整族废弃 |
| 注塑/压铸（Mold/Cast/DieCast） | `mold` **6**、`cast` **5**、`diecast` **4** | 整族废弃 |

## 2. 规划主表（40 件，同族连号）

### F1 · 转炉炼钢 BOF（batch=BofSteel，no 1-10）

| 序号 | 组件名 | 分类 | 前缀 | 功能（一句话） | 来源标签 | 复杂度 | 批次 | 档 |
|---|---|---|---|---|---|---|---|---|
| 1 | FC_DL_BofOxygenFlowCalc | DL_MathData | FC_DL_ | 按炉容、入炉铁水碳与目标碳折算吹氧流量与累积氧量(Nm3/h, Nm3) | 自研原创/行业族-转炉炼钢 | C2 | BofSteel | 简单 |
| 2 | FC_DL_BofFluxChargeCalc | DL_MathData | FC_DL_ | 按炉容、目标碱度与铁水硅量折算石灰/白云石/萤石配料量(kg) | 自研原创/行业族-转炉炼钢 | C2 | BofSteel | 简单 |
| 3 | FC_DL_BofOffGasHeatCalc | DL_MathData | FC_DL_ | 由转炉煤气 CO/CO2 组分与流量折算 CO 当量、回收热值与可回收判据 | 自研原创/行业族-转炉炼钢 | C2 | BofSteel | 简单 |
| 4 | FC_DL_BofDecarbRateCalc | DL_Algo | FC_DL_ | 脱碳速率一阶指数衰减模型：由当前碳与目标碳反算吹炼剩余时间 | 自研原创/行业族-转炉炼钢 | C2 | BofSteel | 简单 |
| 5 | FC_DL_BofTapTempPredict | DL_Algo | FC_DL_ | 出钢温度热平衡预测：铁水显热−废钢熔化潜热−渣料吸热+吹炼温升 | 自研原创/行业族-转炉炼钢 | C2 | BofSteel | 简单 |
| 6 | FB_DL_BofLanceHeightCtrl | DL_Algo | FB_DL_ | 氧枪枪位单环闭环：枪位给定+流量前馈，含死区、速率限幅与超时保持 | 自研原创/行业族-转炉炼钢 | C2 | BofSteel | 简单 |
| 7 | FB_DL_BofLadleTiltAxisLimit | DL_Motion | FB_DL_ | 钢包倾动轴运动封装：位置限幅、软限位、速度斜坡与堵转超时保护 | 自研原创/行业族-转炉炼钢 | C2 | BofSteel | 简单 |
| 8 | FB_DL_BofSubLanceProbeSeq | DL_Device | FB_DL_ | 副枪测温取样动作时序：下降−吹氮−测温−取样−提升，含到位与超时兜底 | 自研原创/行业族-转炉炼钢 | C2 | BofSteel | 简单 |
| 9 | FB_DL_BofAlloyAddSeq | DL_Process | FB_DL_ | 合金加料顺控：料仓选择−称量−振打−投料−归零确认，多仓顺序与偏差报警 | 自研原创/行业族-转炉炼钢 | C2 | BofSteel | 简单 |
| 10 | **FB_DL_BofBlowCycleSeq** | DL_Process | FB_DL_ | **吹炼全周期状态机：准备−兑铁−吹炼−测温取样−补吹−出钢−溅渣−复位，19 项错误码、急停断点续行** | 自研原创/行业族-转炉炼钢 | **C4** | BofSteel | **复杂** |

### F2 · 热镀锌·酸洗镀锌线（batch=GalvLine，no 11-20）

| 序号 | 组件名 | 分类 | 前缀 | 功能（一句话） | 来源标签 | 复杂度 | 批次 | 档 |
|---|---|---|---|---|---|---|---|---|
| 11 | FC_DL_GalvPickleAcidCalc | DL_MathData | FC_DL_ | 酸洗槽游离酸与亚铁离子物料平衡：按过钢量与酸耗折算补酸/排酸量(L/h) | 自研原创/行业族-热镀锌酸洗 | C2 | GalvLine | 简单 |
| 12 | FC_DL_GalvFumeExhaustCalc | DL_MathData | FC_DL_ | 酸雾槽边排风量与槽面风速折算，按槽宽/槽长/罩型参数化给出风机档位(m3/h) | 自研原创/行业族-热镀锌酸洗 | C2 | GalvLine | 简单 |
| 13 | FC_DL_GalvCoatingMassCalc | DL_MathData | FC_DL_ | 气刀抹拭镀层重量模型：线速、气刀压力、刀唇间隙、带宽→双面克重(g/m2) | 自研原创/行业族-热镀锌酸洗 | C2 | GalvLine | 简单 |
| 14 | FC_DL_GalvStripTempDropCalc | DL_MathData | FC_DL_ | 带钢自炉鼻至锌锅的辐射+对流温降计算与入锅温度校核（单位换算型） | 自研原创/行业族-热镀锌酸洗 | C1 | GalvLine | 简单 |
| 15 | FC_DL_GalvZincDrossCalc | DL_Algo | FC_DL_ | 锌渣/锌灰生成速率模型：锅温、铝含量、带入铁量、线速→渣量(kg/h) | 自研原创/行业族-热镀锌酸洗 | C2 | GalvLine | 简单 |
| 16 | FB_DL_GalvZincPotTempCtrl | DL_Algo | FB_DL_ | 锌锅三区感应加热温度闭环：三路独立 PID + 锅温上限联锁与功率分配 | 自研原创/行业族-热镀锌酸洗 | C2 | GalvLine | 简单 |
| 17 | FB_DL_GalvWiperGapCtrl | DL_Device | FB_DL_ | 气刀刀唇间隙与气腔压力伺服：双面独立给定、间隙反馈校验与卡涩保护 | 自研原创/行业族-热镀锌酸洗 | C2 | GalvLine | 简单 |
| 18 | FB_DL_GalvSinkRollSealGuard | DL_Device | FB_DL_ | 沉没辊轴封与锌液位联合保护：密封气压差、轴承温度、液位三取二与分级报警 | 自研原创/行业族-热镀锌酸洗 | C2 | GalvLine | 简单 |
| 19 | FB_DL_GalvLineSpeedChainLimit | DL_Motion | FB_DL_ | 全线速度链同步封装：入口/炉区/镀锌/出口多轴给定一致性校验与统一降速限幅 | 自研原创/行业族-热镀锌酸洗 | C2 | GalvLine | 简单 |
| 20 | **FB_DL_GalvPickleRinseSeq** | DL_Process | FB_DL_ | **酸洗−漂洗−烘干段序控状态机：槽液循环、挤干辊、补水、烘干升温 14 步、12 项错误码** | 自研原创/行业族-热镀锌酸洗 | **C3** | GalvLine | **复杂** |

### F3 · 煤气化装置（batch=GasifUnit，no 21-30）

| 序号 | 组件名 | 分类 | 前缀 | 功能（一句话） | 来源标签 | 复杂度 | 批次 | 档 |
|---|---|---|---|---|---|---|---|---|
| 21 | FC_DL_GasifSlurryConcCalc | DL_MathData | FC_DL_ | 煤浆浓度与密度、流量互算，含固含量与添加剂折算（1~3 组分参数化） | 自研原创/行业族-煤气化 | C2 | GasifUnit | 简单 |
| 22 | FC_DL_GasifOxygenCoalRatioCalc | DL_MathData | FC_DL_ | 氧煤比与理论氧量：按煤质热值、氧纯度与负荷折算氧量(Nm3/h) | 自研原创/行业族-煤气化 | C2 | GasifUnit | 简单 |
| 23 | FC_DL_GasifSyngasH2CoCalc | DL_MathData | FC_DL_ | 合成气组分归一与 H2/CO 比计算：8 组分数组输入、惰性气累计 | 自研原创/行业族-煤气化 | C2 | GasifUnit | 简单 |
| 24 | FC_DL_GasifCarbonConvCalc | DL_Algo | FC_DL_ | 由渣样含碳、飞灰含碳与产气量反算碳转化率(%)及未转化损失 | 自研原创/行业族-煤气化 | C2 | GasifUnit | 简单 |
| 25 | FC_DL_GasifSlagViscosityCalc | DL_Algo | FC_DL_ | 渣黏度—温度操作窗口：SiO2/Al2O3/CaO/FeO 组分→临界温度与裕度 | 自研原创/行业族-煤气化 | C2 | GasifUnit | 简单 |
| 26 | FB_DL_GasifBurnerO2Trim | DL_Algo | FB_DL_ | 烧嘴氧量配比闭环：氧煤比主控+合成气组分反馈修正，含配比限幅与速率限制 | 自研原创/行业族-煤气化 | C2 | GasifUnit | 简单 |
| 27 | FB_DL_GasifLockHopperSeq | DL_Device | FB_DL_ | 锁斗煤粉加压输送时序：泄压−装料−加压−均压−排料多罐轮换，阀位校验与超时 | 自研原创/行业族-煤气化 | C2 | GasifUnit | 简单 |
| 28 | FB_DL_GasifSlagWaterGuard | DL_Device | FB_DL_ | 渣水池液位与捞渣机联锁保护：双液位偏差、低低液位停泵、捞渣机堵转跳车 | 自研原创/行业族-煤气化 | C2 | GasifUnit | 简单 |
| 29 | FB_DL_GasifAnalyzerValidGuard | DL_Base | FB_DL_ | 在线分析仪有效性校验与保持：量程越界/漂移/超时判定后维持上一有效值并计时 | 自研原创/行业族-煤气化 | C2 | GasifUnit | 简单 |
| 30 | **FB_DL_GasifHeatupSeq** | DL_Process | FB_DL_ | **气化炉烘炉−升温−投料状态机：点火−恒温−升温跟随−投料切换−切气，16 步、15 项错误码** | 自研原创/行业族-煤气化 | **C4** | GasifUnit | **复杂** |

### F4 · 粮食仓储（batch=GrainStore，no 31-40）

| 序号 | 组件名 | 分类 | 前缀 | 功能（一句话） | 来源标签 | 复杂度 | 批次 | 档 |
|---|---|---|---|---|---|---|---|---|
| 31 | FC_DL_GrainAirflowPerTonCalc | DL_MathData | FC_DL_ | 单位通风量换算：总风量÷粮堆质量(m3/h·t)与换气次数，含仓容几何换算 | 自研原创/行业族-粮食仓储 | C1 | GrainStore | 简单 |
| 32 | FC_DL_GrainEquilMoistureCalc | DL_Algo | FC_DL_ | 粮食平衡水分经验式：粮种枚举、仓温、相对湿度查算并线性插值 | 自研原创/行业族-粮食仓储 | C2 | GrainStore | 简单 |
| 33 | FC_DL_GrainTempGradientCalc | DL_MathData | FC_DL_ | 粮堆分层温度梯度：多层测点数组归一、层间梯度与结露风险指数输出 | 自研原创/行业族-粮食仓储 | C2 | GrainStore | 简单 |
| 34 | FC_DL_GrainVentCriteriaCalc | DL_Algo | FC_DL_ | 通风适宜性判定：粮温、气温、露点差、平衡水分四判据→可通风标志与推荐时长 | 自研原创/行业族-粮食仓储 | C2 | GrainStore | 简单 |
| 35 | FB_DL_GrainVentFanBankCtrl | DL_Algo | FB_DL_ | 通风机组群控：多风机轮换均压、运行小时均衡、压差反馈分档投切 | 自研原创/行业族-粮食仓储 | C2 | GrainStore | 简单 |
| 36 | FB_DL_GrainFumigationInterlock | DL_Base | FB_DL_ | 熏蒸作业互锁：挂牌期间禁通风/禁进出仓/禁风机启动，含解除条件与双重确认 | 自研原创/行业族-粮食仓储 | C2 | GrainStore | 简单 |
| 37 | FB_DL_GrainShrinkLossGuard | DL_Base | FB_DL_ | 储藏损耗与干物质损失监视：出入库计量差+水分修正→损耗率超限报警 | 自研原创/行业族-粮食仓储 | C1 | GrainStore | 简单 |
| 38 | FB_DL_GrainDustExplosionGuard | DL_Base | FB_DL_ | 粮食粉尘防爆联锁：除尘器压差、火花探测、泄爆阀、输送机停机四路联锁与分级报警 | 自研原创/行业族-粮食仓储 | C2 | GrainStore | 简单 |
| 39 | FB_DL_GrainDischargeScrewAxis | DL_Motion | FB_DL_ | 出仓螺旋输送轴运动封装：软启停斜坡、力矩限幅、堵料反转脱困与运行统计 | 自研原创/行业族-粮食仓储 | C2 | GrainStore | 简单 |
| 40 | **FB_DL_GrainVentCycleSeq** | DL_Process | FB_DL_ | **分阶段通风周期状态机：预通风−主通风−间歇−降温−停机 12 步，含判据失效中断与断点续行** | 自研原创/行业族-粮食仓储 | **C3** | GrainStore | **复杂** |

### 2.1 分布自检

| 维度 | 实测 | 判定 |
|---|---|---|
| 分类 | MathData 12 / Algo 11 / Device 5 / Process 5 / Base 4 / Motion 3 | 未堆 Process，六类全覆盖 |
| 复杂度 | C1 3 / C2 33 / C3 2 / C4 2 | 复杂 4 ≤ 8 ✅，简单 36 ≥ 32 ✅ |
| 每族档位 | 4 族均 9 简单 + 1 复杂（复杂件固定在各族末号 10/20/30/40） | ✅ |
| 前缀 | FC_DL_ 22 / FB_DL_ 18，无第三种前缀 | ✅ |

## 3. 四查逐件留痕

**① 名称唯一**：40 名与 `_names_r102.txt` 2245 条**全字匹配交集 = 0**（`python` 逐名 `in` 判定，输出 `collide []`），且 40 名内部 `set` 长度 = 40 无自撞。

**② 签名指纹（同族内入参/出参类型序列必须可区分）**

| 族 | 签名区分策略 |
|---|---|
| BofSteel | 纯 FC 用 **REAL 个数递增 + 时间/枚举入参** 区分：no1 = 4×REAL；no2 = 5×REAL；no3 = 3×REAL+INT(组分数)；no4 = 3×REAL+TIME；no5 = 4×REAL+BOOL(是否废钢)。FB 用 **引脚集差异**：no6 控制环(6 IN/4 OUT)、no7 轴封装(AXIS 引用+fPosAct)、no8 时序(3×TIME)、no9 顺控(ARRAY[1..8] OF REAL aWeightSp)、no10 状态机(10 IN/7 OUT + ENUM eState) |
| GalvLine | no11 = 4×REAL(浓度量纲)；no12 = 5×REAL(几何量纲)；no13 = 5×REAL(压力/间隙/速度)；no14 = 3×REAL(温度/速度/距离)；no15 = 4×REAL(温度/成分/速度)；no16 三路 PID(9 IN：fSp1..3/fAct1..3)、no17 双面伺服(8 IN)、no18 三取二判据(9 IN BOOL 密集)、no19 多轴(ARRAY[1..6] OF REAL)、no20 状态机(9 IN/6 OUT) |
| GasifUnit | no21 = (REAL,REAL,INT)；no22 = 4×REAL；no23 = **ARRAY[1..8] OF REAL**(唯一数组入参)；no24 = 4×REAL(渣/气/煤碳含量)；no25 = 5×REAL(四组分+T)；no26 配比闭环(8 IN)、no27 多罐顺控(含 nVesselCnt)、no28 双液位(REAL 对+BOOL 对)、no29 有效性保持(fVal/fRangeHi/fDriftLim/tHold)、no30 状态机(10 IN/7 OUT) |
| GrainStore | no31 = (REAL,REAL,REAL) 几何量；no32 = (REAL,REAL,INT eGrain)；no33 = **ARRAY[1..12] OF REAL + INT nLayer**；no34 = 4×REAL→BOOL+REAL 复合出参；no35 = (INT nFanCnt + ARRAY aRunHrs)；no36 = BOOL 密集 7 IN；no37 = 4×REAL 计量差；no38 = BOOL 四路联锁 8 IN；no39 轴封装(AXIS 引用)；no40 状态机(8 IN/6 OUT) |

**③ 语义邻件（逐件结论，关键件列证）**

| 序号 | 最近邻件（实测命中） | 邻件判定 |
|---|---|---|
| 1-5 | `FC_DL_DelubeResidualCarbonCalc`(carbon 1)、`FC_DL_LadlePourWeightCtrl`(ladle 1) | carbon 件为脱脂残碳、ladle 件为倒包称重，均非吹炼氧量/熔剂/脱碳模型/钢水热平衡 → **不重叠** |
| 6 | `lance` 真词 0（20 命中全为 `balance` 子串，如 `FB_DL_RollCompressForceBalance`） | 全库无枪位件 → **空白** |
| 7 | `FC_DL_SwivelHeadTiltLimitCalc`(tilt 2) | 该件为回转头倾角限位计算（静态 FC），本件为轴运动封装 FB → **不重叠** |
| 11 | `FC_DL_RestripAcidDosageCalc`、`FC_DL_DegumPhosAcidDoseCalc`（acid 2） | 前者再剥离酸剂量、后者脱胶磷酸剂量，本件为酸洗槽铁离子物料平衡(L/h) → **不重叠**，且已避开酸剂量语义 |
| 13 | `FB_DL_CoatingThicknessCtrl`/`FC_DL_CoatingGapMeasure`（coating 3） | 均为涂布/涂胶厚度闭环，本件为气刀抹拭镀层克重模型(g/m2) → 工序不同，**不重叠** |
| 16 | `chiller` 类 9 件 | 冷水机组/冷冻站，与锌锅感应加热三区温控无交集 → **不重叠** |
| 21-25 | `slurry` 8 件（搅拌/黏度补偿/液位）、`FC_DL_ScrubberLiquidGasRatio` | slurry 8 件为浆料搅拌与黏度补偿通用件，本族为煤浆浓度/氧煤比/合成气/碳转化/渣黏度 → **不重叠**；`Scrubber*` 两件为脱硫液气比/药剂，故 no28 已改名为 `SlagWaterGuard` 避让 |
| 26 | `FB_DL_BurnerFlameGuard`(burner 1) | 火焰监测，与氧量配比闭环不同轴 → **不重叠** |
| 27 | `FB_DL_WeighHopperRefillSeq`(hopper 2) | 称量斗补料，本件为气化锁斗加压输送（多罐轮换/均压） → **不重叠** |
| 29 | `FB_DL_AnalyzerSampleSeq`、`FC_DL_AnalyzerRecalDaysCalc`、`FB_DL_AnalyzerTwoPointCalSeq`（analyzer 3） | 均为取样/标定，本件为有效性判定与保持（越界即维持上一有效值） → **不同功能面**，且无同名 |
| 31 | `FC_DL_FiberCoolingAirflowCalc`、`FC_DL_RackAirflowDemandCalc`（airflow 3） | 光纤/机柜风量，本件为粮堆单位风量(m3/h·t) → **不重叠** |
| 32 | `FC_DL_LyoResidualMoistureCalc`、`FC_DL_CoalBlendMoistureCalc`（moisture 类） | 均为设备/物料残余水分，本件为粮食平衡水分（温湿度函数） → **不重叠** |
| 36 | `purge` 13 件、`tankn2blanketctrl` | 惰化吹扫类，本件为熏蒸挂牌互锁 → **不重叠** |
| 39 | `FB_DL_ScrewConveyorDoseSeq`、`FC_DL_ScrewPressThroughput`（screw 4） | 计量输送时序/压榨产能，本件为输送轴运动封装（斜坡/力矩限幅/反转脱困） → **不重叠** |

**④ 族级冲突（R93 教训复核）**：四族核心词根命中 bof 0 / galv 0 / gasif 0 / grain 0，族内 10 件共享同一族根 token（`Bof*` / `Galv*` / `Gasif*` / `Grain*`），**族级饱和 = 0 < 3，无整族换域需求**；四族之间无 token 交叉，不存在跨族抢域。

## 4. 驳回清单（被四查拦下的名字 / 域）

| 被拦对象 | 拦下原因 | 与谁冲突 / 实测数 | 处置 |
|---|---|---|---|
| **整族：制药冻干 Lyo** | 族级饱和 | `lyo` **10 命中**（`FC_DL_LyoSublimationRateCalc` 等） | 整族废弃 → 换 GasifUnit |
| **整族：冷链冷库 ColdStore** | 族级同义 | `chiller` **9**、`frost` **4**（`FB_DL_RefDefrostCycleSeq`）、`chillerstagingcurve` | 整族废弃（预检阶段）→ 换 GrainStore |
| 烧结球团 Sinter/Pellet | 词根 ≥3 | `sinter` **3**（`FB_DL_SinterFurnaceRampCtrl` 等） | 弃 |
| 热处理淬火 Quench | 词根 ≥3 | `quench` **4** | 弃 |
| 铝电解 Potline | 词根 ≥3 | `potline` **10**、`anode` **3** | 弃 |
| 注塑/压铸 | 词根 ≥3 | `mold` **6**、`cast` **5**、`diecast` **4** | 弃 |
| 印染/定型 | 词根 ≥3 | `dye` **6**、`stenter` 1（但同域已占） | 弃 |
| 电镀 PCB | 词根 ≥3 | `plating` **3** | 弃 |
| 压缩机防喘振 | 词根 ≥3 | `surge` **3** | 弃 |
| 锅炉燃烧 | 词根 ≥3 | `boiler` **3** | 弃 |
| 中央空调冷冻站 | 词根 ≥3 | `chiller` **9** | 弃 |
| 矿山提升机/港口岸桥 | 词根 ≥3 | `hoist` **4**、`crane` **6** | 弃 |
| 纸机/涂布/卷绕 | 词根 ≥3 | `coating` **3**、`winding` **4**、`dryer` **7** | 弃 |
| 膜法水处理/LNG/真空 | 词根 ≥3 | `membrane` **3**、`vacuum` **17**、`steam` **9**、`leak` **13** | 弃 |
| 混凝土/沥青拌合站 | 词根 ≥3（称量域） | `weigh` **29**、`feed` **23** | 弃（配料称量域已饱和） |
| R101 已驳回根复测 | 仍 ≥2 | kiln **6** / diecast **4** / coater **6** / wafer **10** / tobacco **5** / calender **3** / glass **5** / print **2** | 全部仍不报 |
| 单件 `FC_DL_GalvRinseStageCalc` | 语义邻件 | `FC_DL_RinseDragOutCalc`、`FB_DL_AnodizeRinseCascadeCtrl`（rinse 3，含串级漂洗控制） | 换为 `FC_DL_GalvFumeExhaustCalc`（酸雾排风，fume 0 命中） |
| 单件 `FB_DL_GrainSiloLevelGuard` | 语义邻件近乎重复 | `FB_DL_SiloLevelInterlock`（silo 1） | 换为 `FB_DL_GrainDustExplosionGuard`（explos 0 命中） |
| 单件 `FB_DL_GasifScrubberLevelGuard` | token 撞域 | `FC_DL_ScrubberLiquidGasRatio`、`FB_DL_ScrubberReagentDoseSeq`（脱硫洗涤） | 换为 `FB_DL_GasifSlagWaterGuard`（slagwater 0 命中） |
| 单件 `FC_DL_GrainVentWindowCalc` | 泛词 | `window` **13 命中** | 换为 `FC_DL_GrainVentCriteriaCalc`（criteria 0 命中） |
| 单件 `FC_DL_GrainTempProfileCalc` | 泛词 | `profile` **11 命中** | 换为 `FC_DL_GrainTempGradientCalc`（gradient 1） |

## 5. 风险提示（交 S3 / S4 / S5）

1. **家族参数化要求**：S3 必须按族一次派生——同族 10 件共享骨架，只变参数（BofSteel 变炉容/钢种；GalvLine 变槽段与镀层规格；GasifUnit 变煤种/组分 8 元数组；GrainStore 变粮种/仓型）。**禁止同族 10 件各写一套骨架**，否则 S5 会判族内重复。
2. **C4 两件为状态机**（no10 BofBlowCycleSeq 19 错误码 / no30 GasifHeatupSeq 15 错误码）：必须 ENUM+CASE+ELSE 兜底、TON 主周期无条件刷新、急停断点可续（R28 终审两式 v1 锁存解除可达）。
3. **no29 / no37 / no38 为"保持/挂账"类**：必须自证解除式可达（`IF NOT bEnable AND NOT _bFaultLatch` 型反例），否则 S4 直接驳。
4. **C1 三件（no14/31/37）压到 20~60 行纯换算**，S3 不得为凑复杂度加状态机。
5. **族根唯一性守则**：四族根 `Bof` / `Galv` / `Gasif` / `Grain` 命中均为 0，S3 若在实现中新增辅助 POU，**不得**另起 `Lyo*` / `Chiller*` / `Potline*` / `Sinter*` / `Quench*` / `Mold*` / `Cast*` / `Weigh*` 等已饱和根。
6. 本轮无磁盘差集风险（registry 2245 == 磁盘 2245 == 名称清单 2245，交集 0）。
