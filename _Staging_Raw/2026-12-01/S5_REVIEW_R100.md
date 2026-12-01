# S5 审校 R100

- 审校人：S5 质量审校官（道莅工业代码库工厂 v2.0.0 七席之一）
- 批次：R100（R99 断轮抢回批次）44 件 ｜ 输入：`r100_recover44.txt` / `S4_VERDICT_R100.md` / `r19_R100_44.json` / `INDEX_REGISTRY.json`（2161 条）
- 口径：只审校不改码，未修改任何 `.st` 文件（本轮所有脚本落在 `_Staging_Raw/2026-12-01/`，只读）
- 取证脚本：`_s5_dedup_r100.py`（三道去重）→ `_s5_dedup_r100.json`；`_s5_exitmap_r100.py`（出口赋值图）→ `_s5_exitmap_r100.json`
- 抽样种子：`random.Random(20261201)`，从 39 件简单件抽 12 件（名单见 §二）

**汇总：审校 44（去重全量）｜ 深查 17 ｜ 回代 14 ｜ PASS 13 ｜ BLOCK 0（新增，S4 已判 4 件在案）｜ MAJOR 5 件 ｜ MINOR 12 条 ｜ 拒收 0**

---

## 一、去重结论

### 1.1 三道去重汇总

**名称 0 拦截 / 签名 0 拦截 / 语义 0 拦截（拒收 0）｜ 语义-码位级命中 4 件（不拒收，转 MAJOR 派号）**

| 道 | 方法 | 结果 |
|---|---|---|
| a) 名称 | 44 件名 vs registry 2161 条名；vs 磁盘全部 2161 个 `.st` 名（含跨子库同名计数）；批内 44×43/2 互比；规范化（去 `FB_/FC_/I_/ST_/E_/DL_`）同名比对；**编辑距离 ≤2 近似名比对**（防拼写微变绕过） | **0 命中**。① 44 件名全部不在 registry；② 磁盘无跨子库同名（每个 basename 计数 = 1）；③ 规范化后与 registry 无同名；④ 编辑距离 ≤2 的近似名 **0 对**（`_s5_dedup_r100.json` → `name_hit_registry/name_hit_disk/name_hit_norm` 三项全空） |
| b) 签名指纹 | `sha1(种类 + 入参名:类型有序串 + 返回类型)[:16]`，44 件 × 2161 件全库重算比对（非仅比对旧指纹库，避免旧库只覆盖 1549 件） | **0 拦截**。非全 REAL 桶 0 命中（IceBinFullChk 含 BOOL 入参、4 件 FB 无 REAL 入参，均无信号命中）。**批内 1 例 SIGFULL 全同**：`FC_DL_FgdInletSo2LoadCalc` ↔ `FC_DL_FgdOutletSo2LoadCalc`（入参名/类型/顺序/返回类型完全一致）→ 按「FgdInlet/Outlet 属有效族」判**有效变体，放行**（见 §1.3 存疑放行①）。**全 REAL 桶按令剔除**：44 件中 39 件落该桶（全部 FC 除 IceBinFullChk），该桶历史假阳性率 100%，不据此判重 |
| c) 语义 | 头注一句话功能 + 词根交集 ≥2 + `function_tags` + 同族设备域；对每件取 Top8 语义邻件逐一核 | **0 拦截**。逐族核验结论见 §1.2。另做**码位级语义比对**：4 件 FB 的 20 个故障码中 **12 个**与在库件同码异义（多数级别相反）→ 计 MAJOR（不构成组件重复，拒收 0） |

### 1.2 语义道逐族核验（Top1 邻件均判非重复，附核验依据）

| 本轮件 | Top1 语义邻件 | 判 | 依据 |
|---|---|---|---|
| FC_DL_CdqHeatRecoveryCalc | FC_DL_GrateCoolerHeatRecoveryCalc | 非重 | 本件=干熄焦 CDQ「产汽量×回收焓 ÷ 焦炭显热」，邻件=水泥窑篦冷机「二/三次风显热 ÷ 熟料可供热」，入参集合（蒸汽量/焦量 vs 两路风量/熟料量）与分母物理量完全不同，设备域不同 |
| FC_DL_ByproductGasYieldCalc | FC_DL_BiogasYieldCalc | 非重 | 焦炉副产品煤气产率（干馏工况）vs 厌氧沼气产率，气相体系与产率基准不同 |
| FC_DL_DeodorizerSteamCalc | FC_DL_DryerSteamDemandCalc | 非重 | 脱臭汽提直接蒸汽（工艺汽）vs 干燥器热需求折算 |
| FC_DL_CokeBulkDensityCalc | FC_DL_BitDensityCalc / FC_DL_PlasmaPowerDensityCalc | 非重 | 仅词根 density 相同，物理量（t/m³ 堆密度 vs 面密度/功率密度）无关 |
| FC_DL_IceMeltLossCalc | FC_DL_FlatWallHeatLossCalc 族 | 非重 | 冰融化质量损失 vs 围护结构热损，量纲 kg vs W |
| FC_DL_So2RemovalEffCalc | FC_DL_TrayMurphreeEffCalc / FC_DL_PhSlopeEffCalc | 非重 | 脱硫效率 (1-出/入) vs 板效率/斜率效率，定义式不同 |
| 4 件 FB（*Seq） | FB_DL_BatchDoseSeq / FB_DL_BatchTransferSeq / FB_DL_CuringOvenSeq / FB_DL_AnodeLineTransferSeq 等 | 非重 | 相集（相名/相数/相序）与工艺设备域均不同；四件 FB 枚举类型 `E_DL_FgdLvlPhase / E_DL_CokeSeqPhase / E_DL_OilSeqPhase / E_DL_IceSeqPhase` 全库**唯一属主**（各计数 = 1，符合实战规则 11③） |

