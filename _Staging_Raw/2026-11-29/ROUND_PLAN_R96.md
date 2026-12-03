# ROUND_PLAN_R96 — 道莅工业代码库第 96 轮派单计划（40 件 · 4 族 × 10 件连号）

- 轮次：R96 ｜ 日期：2026-11-29 ｜ 当日第 1 轮（产线停摆 3 天后恢复）
- 规划席：S1 规划查重官（dlf-planner） ｜ 计划表是 S3 的唯一输入
- 基线：`INDEX_REGISTRY.json` **total_components = 2081**（Base 243 / MathData 454 / Algo 207 / Device 362 / Motion 205 / Process 610）
- 配额：40 件（复杂 ≤4、简单 ≥36）｜本计划 复杂 4 / 简单 36
- 阶段计划后总量：2,081 → **2,121**

---

## §1 磁盘差集前置（双向核对，结论：零缺口）

| 口径 | 数量 |
|---|---|
| registry 在册名集合 `names` | **2,081** |
| 六个 `DL_*` 目录 `.st` 实盘文件名集合 `disk` | **2,081**（Base 243 / MathData 454 / Algo 207 / Device 362 / Motion 205 / Process 610） |
| `registry − disk` | **0** |
| `disk − registry` | **0** |

**结论：registry 2,081 ≡ 磁盘 2,081，双向差集 k = 0。** 无「登记未落盘」与「落盘未登记」幽灵件，本轮 40 个目标名全部在真空区，不与在盘文件重名。

> 双向差集脚本口径：`INDEX_REGISTRY.json → components[].name` 与 `DL_*/` 下 `*.st` 去扩展名后的 basename，两侧 `set()` 互减。差集为 0 时不必再跑逐目录计数校正。

---

## §2 词根饱和度实测（每族 6~8 个核心词根，全库 .st 内容命中 + registry 名称命中）

口径说明：`内容命中` = `grep -ril "<关键词>" C:\Library\DL_*` 的**文件数**（大小写敏感，避免 `Channel`→`hann`、`Session`→`ssi` 一类小写误配）；`名称命中` = registry 2,081 条组件名中包含该词根的**件数**。族域判定以「名称命中 ≤2」为主闸、以「内容命中」为辅证。

### 族A｜力控柔顺与装配接触族 → `C:\Library\DL_Motion`（205 件，最薄）

| 核心词根 | 内容命中（文件） | 名称命中（件） | 判定 |
|---|---|---|---|
| `Impedance` | 0 | **0** | 真空 |
| `Admittance` | 0 | **0** | 真空 |
| `Compliance` | 2（均为「开源合规」注释） | **0** | 真空 |
| `ContactStiff` | 0 | **0** | 真空 |
| `ContactDetect` | 0 | **0** | 真空 |
| `ReversalGuard` | 0 | **0** | 真空 |
| `AssemblyTilt` | 0 | **0** | 真空 |

族内饱和度最大值 = **0 件名称命中**（`Compliance` 2 文件为合规声明注释，非语义件）。

### 族B｜测量系统分析族（MSA / Gage R&R）→ `C:\Library\DL_Algo`（207 件）

| 核心词根 | 内容命中（文件） | 名称命中（件） | 判定 |
|---|---|---|---|
| `Msa` | 0 | **0** | 真空 |
| `Grr` | 0 | **0** | 真空 |
| `Ndc` | 0 | **0** | 真空 |
| `Linearity` | 0 | **0** | 真空 |
| `PartVariation` | 0 | **0** | 真空 |
| `Reproducib` | 1（注释） | **0** | 真空 |
| `Repeatab` | 1（注释） | **0** | 真空 |
| `Stability` | 15（通用词「稳定性」注释） | **0** | 真空（件名一律带 `Msa` 复合词根，不裸用 Stability） |

族内饱和度最大值 = **0 件名称命中**。

### 族C｜独热码 / 温度计码变换族 → `C:\Library\DL_Base`（243 件）

| 核心词根 | 内容命中（文件） | 名称命中（件） | 判定 |
|---|---|---|---|
| `OneHot` | 0 | **0** | 真空 |
| `Thermometer` | 0 | **0** | 真空 |
| `BitDensity` | 0 | **0** | 真空 |
| `StairPair` | 0 | **0** | 真空 |
| `MonoChk` | 0 | **0** | 真空 |
| `StepShift` | 0 | **0** | 真空 |

族内饱和度最大值 = **0 件名称命中**。注：通用高频词 `Bit` / `Mask` / `Count` / `Span`（`Mask` 4 件、`Span` 3 件、`BitCount*` 4 件）**不作族域判定词根**，且已在件名中全部回避（见 §6 驳回记录里被换掉的 `OneHotMaskRangeCalc` / 词根 `Mask`）。

### 族D｜绝对值串行编码器帧族（SSI / BiSS）→ `C:\Library\DL_Device`（362 件）

| 核心词根 | 内容命中（文件） | 名称命中（件） | 判定 |
|---|---|---|---|
| `Ssi` | 0 | **0** | 真空 |
| `Biss` | 0 | **0** | 真空 |
| `Crc6` | 0 | **0** | 真空 |
| `TurnSplit` | 0 | **0** | 真空 |
| `AckBit` | 0 | **0** | 真空 |
| `BitLen` | 0 | **0** | 真空 |
| `PosField` | 0 | **0** | 真空 |
| `PosJump` | 1（注释） | **0** | 真空 |

族内饱和度最大值 = **0 件名称命中**。注：`Encoder` 词根名称命中 8 件（`FB_DL_ExternalEncoderScaler` 等），故**本族件名一律以 `Ssi` / `Biss` 为词头，全族 0 处使用裸 `Encoder` 词根**，避免与在册增量编码器件族混同。

---

## §3 签名指纹查重（入参/出参类型序列）

- 方法：解析全库 2,081 件 `.st` 的 `VAR_INPUT` / `VAR_OUTPUT` / `VAR_IN_OUT` 顺序类型序列 + FC 返回类型 → 得 **1,751 组签名**；对 40 个计划件同口径生成签名后双向比对。
- 结果：**40 件之间撞签名 0 组**；**与在册 2,081 件撞签名 0 件**。
- 修正留痕（设计期就地改，未进计划表）：`FC_DL_MsaGrrRatioCalc` 首版 `REAL→(REAL,REAL)` 与 `FC_DL_GearModuleFromCpCalc` 撞 → 增第三出参 `fPctPv`；`FC_DL_ImpedanceParamCalc` 首版 5×`REAL`→`(REAL,REAL,BOOL)` 与 15 件共用 → 改出参为 `(REAL,REAL,REAL)`。
- 名称四查：**精确同名 0**；**编辑距离 ≤3 近名 0**（`FC_DL_SpcMovingRangeCalc`↔`FC_DL_MovingRangeCalc`、`FC_DL_SpcPpkCalc`↔`FC_DL_CpkCalc` 两组在规划期被拦下改名，见 §7）；令牌完全同集 0。

---

## §4 R96 全表（40 件 · 同族连号 · S3 按序号落盘）

> 每行「功能」尾部方括号为本件**必守红线**（S3 逐件对照，缺一即返工）：
> `[P]` 禁 PROPERTY（用 `VAR_OUTPUT`/`METHOD`）｜`[D]` 禁 `FOR..DOWNTO`（降序改镜像升序）｜`[B]` 禁 `LOWER_BOUND/UPPER_BOUND`（定长数组用编译期常量夹界）｜`[S]` 禁 `SHL` 首参字面量（先赋 WORD/DWORD 变量）｜`[F]` Inf/NaN 双判 `(x<>x) OR ((x-x)<>0.0)` 且判据与实值出口同源、故障写安全值。