### 1.3 存疑放行清单（供 S0 复议，本席不判拒收）

1. **FC_DL_FgdInletSo2LoadCalc / FC_DL_FgdOutletSo2LoadCalc**：签名指纹全同、算式逐行同构，差异仅默认水分 8.0 vs 10.0 与注释。放行依据：① 任务书明列「FgdInlet/Outlet/Margin 族」为有效族；② 出口件头注 L10-11 声明工程价值「入口/出口测点采样链路独立，故障归因必须分开」。**但该声明与实现自相矛盾**：两件共用 `16#0001_0001~0004` 同一组码位（入口 L62/68/78/97，出口 L63/69/79/98），「不共用码位语义」未落地 → 已计入 MINOR 第 10 条族级项。若 S0 认为归因分离价值不足，可整件合并为带测点参数的单件，本席不反对。
2. **FC_DL_IceBinFullChk 安全侧方向**：段 1（L55）安全预置取「不判满」（`bBinFull=FALSE`），头注 L54 给出理由「防误停输冰链」；但仓满类异常在 5.5 方向性口径下属「超重类应终止」。属**已声明**的设计选择（R191② 合规），不做缺陷判，请 S0 定族级方向。
3. **nCycleCnt / nBatchCnt 在撤使能时清零**：4 件 FB 均按 R20 清计数器（Fgd L112、Coke L112、Oil L124、Ice L120），但语义是「完成循环/批次数」统计量，撤使能即抹除会丢生产统计。头注已声明 R20 口径，故列为存疑而非缺陷。
4. **39 件落全 REAL 桶**：按令剔除后，这批件的签名指纹道实际只有「入参名」一维在起作用（本席已补入参名进指纹，未降级为批内互比）。

---

## 二、定向扫查（逐件行号证据）

扫查集合 = 4 件 C4 复杂件 + 2 件机检 MAJOR 件（去重后 5 件）+ 固定种子抽 12 件 = **17 件**。
抽样件（种子 20261201）：`FC_DL_AbsorberPhTrimCalc`、`FC_DL_CokingTimeEstimateCalc`、`FC_DL_FgdInletSo2LoadCalc`、`FC_DL_FgdOutletSo2LoadCalc`、`FC_DL_IceBinFullChk`、`FC_DL_IceStorageSocCalc`、`FC_DL_IceWaterFilmThkCalc`、`FC_DL_LimestoneFeedRateCalc`、`FC_DL_MistEliminatorDpCalc`、`FC_DL_OvenPushForceCalc`、`FC_DL_So2RemovalEffCalc`、`FC_DL_SulfiteOxidationRateCalc`。

### 2.1 L4 静态出口分析（本席核心防线，五问逐件）

**① 每个 `VAR_OUTPUT` 在每条返回路径上是否都有赋值**（取证表：`_s5_exitmap_r100.json`）

| 件 | 出口赋值行 | 判定 |
|---|---|---|
| FB_DL_FgdAbsorberLevelSeq | `ePhase -> []`（**零赋值**）；bCmdFeedValve [123,130,134,137,145,152,173,178,191]；bCmdPump [124,131,146,153,156,162,165,174,179,192]；bDone [93]；bError [102,140,168,182,190]；uErrorId [175,198]；nCycleCnt [103,112,158] | **命中①**：`ePhase` 声明于 L60（带初值 `:= eFgdLvlIdle`）却全文件零赋值，函数体 20 处全写 `_ePhase`。与 S4 §FAIL E048 **同一根因**，已派 S6，本席不重复计缺陷，仅作 L4 ① 命中记录 |
| FB_DL_CokeOvenPushSeq | `ePhase -> []`；bCmdPush [121,129,134,137,145,160,177,183,197]；bCmdCoal 9 处；bCmdLeveller 9 处；bDone [93]；bError 6 处；uErrorId [180,205]；nCycleCnt [103,112,166] | 同上（声明 L60，函数体 21 处 `_ePhase`），已派 S6 |
| FB_DL_OilRefineryBatchSeq | `ePhase -> []`；四指令各 10 处；bDone [105]；bError 7 处；uErrorId [213,240]；nBatchCnt [115,124,198] | 同上（声明 L69，函数体 24 处），已派 S6 |
| FB_DL_IceHarvestSeq | `ePhase -> []`；三指令各 9 处；bDone [101]；bError 6 处；uErrorId [188,213]；nCycleCnt [111,120,174] | 同上（声明 L66，函数体 21 处），已派 S6 |
| 13 件 FC | 全部「预置行 + 计算行（+钳位行 + 兜底行）」，且**所有 `RETURN` 行号均大于预置行号**（如 FgdInlet RETURN@[63,69,98] > 预置@[48-54]） | PASS，无早退漏赋值 |

**② 故障分支的出口值是否引用原始入参（禁止）**

- 4 件 FB：故障分支出口均为常量 `FALSE` + 锁存槽 `_uFaultCode`（Fgd L173-175、Coke L177-180、Oil L209-213、Ice L185-188），段尾回放 `uErrorId := _uFaultCode`（Fgd L198 / Coke L205 / Oil L240 / Ice L213）→ **无原始入参直穿，PASS**。
- FC 侧：故障分支出口一律写常量（如 Hexane L57-58 `fUpperTrip/fLowerTrip := 0.0` 在闸前 L64-66 之前，属「段1 预置 → 段2 早退」正范式）→ **PASS**。

**③ 出口赋值是否存在多个裁决段（应只有一个最终裁决段）**