| 序号 | 组件名 | 分类 | 前缀 | 功能（一句话 + 红线） | 来源标签 | 复杂度 | 批次 | 档 |
|---|---|---|---|---|---|---|---|---|
| 1 | FC_DL_ImpedancePosCorrCalc | DL_Motion | FC | 阻抗模型位置修正量 Δx=(F_err−c·v_err)/k，k 下限闸 + 修正量限幅，非有限输入返回 0 安全值 `[F]` | 自研-cleanroom（阻抗控制公开定义） | C1 | 批1 | 简单 |
| 2 | FC_DL_ImpedanceParamCalc | DL_Motion | FC | 由质量/固有频率/阻尼比反算目标刚度 k=m·ω² 与阻尼 c=2ζmω，超限钳位并置 bClamped `[F]` | 自研-cleanroom | C2 | 批1 | 简单 |
| 3 | FC_DL_AdmittanceFilterStep | DL_Motion | FC | 导纳一阶离散滤波步（力→速度），dt 除零闸 + 首拍初始化标志，反馈量限幅 `[F]` | 自研-cleanroom | C2 | 批1 | 简单 |
| 4 | FC_DL_ContactDetectHystCalc | DL_Motion | FC | 接触力双阈值滞环检测 + 接触沿计数，thrOn≤thrOff 组态闸（判据用未夹原始力） `[F]` | 自研-cleanroom | C1 | 批1 | 简单 |
| 5 | FC_DL_ContactStiffnessEstCalc | DL_Motion | FC | 接触刚度在线估计 ΔF/Δx，最小位移闸防除零 + 样本数门限，离散点剔除 `[F]` | 自研-cleanroom | C2 | 批1 | 简单 |
| 6 | FC_DL_ComplianceRampProfileCalc | DL_Motion | FC | 柔顺力指令限斜率斜坡（f/s），目标上下限夹取，输出到位/夹取双标志 `[F]` | 自研-cleanroom | C2 | 批1 | 简单 |
| 7 | FC_DL_ComplianceOffsetLimitCalc | DL_Motion | FC | 柔顺偏移安全包络限幅（位置包络 + 速度限双闸），越包络锁存标志 `[F]` | 自研-cleanroom | C1 | 批1 | 简单 |
| 8 | FC_DL_ImpedanceReversalGuardCalc | DL_Motion | FC | 力反冲/超调判定：力斜率符号翻转 + 反向幅值双判，跳闸沿计数 `[F]` | 自研-cleanroom | C2 | 批1 | 简单 |
| 9 | FC_DL_AssemblyTiltFromTorqueCalc | DL_Motion | FC | 轴孔装配由双轴力矩反算倾角修正量与倾角限判定（小角近似误差声明） `[F]` | 自研-cleanroom | C2 | 批1 | 简单 |
| 10 | FB_DL_ComplianceInsertSeq | DL_Motion | FB | 柔顺插入四相顺控（寻孔→接触→柔顺下压→就位卸载），相内超时/力超限退让，`VAR_OUTPUT` 出口无 PROPERTY `[P][D][F]` | 自研-cleanroom | C3 | 批1 | 复杂 |
| 11 | FC_DL_MsaRepeatabilityCalc | DL_Algo | FC | 设备变差 EV=R̄×K1，K1 按试验次数由入参给（零魔法数），量程闸 `[F]` | 自研-cleanroom（AIAG MSA-4 均值-极差法） | C1 | 批2 | 简单 |
| 12 | FC_DL_MsaReproducibilityCalc | DL_Algo | FC | 评价人再现性 AV=√((X̄diff·K2)²−EV²/(n·r))，负根号闸置 bNegRadicand 并回 0 `[F]` | 自研-cleanroom（AIAG MSA-4） | C2 | 批2 | 简单 |
| 13 | FC_DL_MsaGrrRatioCalc | DL_Algo | FC | 合成 GRR=√(EV²+AV²) 并出 %GRR/%PV（TV 为基准，TV≤0 闸） `[F]` | 自研-cleanroom（AIAG MSA-4） | C2 | 批2 | 简单 |
| 14 | FC_DL_MsaPartVariationCalc | DL_Algo | FC | 零件间变差 PV= Rp̄×K3，K3 按件数分段由入参表给，件数闸 `[F]` | 自研-cleanroom（AIAG MSA-4） | C2 | 批2 | 简单 |
| 15 | FC_DL_MsaTotalVariationCalc | DL_Algo | FC | 总变差 TV=√(GRR²+PV²)，非有限/负输入闸 + 出口写安全值 `[F]` | 自研-cleanroom（AIAG MSA-4） | C1 | 批2 | 简单 |
| 16 | FC_DL_MsaNdcCalc | DL_Algo | FC | 可区分类别数 ndc=1.41·PV/GRR 向下取整（禁 TRUNC(x)+1 写法），GRR=0 闸 `[F]` | 自研-cleanroom（AIAG MSA-4） | C1 | 批2 | 简单 |
| 17 | FC_DL_MsaBiasCalc | DL_Algo | FC | 偏倚=均值−参考值、%偏倚、显著性 abs(t)>t_crit 判定（t_crit 由入参给） `[F]` | 自研-cleanroom（AIAG MSA-4） | C2 | 批2 | 简单 |
| 18 | FC_DL_MsaLinearityCalc | DL_Algo | FC | 参考值-偏倚一阶回归斜率/截距 + %线性（过程变差基准），数组定长常量夹界 `[B][F]` | 自研-cleanroom（AIAG MSA-4） | C2 | 批2 | 简单 |
| 19 | FC_DL_MsaStabilityChk | DL_Algo | FC | 组均值时间漂移量与越控制限计数（只出漂移/计数，不出判异位图，属主边界声明） `[B][F]` | 自研-cleanroom（AIAG MSA-4） | C2 | 批2 | 简单 |
| 20 | FB_DL_MsaGrrStudySeq | DL_Algo | FB | GRR 研究采集三层顺控（件→评价人→试验），降序一律镜像升序，相超时/漏采故障码 `[P][D][F]` | 自研-cleanroom（AIAG MSA-4） | C3 | 批2 | 复杂 |
| 21 | FC_DL_OneHotEncodeWord | DL_Base | FC | 0 基位号→独热字（宽 1..16），越界置 bOk=FALSE 并返回 0，移位首参先赋变量 `[S]` | 自研-cleanroom（LGF Bit Logic 语义深化） | C1 | 批3 | 简单 |
| 22 | FC_DL_OneHotDecodeWord | DL_Base | FC | 独热字→0 基位号，零热/多热双出口显式报错（不静默取优先位） `[S]` | 自研-cleanroom | C2 | 批3 | 简单 |
| 23 | FC_DL_OneHotMultiChk | DL_Base | FC | 掩码内独热数校验，返回实际置位数并与期望数比对，掩码取反闸 `[S]` | 自研-cleanroom | C2 | 批3 | 简单 |
| 24 | FC_DL_BinaryToThermometerWord | DL_Base | FC | 序号→温度计码（支持高位起反向），宽度越界饱和并置 bSat，移位量常量夹界 `[S]` | 自研-cleanroom | C2 | 批3 | 简单 |
| 25 | FC_DL_ThermometerToBinaryWord | DL_Base | FC | 温度计码→序号，断码（非连续）报 bBroken 并回最后一个连续位 `[S]` | 自研-cleanroom | C2 | 批3 | 简单 |
| 26 | FC_DL_ThermometerMonoChk | DL_Base | FC | 温度计码单调性校验，返回首个错误位号与跳变计数（0 基口径声明） `[S]` | 自研-cleanroom | C2 | 批3 | 简单 |
| 27 | FC_DL_OneHotStairPairCalc | DL_Base | FC | 单热位→上/下阶梯掩码对（累加掩码 + 累减掩码），零热/多热闸 `[S]` | 自研-cleanroom | C2 | 批3 | 简单 |
| 28 | FC_DL_OneHotStepShift | DL_Base | FC | 独热位单步移（可回绕/可饱和），移位量恒 1 先赋变量再进 SHL，边界标志 `[S]` | 自研-cleanroom | C1 | 批3 | 简单 |
| 29 | FC_DL_BitDensityCalc | DL_Base | FC | 置位密度 = popcount/有效宽度，宽度 0 闸防除零，非有限不可达声明 `[F][S]` | 自研-cleanroom | C1 | 批3 | 简单 |
| 30 | FB_DL_OneHotSelectorSeq | DL_Base | FB | 独热单点选择顺控（起止位号/驻留时间/方向），到边界回绕或饱和可配，无 PROPERTY `[P][D][S]` | 自研-cleanroom | C3 | 批3 | 复杂 |
| 31 | FC_DL_SsiFrameParityCalc | DL_Device | FC | SSI 帧偶/奇校验位计算与校验（按有效位 uBits 掩蔽，uBits>32 闸） `[S]` | 自研-cleanroom（SSI/BiSS-C 公开帧格式） | C1 | 批4 | 简单 |
| 32 | FC_DL_SsiFrameAssemble | DL_Device | FC | 单圈/多圈字段按位宽拼帧，SHL 首参先赋 DWORD 变量（禁字面量），溢出置 bOverflow `[S]` | 自研-cleanroom（SSI 公开帧格式） | C2 | 批4 | 简单 |
| 33 | FC_DL_SsiPosFieldExtract | DL_Device | FC | 从帧按起始位/长度提取位置字段，移位量与掩码恒 <32（结构性无越界） `[S]` | 自研-cleanroom（SSI 公开帧格式） | C2 | 批4 | 简单 |
| 34 | FC_DL_SsiBitLenValidChk | DL_Device | FC | 数据位+状态位总长合法性（>0 且 ≤32），越域给纠偏后总位数 `[S]` | 自研-cleanroom（SSI 公开帧格式） | C2 | 批4 | 简单 |
| 35 | FC_DL_SsiPosJumpChk | DL_Device | FC | 相邻帧位置增量与跳变阈值判定，环域按 uCountsPerRev 归一（差值先归一再比阈） `[S]` | 自研-cleanroom（SSI 公开帧格式） | C2 | 批4 | 简单 |
| 36 | FC_DL_BissCrc6Calc | DL_Device | FC | BiSS CRC-6（x⁶+x+1）逐位移位计算，结果域 6 位，多项式常量不硬编码为移位字面量 `[S]` | 自研-cleanroom（BiSS-C 公开帧格式） | C1 | 批4 | 简单 |
| 37 | FC_DL_BissFrameTimeCalc | DL_Device | FC | 由时钟频率与位长算帧时长与超时预算（TIME 域饱和闸），频率 0 闸 `[F]` | 自研-cleanroom（BiSS-C 公开帧格式） | C2 | 批4 | 简单 |
| 38 | FC_DL_SsiTurnSplitCalc | DL_Device | FC | 多圈/单圈字段拆分（位宽和 ≤32 闸），单圈掩码由位宽派生 `[S]` | 自研-cleanroom（SSI 公开帧格式） | C1 | 批4 | 简单 |
| 39 | FC_DL_BissAckBitChk | DL_Device | FC | BiSS 起始位/应答位/超时位三判据合法性判定（位位置入参，不写死） `[S]` | 自研-cleanroom（BiSS-C 公开帧格式） | C2 | 批4 | 简单 |
| 40 | FB_DL_SsiReadSeq | DL_Device | FB | SSI 读取时序顺控（触发→时钟等待→校验→重试→超时），错误计数 + 位置出口安全值回写 `[P][D][F]` | 自研-cleanroom（SSI 公开帧格式） | C3 | 批4 | 复杂 |