- **命中（MINOR）**：4 件 FB 的 `uErrorId` 各有 2 个写点（故障相分支 + 段尾回放），二者互斥但**进故障相那一拍两处都不执行**（相已在 CASE 内改为 Fault → 段尾 `IF _ePhase <> Fault` 为假）→ 该拍 `bError=TRUE` 而 `uErrorId` 仍为上一拍值（典型为 0）。证据：Fgd L175+L198 / Coke L180+L205 / Oil L213+L240 / Ice L188+L213。修法：删故障相分支写点，段尾改无条件 `uErrorId := _uFaultCode`（`_uFaultCode` 复位后为 0，行为等价且单点裁决）。
- FC 侧 13 件均为单链式钳位（计算→钳位→非有限兜底），无并列裁决段 → PASS。

**④ 使能 / 超时 / 许可三者互斥关系**

- Fgd：`tonLvlTo.IN`(L86) = 相=Fill ∧ bEnable ∧ ¬latch；`tonDischMin.IN`(L87) = 相=Drain ∧ bEnable ∧ ¬latch；`tonPumpFb.IN`(L88) = bCmdPump ∧ ¬bPumpRunFb ∧ bEnable ∧ ¬latch。三窗使能域按相交为空（Fill/Drain 相斥）→ **成立**。
- Coke L84-88 / Oil L95-100 / Ice L91-96：四超时窗均带相判定，`tonFbLoss` 带 `(相<>Idle) ∧ (相<>Fault)`，各窗域互不重叠 → **成立**。
- **命中（MINOR）**：Ice `tonBinFull.IN`(L96) = bBinFullIn ∧ bEnable ∧ ¬latch，**缺相判定**，而 `.Q` 仅在 Convey 相消费（L156）→ 满仓确认可跨相（Harvest/Bin 相）累积，进入 Convey 首拍若计时已到则输冰相 0 长度瞬跳（输冰未动作即开冰仓门）。

**⑤ 状态变量是否被多个 CASE 分支重复写**

- 4 件 FB：相量仅在各分支内迁移、段 3/段 4（复位/撤使能）前置统一改写，同拍无二次写；`_uFaultCode/_bFaultLatch/bError` 只在故障分支写、复位段统一清 → **无重复写竞争**。
- Ice `nCycleCnt` 写点 3 处（CASE L174 增量 / 复位 L111 清 / 撤使能 L120 清），互斥成立 → PASS。
- **族级 MINOR**：撤使能清计数条件三种写法 —— Fgd L111-113 仅 `Fill|Drain` 相清；Coke L111-114 / Oil L123-126 / Ice L119-122 为「任意非 Fault 相」清。同族同语义件口径漂移（FB51-9② 横向口径要求）。

### 2.2 12 项扫查逐项结论（带行号；未命中亦给证据行）