---

## §5 语义邻件留痕（每件：最近邻在册件 + 差异点）

| 序号 | 最近邻在册件 | 差异点（一句话） |
|---|---|---|
| 1 | FB_DL_ServoTorqueClamp（DL_Motion） | 邻件在转矩域做限幅；本件在位置域由力误差反算位置修正量，不出转矩 |
| 2 | FB_DL_AxisTorqueFeedforward（DL_Motion） | 邻件合成转矩前馈（刚体+黏性摩擦）；本件只输出目标阻抗参数对 (k,c) |
| 3 | FB_DL_GapForceSwitchover（DL_Algo） | 邻件做位置/压力双模式无扰切换；本件是无切换的连续导纳积分步 |
| 4 | FB_DL_HysteresisBandMon（DL_Base） | 邻件是通用信号滞环带监视；本件判据在接触力域且强制 thrOn>thrOff 组态闸 |
| 5 | FC_DL_StrainMultiPointCalib（DL_Device） | 邻件用多点标定求斜率；本件用接触瞬态单窗 ΔF/Δx 在线估计，无标定点 |
| 6 | FB_DL_PressForceCurveExec（DL_Device） | 邻件执行多段压装力曲线；本件仅单段限斜率斜坡并只出到位/夹取标志 |
| 7 | FB_DL_AxisSoftLimitGuard（DL_Motion） | 邻件限轴坐标软限位；本件限的是柔顺**偏移增量**与偏移速度，不改轴坐标 |
| 8 | FB_DL_AxisTorqueWatch（DL_Motion） | 邻件监视转矩越限；本件判力斜率符号翻转 + 反向幅值（反冲），带跳闸沿计数 |
| 9 | FB_DL_RobotGripVerify（DL_Device） | 邻件做抓取到位确认；本件由双轴力矩反算装配倾角修正量 |
| 10 | FB_DL_PressFitStation（DL_Process） | 邻件八态压装工站并提取四特征点；本件四相柔顺插入、不做特征提取，力控律由 1~9 号纯函数供给 |
| 11 | FC_DL_StatsRangeCalc（DL_MathData） | 邻件只出极差统计量；本件乘 K1 系数并给 EV 量纲与量程闸 |
| 12 | FC_DL_StatsPooledStd（DL_MathData） | 邻件合并多组标准差；本件做评价人之间再现性分解并含负根号安全闸 |
| 13 | FC_DL_CpkCalc（DL_Algo） | 邻件算规格能力指数 Cp/Cpk；本件算测量系统变差占比 %GRR/%PV，口径不同 |
| 14 | FC_DL_StatsRangeCalc（DL_MathData） | 邻件是极差原子；本件按零件数分段取 K3 输出零件间变差 PV |
| 15 | FC_DL_StatsDevSumSq（DL_MathData） | 邻件累加离差平方和；本件做变差合成（GRR²+PV² 开方）并含非有限闸 |
| 16 | FC_DL_StatsHistogramBin（DL_MathData） | 邻件分箱；本件输出可区分类别数 ndc（离散量，向下取整口径） |
| 17 | FB_DL_BiasAdaptiveTrim（DL_Algo） | 邻件用偏置自适应修控制量；本件只出偏倚量与显著性标志，不改任何控制量 |
| 18 | FC_DL_QuadPolyFit（DL_MathData） | 邻件二次多项式拟合；本件固定一阶回归（参考值-偏倚）并输出 %线性 |
| 19 | FB_DL_ShewhartRules（DL_Algo） | 邻件已占「8 条判异规则位图 + 15 点滚动窗」；本件只出组均值漂移量与越限计数，**不产判异位图**（属主边界写死） |
| 20 | FB_DL_InlineCheckweighGauge（DL_Process） | 邻件称重抽样并做 σ 越限报警；本件只编排 MSA 三层采样（件/人/次），不判 σ |
| 21 | FC_DL_PriorityEncodeWord（DL_Base） | 邻件位串→位号（反向）且 1 基；本件位号→独热字，0 基口径 |
| 22 | FC_DL_PriorityEncodeWord（DL_Base） | 邻件多位置 1 时按优先级静默取一；本件对多热/零热显式报错，不静默 |
| 23 | FC_DL_BitCountOnes（DL_Base） | 邻件统计全串置位数；本件只统计掩码内并与期望数比对，掩码取反闸 |
| 24 | FC_DL_BitMaskRange（DL_Base） | 邻件由 lo..hi 两入参构掩码；本件由序号派生且支持高位起反向 |
| 25 | FC_DL_PriorityEncodeWord（DL_Base） | 邻件取最高置位位号；本件要求全连续并检测断码位置 |
| 26 | FC_DL_BitCountTransitions（DL_Base） | 邻件只数跳变次数；本件校验单调方向并定位首个错误位 |
| 27 | FC_DL_BitMaskRange（DL_Base） | 邻件需 lo/hi 两边界；本件单入参（单热位）派生上/下两向阶梯掩码 |
| 28 | FC_DL_BitRotateEx（DL_Base） | 邻件整串循环旋转；本件只移单个独热位并报边界（回绕/饱和可配） |
| 29 | FC_DL_BitCountOnes（DL_Base） | 邻件出计数值；本件出密度比值并校验有效宽度（除零闸） |
| 30 | FB_DL_TurretToolSelect（DL_Process） | 邻件管理刀塔选刀位号；本件是通用独热扫描顺控（驻留/方向/边界策略） |
| 31 | FC_DL_Crc8（DL_MathData） | 邻件 8 位 CRC；本件是单奇偶位且按有效位数掩蔽（无多项式） |
| 32 | FC_DL_ModbusRtuFrameBuild（DL_MathData） | 邻件组 Modbus 帧含 CRC 与协议头；本件只做 SSI 位串拼装，无协议头 |
| 33 | FC_DL_LwordBitFieldExtract（DL_MathData） | 邻件 64 位位域提取；本件限 32 位帧并按 SSI 口径掩蔽（结果 DWORD） |
| 34 | FC_DL_ModbusRtuFrameCheck（DL_MathData） | 邻件校验帧长+CRC 内容；本件只校验位长域合法性并给纠偏后总位数 |
| 35 | FB_DL_AxisLoadEncoderLossMonitor（DL_Motion） | 邻件做断线双判据；本件是帧级位置跳变判据（环域归一后比阈），不做断线诊断 |
| 36 | FC_DL_Crc16Generic（DL_Algo） | 邻件参数化 16 位 CRC；本件固定 6 位多项式与 6 位结果域（BiSS 专口） |
| 37 | FC_DL_VacuumPumpdownTimeCalc（DL_Device） | 邻件由抽速算抽真空时间；本件由时钟频率+位长算帧时长与超时预算 |
| 38 | FB_DL_EncoderQuadCount（DL_Device） | 邻件做增量正交计数；本件做绝对值帧字段（多圈/单圈）拆分 |
| 39 | FC_DL_ModbusRtuFrameCheck（DL_MathData） | 邻件判 Modbus 异常帧；本件判 BiSS 起始/应答/超时位组（位位置入参） |
| 40 | FB_DL_ExternalEncoderLatch（DL_Motion） | 邻件做外部编码器值锁存；本件是 SSI 读取协议时序（时钟/校验/重试/超时） |