| # | 扫查项 | 结论 | 行号证据 |
|---|---|---|---|
| 1 | 组态闸是否结构早退 | FC 13/13 PASS（闸内 RETURN）；**FB Fgd 命中 MAJOR** | Fgd 无任何组态闸：`fLvlFillDoneM`(L52)/`fLvlLowM`(L53) 直接进 L133/L155 判据；43/44 件 REAL 入参 100% 入非有限闸，仅 Fgd 漏 2 个（闸段 L83 只闸 fLevelM）。Coke/Oil/Ice 无 REAL 入参，其 TIME 配比仅头注声明（Fgd L19-20、Coke L18-19、Oil L23-25、Ice L22-24）无运行时校验 → MINOR |
| 2 | 除子是否全部有闸 | 17/17 PASS | FgdInlet L90 `/ (100-fH2oLoc)` ← 闸 L67（H2O<90，且 L84 负值归 0 → 分母域 (10,100]）；So2RemovalEff L70 `/fInMgNm3` ← 闸 L57；MistElim L72 `/fSpanPa` ← 闸 L64；CokingTime L87 `/fDeltaTC` ← 闸 L69；OvenPush L73 `/fINormA` ← 闸 L60；LimestoneFeed L92 `/fPurityLoc` ← 闸 L73；IceStorageSoc L86 `/fCapLoc` ← 闸 L67、L89 `/fMeltLoc` ← 闸 L88；IceWaterFilm L79 `/(fAreaLoc*fRhoLoc)` ← 闸 L64 双判；OilFfa L88 `/fNaohLoc` ← 闸 L68；AbsorberPhTrim / SulfiteOx / Hexane / IceBinFull / 4 件 FB：无除法或除常数字面量 |
| 3 | 非有限输入是否闸住 | FC 13/13 PASS；**FB Fgd 命中 MAJOR** | 闸式统一为 `(x = x) AND ((x-x) = 0.0)` 正写双判：FgdInlet L57-59(3 入参)、AbsorberPhTrim L65-69(5/5)、MistElim L53-55(3/3)、CokingTime L57-60(4/4)、Hexane L64-66(3/3)、IceBinFull L67-70(4/4)、IceStorage L57-59(3/3)、IceWaterFilm L54-56(3/3)、LimestoneFeed L63-65(3/3)、OvenPush L51-52(2/2)、So2Removal L48-49(2/2)、SulfiteOx L54-55(2/2)、Fgd L83(仅 1/3 入参) |
| 4 | 单位/量纲方向 | PASS（详见 §三 代数值回代，14/14 量纲自洽） | 关键换算：FgdInlet L43 `1.0E-6`（mg→kg）与 L90 `×100.0`（湿基→干基）方向正确；IceWaterFilm L42 `1000.0`（m→mm）；OilFfa L44-45 `40/282`；LimestoneFeed L47-48 `100.09/64.06`；CokeBulk L42 `1.0 t/m³` |
| 5 | 状态机相迁移闸位 | 4 件 FB：相内累计与跨相清零正确；**Fgd Hold 相命中 MAJOR** | 各 TON `IN` 均带相等判定（Fgd L86-88、Coke L84-88、Oil L95-100、Ice L91-96）→ 跨相自动复位，无「相内仍在累计」；Fgd `eFgdLvlHold`(L144-149) 仅 1 条退出分支 |
| 6 | 同拍竞态 | PASS（4 件均按「本拍事件优先于超时」实现） | Fgd Fill L133 液位判据先于 `ELSIF tonLvlTo.Q` L136；Fgd Drain L155 先于 L160 许可丢失、先于 L164 泵反馈超时；Coke L133/148/163、Oil L147/163/179/195、Ice L141/156/171 同构 |
| 7 | 锁存解除式是否可达 | PASS | 复位段：Fgd L99-107、Coke L99-107、Oil L111-119、Ice L107-115，均 `_bFaultLatch := FALSE` + `_uFaultCode := 0` + `bError := FALSE` + 相迁回 Idle，**可达**（无「永假防御」形态）。Fgd 附加可达性推演：液位 NaN 时 L187 每拍重新置 0303，复位后故障立即重现——属正确安全行为（信号未恢复不应可复位），非缺陷 |
| 8 | 推进/超时是否同源 | PASS | 推进源 ≠ 超时源全部成立：Fgd Fill 推进=液位电压比较(L133) / 超时=TON(L136)；Drain 推进=液位+最短时间(L155) / 超时=泵反馈 TON(L164)；Coke/Oil/Ice 推进=完成信号、超时=相 TON（如 Coke L133 vs L136）。已对照 `FB_DL_RailPowerSequence` v1.0.3 的「沿 OR 电平」口径，确认本轮 4 件按电平推进不构成「同源静默挂死」 |
| 9 | TON/R_TRIG 是否无条件周期刷新 | PASS 4/4 | 全部实例调用位于 CASE 之前：Fgd L86-90（段 2），Coke L84-90（段 1），Oil L95-102（段 1），Ice L91-98（段 1）；CASE 段内零实例调用 |
| 10 | 输出是否全覆盖赋值 | 13 件 FC PASS；4 件 FB 仅 `ePhase` 未覆盖（已派 S6） | 见 §2.1① 取证表 |
| 11 | 信息级码是否误置 bError | 4 件 FB PASS（故障码后 3 行内置 bError）；FC 族级口径问题 → MINOR | FB：Fgd L138→L140、L166→L168、L180→L182、L188→L190；Coke L138→L140、L153→L155、L170→L172、L186→L188、L194→L196；Oil L152→L154、L168→L170、L184→L186、L202→L204、L220→L222、L228→L230；Ice L146→L148、L161→L163、L178→L180、L194→L196、L202→L204。FC 反例：信息级钳位码写入名为「故障码」的 `uErrorId` 且 `bValid` 仍 TRUE —— FgdInlet L78/82/86→L101、So2Removal L66→L87、AbsorberPhTrim L79/83→L116、IceStorageSoc L78/82→L101、OvenPush L69→L90 |
| 12 | 复位清单是否完整 | PASS（无漏清项）；口径问题并入 §2.1⑤ | 复位段清除对象逐一核对无遗漏：4 件仅持 `_uFaultCode/_bDoneI/_bFaultLatch` 三个锁存量（Fgd L69-71、Coke L70-72、Oil L80-82、Ice L76-78），复位段覆盖 `_uFaultCode/_bFaultLatch`，`_bDoneI` 由段内每拍自清（Fgd L93-96、Coke L93-96、Oil L105-108、Ice L101-104），无跨批残留 |

### 2.3 机检（r19）MAJOR 复核 —— 本席独立结论

| 件 | 机检项 | S4 结论 | 本席结论 | 依据 |
|---|---|---|---|---|
| FC_DL_HexaneResidualChk | L39 `R19_EXIT_FROZEN` | 误报 | **同意误报** | 闸前预置确实存在：L57 `fUpperTrip := 0.0` / L58 `fLowerTrip := 0.0`，位于 L64-66 非有限闸之前 → 「段1 预置 → 段2 早退」正范式；三个 REAL 入参 L64-66 正写双判完整；故障分支 L69-71 只写码 + RETURN，出口冻结在 0.0，NaN 无穿透路径（`_s5_exitmap` 亦证 fUpperTrip 赋值行 [57,92] 均非常量外来源） |
| FB_DL_FgdAbsorberLevelSeq | L51/L52 `R19_NF_UNGUARDED` | 部分误报（设定值≠测量值） | **判真缺陷（MAJOR，与 S4 分级不一致，见 §五 M1）** | 测量量 `fLevelM` 已在 L83 双判并被 `bLvlFin` 全闸入，S4 该半句成立；但**设定值口径不能豁免**：本批 43/44 件的 REAL 设定值入参（含带安全缺省的 `fH2oPct`、`fDripMHz` 等同型）**全部**纳入非有限闸（脚本实测清单），独此件漏；且缺 `fLvlLowM < fLvlFillDoneM` 配比校验，`+Inf` 经 L155 恒真使排浆提前判完成 |
| 4 件 FB（r19 `R20_LATCH_NO_CLEAR` ×12 条） | L68-70 / L69-71 / L79-81 / L75-77 | S4 未逐条复核 | **判全数误报** | 12 条全部指向锁存量未清零，而 4 件的复位段均显式清除：Fgd L100-102、Coke L100-102、Oil L112-114、Ice L108-110（`_uFaultCode := 0` / `_bFaultLatch := FALSE` / `bError := FALSE`）。r19 的判据未跟随 `IF rtReset.Q THEN` 分支内赋值 |

---

## 三、代数值回代（14 件，每族 ≥2）

> 方法：手算典型输入 → 输出，与本件头注算例 + 实现式三方对拍；量级偏差 ≥10× 判 MAJOR。族 A=FGD 脱硫、B=焦炉、C=油脂精炼、D=片冰机。