---

## §6 计数、行数预估、复杂度分布

| 项 | 数值 |
|---|---|
| 总件数 | **40** |
| 复杂件（C3/C4） | **4**（第 10 / 20 / 30 / 40 号，每族 1 件 C3，无 C4） |
| 简单件（C1/C2） | **36**（C1×12 + C2×24） |
| 目录分布 | DL_Motion +10（205→215）｜DL_Algo +10（207→217）｜DL_Base +10（243→253）｜DL_Device +10（362→372） |
| 连号 | 族A 1~10（批1）｜族B 11~20（批2）｜族C 21~30（批3）｜族D 31~40（批4）——每族一次 S3 调用 |
| 行数预估 | C1 46 行 × 12 = 552 ｜ C2 62 行 × 24 = 1,488 ｜ C3 118 行 × 4 = 472 ｜ **合计 ≈ 2,512 行**（简单件区间 45~70、复杂件区间 100~130，均在闸内） |
| 预估通过后总量 | 2,081 → **2,121** |

> 行数下限提醒（写进派单）：简单件**不得压到 45 行以下**——历史 20 行级薄件因「缺防错路径」被判 MAJOR；C3 件须**≥25 条错误码分支与多段 CASE**，不足 100 行视为判档虚报。

---

## §7 整族换域与驳回清单（规划期拦下，逐条留痕）

### 7.1 整族换域（族级冲突，按 R93 先例整族废弃重排）

| 原候选族 | 目标目录 | 冲突证据 | 裁决 |
|---|---|---|---|
| **SPC 控制图判异族**（X-bar/R 控制限、Nelson 8 规则位图、连续同侧、趋势、A 区 2/3、14 点交替、Ppk） | DL_Algo | 在册 `DL_Algo/FB_DL_ShewhartRules`（R50，v1.0.0）已实现 **Western Electric/Nelson 8 条判异 + 15 点滚动窗 + 位图 + 连长计数**，且头注释已声明「只做判异、不做控制限」。原族 10 件中 **5 件（B4~B8）为族级重复**，另 2 件与 `FC_DL_CpkCalc`/`FC_DL_CpkIndex` 邻接 | **整族换域** → 改为「测量系统分析族（MSA / Gage R&R）」，其核心词根 Msa/Grr/Ndc/Linearity/PartVariation 名称命中全 0 |

### 7.2 单件驳回 / 规划期改名（四查拦下）

| 被驳回名（或原设计） | 拦下原因 | 与谁冲突 | 处置 |
|---|---|---|---|
| `FC_DL_InputShaperZv2Cal` 等「输入整形族」整族设想 | 词根 `Shaper` 名称命中 1 件且已有同族实现 | `FB_DL_InputShaperZv`（在册） | 族域废弃，改力控柔顺族 |
| `FC_DL_LeadScrewPitchErrInterp` 等「丝杠螺距补偿族」设想 | 语义邻件已占（螺距补偿件在册） | `DL_Motion/FB_DL_AxisScrewPitchComp`（在册） | 族域废弃 |
| `FC_DL_SpcMovingRangeCalc` | 与在册名编辑距离 = 3 | `FC_DL_MovingRangeCalc`（DL_MathData） | 改名 `FC_DL_SpcMrSigmaEstCalc`（距离 ≥8）；且族已整体换域 → 最终弃用 |
| `FC_DL_SpcPpkCalc` | 与在册名编辑距离 = 3 | `FC_DL_CpkCalc`（DL_Algo） | 改名 `FC_DL_SpcPpkIndexCalc`（距离 ≥7）；族换域后弃用 |
| `FC_DL_OneHotMaskRangeCalc` | 词根 `Mask` 名称命中 4 件（族域判定词根饱和） | `FC_DL_MaskCompare` / `FC_DL_BitMaskRange` / `FC_DL_SevenSegBlankMaskCalc` | 改名 `FC_DL_OneHotStairPairCalc`（`StairPair` 命中 0） |
| `FC_DL_EncoderMultiturnSplitCalc` / `FC_DL_EncoderPosToEngCalc` | 词根 `Encoder` 名称命中 8 件；且 `EncoderPosToEngCalc` 与 `FB_DL_ExternalEncoderScaler` 语义邻接（分辨率/传动比/导程三段折算） | `FB_DL_ExternalEncoderScaler` 等 8 件 | 改 `SsiTurnSplitCalc`（`TurnSplit` 命中 0），并删除 PosToEng 件换 `FC_DL_BissAckBitChk` |
| `FC_DL_ForceRampProfileCalc` / `FC_DL_ForceReversalGuardCalc` / `FB_DL_ForceInsertSeq` | 词根 `Force` 名称命中 30+ 件（族域判定词根饱和） | `FB_DL_PressForceCurveExec` / `FB_DL_GripperForceVerify` 等 | 改 `Compliance*` / `Impedance*` 词头（命中 0），件序 6/8/10 |
| `FC_DL_MsaGrrRatioCalc`（首版签名 3×REAL→(REAL,REAL)） | 与在册件撞签名 | `FC_DL_GearModuleFromCpCalc` / `FC_DL_GrindWheelPeripheralSpeedCalc` | 增第三出参 `fPctPv` 解撞 |
| `FC_DL_ImpedanceParamCalc`（首版 5×REAL→(REAL,REAL,BOOL)） | 与 15 件共用签名 | `FC_DL_BatteryBackupTimeCalc` 等 15 件 | 出参改 `(REAL,REAL,REAL)` 解撞 |