**族 A（R99-A，7 件）**

1. `FC_DL_FgdInletSo2LoadCalc`：Flow=1,000,000 Nm³/h、Wet=2,000 mg/Nm³、H2O=8 %。干基 = 2000×100/(100−8) = **2173.91** mg/Nm³；负荷 = 1.0E6 × 2173.91 × 1.0E-6 = **2173.91 kg/h**。头注 L13 给 2173.9 → 偏差 0.004 %。量纲：Nm³/h × mg/Nm³ = mg/h，×1E-6 = kg/h ✓ **PASS**
2. `FC_DL_FgdOutletSo2LoadCalc`：Flow=1,050,000、Wet=35、H2O=10 %。干基 = 35×100/90 = 38.89；负荷 = 1.05E6×38.89E-6 = **40.83 kg/h**。头注 40.8 → 偏差 0.07 % ✓ **PASS**（另：与入口件同构已记入 §1.3 存疑放行①）
3. `FC_DL_So2RemovalEffCalc`：In=3000、Out=150 → ratio 0.05 → **95.0 %**（头注 95.0 ✓）。反向向量：In=1000、Out=1200 → ratio 1.2 >1 → L73-76 出口置 0 + 码 `0001_0003`，**不输出负效率** ✓ **PASS**
4. `FC_DL_MistEliminatorDpCalc`：Act=375、Clean=150、Foul=600 → span 450、rise 225 → **50.0 %**（头注 50.0 ✓）。越界向量：Act=800 → 144.4 % → L78-81 钳 100 + `0001_0003` ✓ **PASS**（码未登头注，MINOR）
5. `FC_DL_LimestoneFeedRateCalc`：SO2=2000 kg/h、Ca/S=1.05、纯度 90 % → nSO2 = 2000/64.06 = 31.22 kmol/h → nCa = 32.79 → 纯量 32.79×100.09 = 3282 kg/h → 石灰石 = **3646 kg/h**。头注 3645 → 偏差 0.03 %。量纲：kg/h ÷ g/mol = kmol/h ✓ **PASS**
6. `FC_DL_AbsorberPhTrimCalc`：pH=5.60、Set=5.30、db=0.15、gain=25 → dev 0.30 → trim = (0.30−0.15)×25 = **3.75 %**（头注 3.75 ✓）。连续性：dev=0.1501 → 0.0001×25 = 0.0025 %，无阶跃 ✓；饱和：dev=1.0 → 21.25 → LIMIT 钳 **10.0**（L105）✓ **PASS**
7. `FC_DL_SulfiteOxidationRateCalc`：O2=4.0、k=0.8 → arg = −3.2 → EXP(−3.2)=0.04076 → **95.92 %**（头注 95.9 ✓）。端点：O2=0 → 0.0 %（头注「O2=0 → 0 %」✓）；O2=100、k=1 → arg=−100 → L74 钳 −10 → 99.995 %，**无上溢** ✓ **PASS**

**族 B（R99-B，3 件）**

8. `FC_DL_CokingTimeEstimateCalc`：W=450 mm、Flue=1250 °C、Tref=1000 → ΔT=250 → 0.0222×450²/250 = 0.0222×810 = **17.98 h**（头注 17.98 ✓）。量纲：[h·°C/mm²]×mm²/°C = h ✓ **PASS**
9. `FC_DL_OvenPushForceCalc`：I=180、Inorm=150 → **120.0 %**；L74 上限钳 200 未触发；**L78 `> 120` 为严格大于 → `bHighIdx = FALSE`**，而头注 L12 写「120.0 %（触警）」→ 边界口径不一致（MINOR，边界点恰为算例值，属 R153 类「正好整除点必须写进向量」问题）。越界向量：I=400/150 = 266.7 → 钳 200 + `0001_0003`，且 200>120 → 触警 ✓ **PASS（含 MINOR）**
10. `FC_DL_CokeBulkDensityCalc`：Dry=0.52、w=5 % → 0.52×0.95 + 0.05×1.0 = 0.494+0.050 = **0.544 t/m³**（头注 0.544 ✓）。越域向量：w=40 % → L68 LIMIT 钳 30 → 0.364+0.300 = **0.664** + `0001_0003` ✓ **PASS**

**族 C（R99-C，2 件）**

11. `FC_DL_HexaneResidualChk`：Limit=50、Hyst=5 → half=2.5 → 上阈 **52.5** / 下阈 **47.5**（头注一致 ✓）。向量：Res=60 → 60>52.5 → state TRUE；Res=45 → 45<47.5 → FALSE；Res=49 → 带内 → 保持原态（L104-110）✓ 迟滞逻辑成立 **PASS**
12. `FC_DL_OilFfaNeutralizationCalc`：Oil=10,000 kg/h、FFA=2.0 %、NaOH=20 % → 纯碱 = 10000×0.02×(40/282) = 10000×0.02×0.141844 = **28.37 kg/h**；碱液量 = 28.37/0.20 = **141.84 kg/h**（L87-88）。**头注 L13-14 写「= 14.18 kg/h」，与其自列算式 `10000*0.02*0.1418/0.2` 的结果相差 10×**（0.1418×200/0.2 = 141.8）。实现正确、头注算例错 → **MAJOR（M4）**；量纲 kg/h × [-] × [g/mol÷g/mol] = kg/h ✓

**族 D（R99-D，2 件）**

13. `FC_DL_IceStorageSocCalc`：Cap=20,000 kg、Remain=8,000、Melt=2,000 kg/h → SOC = **40.0 %**、空桶 = **4.0 h**（头注一致 ✓）。端点：Melt=0 → L88 不满足 → `fEmptyEstH` 保持哨兵 **−1.0**（L51）✓；Remain=25,000 > Cap → L80-83 钳回 20000 → SOC 100 % + `0001_0003` ✓ **PASS**
14. `FC_DL_IceWaterFilmThkCalc`：Mass=500 kg、Area=25 m²、Rho=917 kg/m³ → 500/(25×917) = 0.021812 m ×1000 = **21.81 mm**（头注 21.8 ✓）。量纲 kg/(m²·kg/m³)=m→mm ✓ **PASS**

**回代小结：14/14 量纲自洽，13/14 与头注算例吻合，1 件（OilFfa）头注差 10× 而实现正确。**

---

## 四、缺陷清单（文件:行号 ｜ 级别 ｜ 扫查项 ｜ 现象 ｜ 修法）

> 4 件 FAIL（`_ePhase` 未声明）已由 S4 判死并在 S6 修复中，本表不重复评价其编译错误。

| # | 文件:行号 | 级别 | 扫查项 | 现象 | 修法（派 S6） |
|---|---|---|---|---|---|
| M1 | FB_DL_FgdAbsorberLevelSeq.st:52,53 → 133,155 | **MAJOR** | ①③（R151 组态域闸） | `fLvlFillDoneM`(L52)/`fLvlLowM`(L53) 两个 REAL 设定值**未入非有限闸**（闸段 L83 只闸 fLevelM），全批 44 件唯此一件漏；且无 `fLvlLowM < fLvlFillDoneM` 配比校验。`fLvlLowM = +Inf` → L155 `fLevelM <= fLvlLowM` 恒真 → tonDischMin.Q 一到即判排浆完成、nCycleCnt(L158) 照加、`bDone` 误发（工艺残浆 + 完成脉冲虚报，无故障码） | 段 1 增设组态闸（置于 L83 之前）：两值纳入正写双判 → `fLvlLowM < fLvlFillDoneM` 不成立置 `0001_0305` 并 `_ePhase := eFgdLvlFault`；合法域内按 `MIN/MAX` 钳位。正常组态下行为零变更 |
| M2 | FB_DL_FgdAbsorberLevelSeq.st:144-149 | **MAJOR** | ⑤（R98 / FB32-6） | `eFgdLvlHold` 属 eWait 类相，**仅 1 条退出分支**（L147 `bDischEn ∧ bEnable ∧ ¬latch`），缺「进相前置条件（液位 ≥ 建液位判据）已消失」出口，且无相超时。排浆许可永不到达时静默驻留：双阀关、无码、无超时，液位跌破建液位判据后也回不到 Fill | L147 后增 `ELSIF bLvlFin AND (fLevelM < fLvlFillDoneM * 0.98) THEN _ePhase := eFgdLvlFill;`（回差 2 % 防抖）；如坚持无限驻留，须在 Hold 增相超时码并在头注声明 |
| M3 | FB_DL_FgdAbsorberLevelSeq.st:138,166,180,188<br>FB_DL_CokeOvenPushSeq.st:138,153,170,186,194<br>FB_DL_OilRefineryBatchSeq.st:152,168,184,202,220,228<br>FB_DL_IceHarvestSeq.st:146,161,178,194,202 | **MAJOR** | 语义（码位级） | **码位 CLASH ×12 码 / 4 件**：与在库件同码异义，且多数**级别相反**（本件故障级，在库件信息级）：`0001_0301`↔`FB_DL_ToggleButtonBank`(信息级「Pulse 上电单拍脉冲」)、`0001_0302`↔`FB_DL_MutexOwnerAudit`(信息级)、`0001_0402/0403`↔`FC_DL_TimeRatioCalc`(信息级钳位)、`0001_0404/0405`↔`FC_DL_RatioToPwrDb`(信息级)、`0001_0502`↔`FB_DL_MutexOwnerAudit`(故障级「非法相位 ID」)、`0001_0601~0605`↔`FC_DL_SearchMinMaxDint/Udint`。HMI 按码位聚合时会把「液位超时」显示成「上电脉冲」，或把故障按信息级过滤掉 | 派号权归 S0：由收口阶段对 4 件重派未占用子带（Fgd 0301-0304、Coke 0401-0405、Oil 0501-0506、Ice 0601-0605 整体迁移），4 件头注码表同步；本席不就地改码 |
| M4 | FC_DL_OilFfaNeutralizationCalc.st:13-14 | **MAJOR**（文档级，实现正确） | ④（量级 10×） | 头注算例「10000*0.02*0.1418/0.2 = **14.18** kg/h」算式与结果自相矛盾（正确值 141.84），与实现（L87-88 = 141.84）相差 **10×**。验收按头注对拍会把正确实现判成错 10 倍 | 改头注为 `→ 10000×0.02×0.1418/0.2 = 141.8 kg/h`；同时把 L8-9 公式中的 `FFA%` 改为 `FFA/100`，消除「百分数 or 分数」二义 |
| m1 | FC_DL_MistEliminatorDpCalc.st:80 | MINOR | ⑪ | 使用 `16#0001_0003`（>100 % 钳位），头注码表 L16-17 只登 `0001_0001/0002_0001/0001_0004` → 码表漏登 | 头注补登 `16#0001_0003 趋势超清洗判据已钳 100 %` |
| m2 | FC_DL_IceBinFullChk.st:90,94 | MINOR | ⑪ | 使用 `16#0001_0003`（负料位/负扭矩钳位），头注 L20 只登 `0001_0001/0002` → 码表漏登 | 头注补登 |
| m3 | FC_DL_OvenPushForceCalc.st:12 vs 78 | MINOR | ④边界 | 头注算例「180/150 → 120.0 %（触警）」，实现 L78 为 `> DL_IDX_HIGH`(120) 严格大于 → 120.0 不触警（头注与判据不一致；且 120 恰为算例值，属 R153「正好整除点须入向量」类） | 二选一：L78 改 `>=`，或头注算例改「（临界，不触警）」并补 121 % 向量 |
| m4 | FC_DL_AbsorberPhTrimCalc.st:18-19 vs 85-88 | MINOR | ①⑪ | 头注声明 `0001_0003`「负死区/负增益/超上限均告警**不拒算**」，实现 L85-88 对 `fTrimMaxPct ≤ EPS` 执行 `RETURN` 拒算（bValid 保持 FALSE），且「拒算」与「钳位」共用同一码 | 头注改「超上限 ≤0 拒算」，并为拒算另置码（或改用 `0001_0002` 段语义） |
| m5 | FB_DL_CokeOvenPushSeq.st:15 vs 133,148,163 | MINOR | ⑥⑧名实 | 头注「本拍完成信号**沿**先于该相超时迁移消化」，实现为**电平**判据（`IF bPushDoneI THEN`，无 R_TRIG）→ 名实不符；电平判据下预闭合的到位信号会使相 0 长度瞬跳（不构成静默挂死，但与头注口径不一致） | 头注改「电平（含预闭合直过）」并补「反馈预闭合」处置口径段（对齐 `FB_DL_RailPowerSequence` v1.0.3 写法） |
| m6 | FB_DL_IceHarvestSeq.st:96（消费 L156） | MINOR | ④⑤ | `tonBinFull.IN` 缺相判定，满仓确认可跨相累积 → 进 Convey 首拍即可能满足，输冰相 0 长度（输冰未动作即开冰仓门） | `IN := bBinFullIn AND bEnable AND (_ePhase = eIceSeqConvey) AND NOT _bFaultLatch`；或头注声明「跨相累积」口径 |
| m7 | Fgd L175+L198｜Coke L180+L205｜Oil L213+L240｜Ice L188+L213 | MINOR | ③ | `uErrorId` 双写点且进故障相那一拍两处均不执行 → `bError=TRUE` 而 `uErrorId` 停留上一拍值（通常 0）一拍窗；出口非单点裁决 | 删故障相分支写点，段尾改无条件 `uErrorId := _uFaultCode`（复位后槽值为 0，行为等价） |
| m8 | Fgd L111-113｜Coke L111-114｜Oil L123-126｜Ice L119-122 | MINOR | ⑤族级口径 | 撤使能清计数条件三种写法：Fgd 仅 `Fill\|Drain` 相清，Coke/Oil/Ice 任意非 Fault 相清 → 同族同语义件横向口径漂移 | 统一为「仅动作相清」（Fgd 口径）；族内 4 件同改，或 S0 定口径后统一 |
| m9 | Fgd L19-20｜Coke L18-19｜Oil L23-25｜Ice L22-24 | MINOR | ①（R100 延伸） | 4 件 TIME 配比约束（如 `tLvlTimeout > tDischMin`、`tDeodorTo > tNeutralTo > …`）**仅头注声明，无运行时组态闸**；错配时表现为超时码抢先于完成信号（`0401` 抢占 `0404` 类），现场难归因 | 段 1 增「TIME 配比闸」：违反即置专用配置码 + 进故障相（默认值组合经推演全部合规，正常组态零行为变更） |
| m10 | FgdInlet L78,82,86→L101｜So2Removal L66→L87｜AbsorberPhTrim L79,83→L116｜IceStorageSoc L78,82→L101｜OvenPush L69→L90｜MistElim L80→L91｜FgdOutlet L79,83,87→L102 | MINOR | ⑪族级口径 | 信息级「钳位/降级」码写入语义为「**故障码**，0 = 无故障」的 `uErrorId` 出口，同时 `bValid := TRUE` → 出口名实分裂（历史 Table3D/Affine 同型）；另 `FC_DL_So2RemovalEffCalc` L64-67 把**负出口浓度钳 0** → 效率虚报 100 % 且 bValid TRUE（环保口径方向不利，应拒算或置 bValid FALSE） | 族级统一：`uErrorId` 拆 `uInfoId`/`uErrorId` 双出口，或口径改为「信息级码不改 bValid」并写入头注；So2Removal 负浓度改拒算 |
| m11 | LimestoneFeed L73｜SulfiteOx L64（对照 CokeBulk L68-71 已做 `LIMIT(0, w, 30)` 上界钳） | MINOR | ①族级 | 只做下界闸不做上界闸：纯度 150 % → 给料量静默偏小 33 %；O2=100 vol%（物理上限 21 %）→ 溢出域被 EXP 钳位吞掉不报 | 补上界域闸（纯度 ≤100、O2 ≤25）置信息码并钳位（对齐 CokeBulkDensity 写法） |
| m12 | FC_DL_HexaneResidualChk.st:40-42,57-58 | MINOR | ③⑩ | 出口仅 `fUpperTrip/fLowerTrip/uErrorId`，**无 bValid**；闸断时返回 `bState` 陈值 + 阈值回放 0.0，调用方只能靠 `uErrorId` 区分「测量无效」与「阈值=0」（S4 §MAJOR 复核的 MINOR 延续，本席复核同意） | 增 `bValid : BOOL` 出口（新增引脚下游零改动，属兼容增补），故障期 `bValid := FALSE`；头注声明「故障期阈值出口无效」 |