**必须回避域自查**：五轴 CNC RTCP／求根单步算子／七段数码管／在线水质分析／卷材 EPC 纠偏／锂电正极烧结／稀土溶剂萃取／AGV-AMR 运动学／港口岸桥防摇／卷烟制丝／数据中心精密空调／铸造砂处理／玻纤拉丝／铝电解／啤酒酿造／起重与防摇 —— **40 件零触碰**（词根 `Taper` 7 文件、`Gantry` 13 文件、`SevenSeg`、`Rtcp`、`Ph`、`WebGuide`、`Cathode`、`Re`、`Mecanum`、`Crane`、`Tobacco`、`Crah`、`GreenSand`、`Bushing`、`Potline`、`Brew` 相关词根一件未用）。

---

## §8 本轮特别红线（逐件强制，S3 执行清单）

1. **禁 PROPERTY**：RuSTy 编译器完全不支持 `PROPERTY` / `END_PROPERTY`（历史 20 个 FB 因此编译不过）。4 个 FB（10/20/30/40）一律用 `VAR_OUTPUT` 或 `METHOD`，件内出现 `PROPERTY` 一词即判 FAIL。
2. **禁 `FOR..DOWNTO`**：RuSTy 报 E007。降序循环一律镜像升序 `FOR nJ := 0 TO n-1 DO nIdx := n-1-nJ;`——命中件：10（相位回退）、20（层循环）、30（方向扫描）、32/38（位拼装反向）。
3. **禁 `LOWER_BOUND/UPPER_BOUND` 用于定长数组**（E037）：数组边界用编译期常量 `VAR CONSTANT` 夹界——命中件：18（ARRAY[0..9] 双数组）、19（ARRAY[0..9]）。
4. **禁 `SHL` 第一参数字面量**（会被推成 DINT）：先赋 `WORD`/`DWORD` 变量再移位——命中件：21~29（全族）、31~33、36、38、39。
5. **Inf/NaN 双判 + 出口改写**：`IF (x<>x) OR ((x-x)<>0.0) THEN` 判据与实值出口必须**同源**（判未夹原始值，不得先夹再判——R90 教训），且故障时把 REAL 出口写到安全值——命中件：1~9、11~19、29、35、37、40。
6. **零全局耦合 / 零物理地址 / 纯 IEC**：不出现 `GVL`、`VAR_EXTERNAL`、`%IX/%QX/%MW`；外部数据一律经引脚注入。
7. **中文注释 100% + 变量同行物理意义与单位**（`N`/`N/mm`/`mm/s`/`s`/`Hz`/`bit`/`圈`），阈值一律提为 `VAR CONSTANT` 或入参（零魔法数）。
8. **码位**：本轮 40 件沿用各子库既有故障码段，新件不新开字母前缀轨（故障码单轨，R34 收口纪律）；信息级不置 `bError`，故障级恒伴 `bError=TRUE`。