**合计：MAJOR 4 类（5 件）｜ MINOR 12 条（件级 6 条 + 族级 6 条）｜ BLOCK 0（新增）**

---

## 五、系统性发现（≥3 件同型，按人格 §三.6 报总监）

**系统 A：码位派号 CLASH（4 件 / 12 码）** —— 见 M3。根因：R99 断轮抢回时 4 件 FB 在同一时间窗内各自按「下一可用号」自派 03xx~06xx 子带，未做全库码位实扫。库内已有「码位总账」写法先例（`FC_DL_RatioToPwrDb` L30、`FC_DL_TimeRatioCalc` L28 均逐码登记「用/预留」），本轮 4 件均**无码位总账行**。
→ **建议 S0 写入红线**：① 派单必须先跑全库码位实扫（含已入库件头注「码位总账」行），同码异义即 CLASH 拦截、不进 S4；② `0001_` 段信息级/故障级子带改为**不按数字段切分、按语义族切分**（现行「信息 04xx / 故障 03xx」在全库实测不成立：03xx 段内 INFO 444 处 / FAULT 201 处，04xx 段内 INFO 479 / FAULT 8，规则与库实况已脱节）；③ 新增件禁自派 03xx 以上号段，统一由收口阶段派号。

**系统 B：`0001_0001~0004` 四码族级共用但含义漂移** —— `0001_0001`（非有限输入）在 67 件中语义一致 ✓；但 `0001_0002` 在不同 FC 中分别为「水分含量无效」「导热系数无效」「限值无效」「面积/密度无效」等，`0001_0003` 兼「负值钳位 / 越域钳位 / 超限告警 / 拒算」四义。HMI 无法按码位唯一解码。
→ **建议 S0 裁决**：把 `0001_0001~0004` 定为**固定语义的通用段**（1 非有限 / 2 域闸拒算 / 3 钳位降级 / 4 结果兜底），专属诊断码另开族段；本轮 13 件 FC 的该 4 码语义已基本对齐，无需返工，只需在 MANUAL 中固化。

**系统 C：`VAR_OUTPUT` 带初值即被跳过赋值检查（工具盲区，S4 已报 B2）** —— 本席从出口侧独立取证：4 件 FB 的 `ePhase` 赋值行为空（`_s5_exitmap_r100.json`），与 S4 的 B2 结论互证。本轮**新增一条**：`dl_gate.py` 的 `OUT_NO_ASSIGN` 修复后，还须同时断言「出口量标识符不得以 `_` 开头」，否则同类错位仍可由 `_eState` 与 `eState` 并存而双绿通过。

**系统 D：既存库级问题（非本轮引入，报 S0 备案）** —— 全库存在 **11 组重名 `TYPE E_DL_*` 定义**（如 `E_DL_TransferState` 同时定义于 `FB_DL_BumplessTransfer` 与 `FB_DL_BatchTransferSeq`；`E_DL_TempUnit` 定义于 `FC_DL_TempUnitConvert` 与 `FB_DL_ChamberTempUnitBank`），违反实战规则 11③「全库唯一属主」。本轮 4 件 FB 的 4 个枚举属主唯一 ✓，未加重该问题，但既存 11 组需单开返修轮。

---

## 六、一句话结论 + 需 S0 裁决项

**一句话结论：R100 44 件三道去重全部干净（名称 0 / 签名 0 / 语义 0 拒收，仅 FgdInlet-Outlet 一例同签名按有效族放行并挂存疑），S4 判死的 4 件 `_ePhase` 已覆盖去重、无重名风险（修完即可入库）；深查 17 件、回代 14 件后新增 5 件 MAJOR —— 其中 2 件是 L2 双绿仍逃逸的 L4 缺陷（Fgd Hold 相 eWait 单出口 + 设定值漏闸）、1 类是 4 件 FB 共 13 码的码位 CLASH（级别与在库件相反，HMI 会张冠李戴）、1 件是头注算例差 10×（实现正确），另有 12 条 MINOR（6 条族级口径 + 6 条件级），故本席**对 4 件 FB 与 FC_DL_OilFfaNeutralizationCalc 不予 PASS 授权**，其余 40 件（含 S4 的 PASS 40 件中经本席深查/回代的 13 件）在修完 M 级项后具备入库条件。**

### 需 S0 裁决项（本席不做结论）

1. **M1 分级争议**：S4 判 `R19_NF_UNGUARDED`（fLvlFillDoneM/fLvlLowM）「部分误报、不阻断」，本席按 R151（参与判据的入参必须在组态域闸内）+「同批 43/44 件实测全入闸」判 **MAJOR**。请 S0 定调：若采 S4 口径，本席愿降为 MINOR，但须同步接受「设定值可豁免非有限闸」这一族级口径回转（影响后续所有件的 R19 判定）。
2. **M3 派号权**：13 个冲突码由谁让号 —— 本轮 4 件让（迁到未占用子带），还是在库 5 件让？本席建议本轮 4 件让（在库件已有多件依赖其码位语义被下游引用）。
3. **系统 B 裁口**：`0001_0001~0004` 是否固化为固定语义通用段（影响全库 1000+ 件的码表）。
4. **存疑放行 4 项**（§1.3）：FgdInlet/Outlet 是否合并为带测点参数的单件；IceBinFullChk 安全侧方向（不判满 vs 判满）；nCycleCnt/nBatchCnt 撤使能清零是否保留；39 件全 REAL 桶的签名道是否需要补第二维指纹才能真正生效。
5. **m12 兼容增补**：`FC_DL_HexaneResidualChk` 增 `bValid` 出口属接口新增（本席判兼容），若 S0 认定破坏接口冻结，则降为「头注声明故障期出口无效」即可。
6. **挂账（超出本轮扫查集，未深查）**：`FC_DL_GypsumQualityIndexCalc` 的 r19 三条 `R4_DIV_UNGUARDED`（L129-131 除 `fMoistNorm/fPurityNorm/fClNorm`）本席未在本轮扫查集内，按机检留档挂 R101 首查（该件 S4 已手工回代 PASS，除零闸结论与机检相反，需 R101 定谳）。
