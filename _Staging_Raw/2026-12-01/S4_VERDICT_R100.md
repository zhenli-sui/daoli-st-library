# S4 裁决 R100

- 裁决人：S4 编译闸门官（道莅工业代码库工厂 v2.0.0 七席之一）
- 批次：R100（R99 断轮抢回批次），44 件
- 裁决时间：2026-12-01
- 口径：**L1 + L2 双绿方计 PASS**；未过 L2 不计 PASS；桩替代单列未验证；豁免仅限编译器自身不支持的合法 IEC 语法
- 环境：RuSTy 1.0.8（`C:\Library\_tools\rusty\plc.exe`），`l2_check.py` **串行 jobs=1**，全程 `--no-cache`
- 声明：本裁决书只出结论与证据行号，**未修改任何 .st 业务代码**（改码属 S6）。修法验证在隔离副本 `C:\tmp_s4_fixprobe\` 内进行。

## 汇总

**PASS 40 / FAIL 4 / EXEMPT 0 / 未验证 0** ｜ **L1 40/44** ｜ **L2 40/44**

| 层 | 结果 | 说明 |
|---|---|---|
| L1（dl_gate.py 静态门） | **40/44 PASS，4 BLOCK** | 4 件均为 `F_DECL_MISSING 标识符 _ePhase 未声明` |
| L2（RuSTy 真编译，jobs=1，--no-cache） | **40/44 PASS，4 FAIL** | 4 件均为 `E048 Could not resolve reference to _ePhase` |
| L3（数值回代） | **0/44 有正式结论** | `dl_gate.py --numeric` **本机不存在**（argparse unrecognized），且 44 件全无 `_TESTS` 向量 → 见 §L3 |
| 未验证（桩替代） | 0 | 本轮 44 件均非 `I_DL_*` 目标，无桩替代；`l2_R100_S4RECHECK.json` 记 `unverified=0 / iface_excluded=[] / jobs=1` |
| 负向对照 | **5/5 全命中** | 见 §负向对照；另闸自检 `--selftest` = PASS |

> 分层口径声明：**40 件 PASS 的含义是「L1 + L2 双绿」，不含 L3**。本席不宣称这 40 件已过 L3，只说 L3 未覆盖。

### 复现命令（每个数字可复现，工作目录 `C:\Library`）

```bash
# L2 全量（串行 jobs=1，禁缓存）
PATHS=$(python -c "import json,io;d=json.load(io.open(r'_Staging_Raw/2026-12-01/S4_EVIDENCE_R100.json',encoding='utf-8'));print(' '.join(x['path'] for x in d))")
python _tools/l2_check.py $PATHS --no-cache --out _Staging_Raw/2026-12-01/l2_R100_S4RECHECK.json
# → 接口预筛: 可用 22 / 排除 0 | 并行 1 进程 | 缓存 重建 → PASS=40 FAIL=4 TOTAL=44

# L1 全量（逐件）
python _tools/dl_gate.py --file DL_Process/FB_DL_FgdAbsorberLevelSeq.st   # 本席已逐件跑完 44 件
# → 40 PASS / 4 BLOCK（明细见 _Staging_Raw/2026-12-01/_s4_l1_recheck.json）

# L1 闸自检回归
python _tools/dl_gate.py --selftest        # → SELFTEST PASS
```

## 逐件表

| # | 文件 | 库 | L1 | L2 | L3 | 综合 | 错误码 | 一句话定性 | 建议动作 |
|---|---|---|---|---|---|---|---|---|---|
| 1 | FC_DL_LimestoneDissolutionCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 2 | FC_DL_So2RemovalEffCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 3 | FC_DL_CaSulfurMolarRatioCalc | Process | PASS | PASS | 未验证(手工回代 PASS) | PASS | — | 量纲 kmol/h、Ca/S=1.0667 与头注算例一致 | 入库 |
| 4 | FC_DL_GypsumQualityIndexCalc | Process | PASS | PASS | 未验证(手工回代 PASS) | PASS | — | 指数 0..100 量级正确；归一基准/权重和均有除零闸 | 入库 |
| 5 | FC_DL_AbsorberPhTrimCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 6 | FC_DL_MistEliminatorDpCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 7 | FC_DL_OxidationAirRatioCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 8 | FC_DL_SulfiteOxidationRateCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 9 | FC_DL_FgdWasteWaterBalanceCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 10 | **FB_DL_FgdAbsorberLevelSeq** | Process | **BLOCK** | **FAIL** | 未验证 | **FAIL** | E048 ×20 | 声明 `ePhase`，函数体全用 `_ePhase` | **派 S6** |
| 11 | FC_DL_FgdInletSo2LoadCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 12 | FC_DL_FgdOutletSo2LoadCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 13 | FC_DL_FgdRemovalMarginCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 14 | FC_DL_LimestoneFeedRateCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 15 | FC_DL_CokeOvenHeatBalanceCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 16 | FC_DL_CokingTimeEstimateCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 17 | FC_DL_OvenPushForceCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 18 | FC_DL_CdqHeatRecoveryCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 19 | FC_DL_CokeBulkDensityCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 20 | FC_DL_CokeOvenDoorLossCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 21 | FC_DL_CokeReactivityCriCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 22 | FC_DL_CoalBlendMoistureCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 23 | FC_DL_ByproductGasYieldCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 24 | **FB_DL_CokeOvenPushSeq** | Process | **BLOCK** | **FAIL** | 未验证 | **FAIL** | E048 ×21 | 同根因（声明 L60 `ePhase` / 用 L84 `_ePhase`） | **派 S6** |
| 25 | FC_DL_OilSeedExtractionYieldCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 26 | FC_DL_HexaneResidualChk | Process | PASS | PASS | 未验证 | **PASS** | — | r19 报 MAJOR 经复核为**误报**（见 §MAJOR） | 入库（附 1 条 MINOR 加固） |
| 27 | FC_DL_DegumPhosAcidDoseCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 28 | FC_DL_BleachingEarthDoseCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 29 | FC_DL_DeodorizerSteamCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 30 | FC_DL_OilFfaNeutralizationCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 31 | FC_DL_WinterizationTempCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 32 | FC_DL_OilRefiningLossCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 33 | FC_DL_ExpellerPressPowerCalc | Process | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 34 | **FB_DL_OilRefineryBatchSeq** | Process | **BLOCK** | **FAIL** | 未验证 | **FAIL** | E048 ×24 | 同根因（声明 L69 `ePhase` / 用 L95 `_ePhase`） | **派 S6** |
| 35 | FC_DL_FlakeIceCapacityCalc | Device | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 36 | FC_DL_IceHarvestTimeCalc | Device | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 37 | FC_DL_IceStorageSocCalc | Device | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 38 | FC_DL_IceWaterFilmThkCalc | Device | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 39 | FC_DL_IceHopperLevelCalc | Device | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 40 | FC_DL_IceMeltLossCalc | Device | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 41 | FC_DL_IceSheetGrowthCalc | Device | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 42 | FC_DL_IceEvapSurfTempCalc | Device | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 43 | FC_DL_IceBinFullChk | Device | PASS | PASS | 未验证 | PASS | — | 双绿，无红线 | 入库 |
| 44 | **FB_DL_IceHarvestSeq** | Device | **BLOCK** | **FAIL** | 未验证 | **FAIL** | E048 ×21 | 同根因（声明 L66 `ePhase` / 用 L91 `_ePhase`） | **派 S6** |

## FAIL 明细（逐件）

根因**独立确认**（三条互不依赖的证据链，非照抄主控判断）：

- **链 1（L2 首错原文）**：RuSTy 直接指向函数体首个 `_ePhase` 引用位置，且 `_ePhase` 全库无任何声明。
- **链 2（L1 F 检）**：`dl_gate.py` 独立报 `F_DECL_MISSING 标识符 _ePhase 未声明`，与 L2 完全同集合。
- **链 3（出口赋值盲区扫描）**：这 4 件的 `VAR_OUTPUT` `ePhase` 声明**带初值**（`:= e*Idle`）却**在函数体从未被赋值**——即设计上的相角出口被人写成了内部量 `_ePhase`。全 44 件扫描仅这 4 件命中，无一例外。

| 文件 | 错误码 | 首错原文 | 根因判断 | 建议动作 |
|---|---|---|---|---|
| DL_Process/FB_DL_FgdAbsorberLevelSeq.st | E048（×20）<br>L1: F_DECL_MISSING | `...\FB_DL_FgdAbsorberLevelSeq.st:86:20: error[E048]: Could not resolve reference to _ePhase` | **声明名与函数体引用名不一致**：`VAR_OUTPUT` L60 声明 `ePhase : E_DL_FgdLvlPhase := eFgdLvlIdle;`，函数体 L86/87/104/105/111/114/115/120…L197 全部引用 `_ePhase`（带下划线前缀）；`_ePhase` 在 VAR/VAR_OUTPUT/VAR_INPUT 均无声明。典型「内部量 `_` 前缀惯例」被误用到出口量上 | 派 S6：函数体 `_ePhase`→`ePhase` 共 **20 处**（已隔离验证 → L1 PASS + L2 rc=0） |
| DL_Process/FB_DL_CokeOvenPushSeq.st | E048（×21）<br>L1: F_DECL_MISSING | `...\FB_DL_CokeOvenPushSeq.st:84:18: error[E048]: Could not resolve reference to _ePhase` | 同上：L60 声明 `ePhase : E_DL_CokeSeqPhase := eCokeSeqIdle;`，L84 起函数体全用 `_ePhase` | 派 S6：**21 处**替换，同法已验证 |
| DL_Process/FB_DL_OilRefineryBatchSeq.st | E048（×24）<br>L1: F_DECL_MISSING | `...\FB_DL_OilRefineryBatchSeq.st:95:21: error[E048]: Could not resolve reference to _ePhase` | 同上：L69 声明 `ePhase : E_DL_OilSeqPhase := eOilSeqIdle;`，L95 起函数体全用 `_ePhase` | 派 S6：**24 处**替换，同法已验证 |
| DL_Device/FB_DL_IceHarvestSeq.st | E048（×21）<br>L1: F_DECL_MISSING | `...\FB_DL_IceHarvestSeq.st:91:21: error[E048]: Could not resolve reference to _ePhase` | 同上：L66 声明 `ePhase : E_DL_IceSeqPhase := eIceSeqIdle;`，L91 起函数体全用 `_ePhase` | 派 S6：**21 处**替换，同法已验证 |

### 给 S6 的最小修法（已预验证，可一次闭环）

替换规则：只改这 4 件的函数体标识符 `_ePhase` → `ePhase`（`VAR_OUTPUT` 出口量按库约定不加下划线前缀；`CASE`/定时器/复位段一并生效），**不动任何其他行**。替换计数需与下表一致，否则说明命中范围异常，须停手回报：

| 文件 | 应替换处数 |
|---|---|
| FB_DL_FgdAbsorberLevelSeq.st | 20 |
| FB_DL_CokeOvenPushSeq.st | 21 |
| FB_DL_OilRefineryBatchSeq.st | 24 |
| FB_DL_IceHarvestSeq.st | 21 |

预验证结果（隔离副本 `C:\tmp_s4_fixprobe\`，原件零改动）：4 件全部 **L1 PASS（clean）+ RuSTy rc=0 零错误**；`r19_gate` 4 件中 3 件转 PASS，仅 FgdAbsorberLevelSeq 仍留 2 条 `R19_NF_UNGUARDED`（见 §MAJOR 复核结论 → 该件请在同一次修复中补设定值合法性校验，避免 R101 再开一轮）。

**复裁要求**：S6 修完回本席复裁，必须 `python _tools/l2_check.py <4 件相对路径> --no-cache` 串行重跑；缓存命中的 PASS 不作为修复验证依据。

## EXEMPT 明细

**无。**

本轮 0 件豁免。说明：本轮无任何「编译器自身不支持的合法 IEC 语法」诉求——`INTERFACE` 内 `PROPERTY/METHOD` 缺口（E006/E007）本轮无相关目标件；4 件 FAIL 是**符号名拼写不一致**，属真缺陷，不具豁免资格。

## MAJOR 复核结论（2 件）

机检源 = `r19_gate.py`（出口闸确定性预筛，非 L1、非编译）。本席按「待确认候选」逐件审阅源码，结论：**2 件均判误报**，其中 1 件附带 1 条不阻断的加固项。

| 文件 | 机检行号+码 | 真缺陷/误报 | 依据 |
|---|---|---|---|
| DL_Process/FC_DL_HexaneResidualChk.st | L39 `R19_EXIT_FROZEN`：「有非有限闸但故障分支未改写实值出口、且闸前无安全预置（NaN/Inf 会直穿）：fUpperTrip, fLowerTrip」 | **误报**（工具判据缺陷） | ① 闸前**确有**安全预置：L57 `fUpperTrip := 0.0;`、L58 `fLowerTrip := 0.0;`，位于 L64-66 非有限闸之前，属官方正范式「段1 预置→段2 故障早退 RETURN」。② 故障分支 L68-71 置 `uErrorId := 16#0001_0001` 后 `RETURN`，出口已冻结在安全缺省 0.0，NaN 不可能穿透（三个 REAL 入参 L64-66 已做正写双判）。③ **工具根因已定位**：`r19_gate.py` 的 `first_guard_pos` 只认反写 `(x<>x)` / `NOT xFin*`，本件用正写 `(x = x) AND ((x-x) = 0.0)` → `first_guard_pos = None` → `pre_initialised()` 恒 `False` → 误判「闸前无预置」。实测取证：`first_guard_pos = None`，而工具自身 `guarded` 集合**已**认出正写（故未报 M1 `R19_NF_UNGUARDED`）——同一文件内两套判据自相矛盾。工具注释（r19_gate.py L223-226）自己写明「两种等价写法必须都认」，但该修正只落到 `guarded`，没落到 `first_guard_pos`/`fault_bodies` |
| DL_Process/FB_DL_FgdAbsorberLevelSeq.st | L51 `R19_NF_UNGUARDED` `fLvlFillDoneM`、L52 `R19_NF_UNGUARDED` `fLvlLowM` | **部分误报**（口径过严：设定值≠测量值）；余 1 条真实加固点 | ① 二者是 `VAR_INPUT` **带安全缺省设定值**（L52 `3.5 m`、L53 `2.0 m`），不是测量量；测量量 `fLevelM` 已在 L83 双判并被 `bLvlFin` 全程 AND 闸入。② 与设定值的两处比较均在 `bLvlFin` 闸内（L133、L155），NaN 传入只有一种结局：条件恒 FALSE → `tonLvlTo.Q`（30 min）/`tonPumpFb.Q`（10 s）→ 进 `eFgdLvlFault` → 双出口（`bCmdFeedValve`/`bCmdPump`）关断，**安全侧**，无 NaN 进入任何 `REAL` 出口或执行器。③ 真实加固点（不阻断）：若调用方传 `fLvlLowM = +Inf`，L155 `fLevelM <= fLvlLowM` 恒 TRUE → 排浆相提前判完成（工艺残浆，非安全侧）。建议 S6 在段 1 补 `fLvlLowM < fLvlFillDoneM` 且两者 `MIN/MAX` 钳位的配置合法性校验，同次一并改 |

**对本裁决的影响**：`FC_DL_HexaneResidualChk` 因 MAJOR 系误报，**综合判 PASS，可入库**；附 S6 一条 MINOR 级（非阻断）加固：`fUpperTrip/fLowerTrip` 故障期回放 0.0 与「阈值=0」语义易混，建议故障分支显式回放 0.0 同时保持 `uErrorId≠0` 已足——如需更强表意可在头注声明「故障期阈值出口无效」。`FB_DL_FgdAbsorberLevelSeq` 无论 MAJOR 真伪均为 FAIL（E048），加固项已并入其 S6 工单。

## 负向对照（闸健康度）

**命中率 5/5（100%）**，全部判 BLOCK，说明 L1 闸未失效：

| # | 投毒样本 | 注入缺陷 | L1 命中 |
|---|---|---|---|
| 1 | neg1_missing_end_method.st | `METHOD` 无 `END_METHOD` | BLOCK `L10 SYN_CROSS_END`（END_FUNCTION_BLOCK 与 METHOD(L8) 交叉） |
| 2 | neg2_undeclared_symbol.st | 引用未声明 `_bUndeclared` | BLOCK `L8 F_DECL_MISSING` |
| 3 | neg3_missing_end_if.st | `IF..THEN` 无 `END_IF` | BLOCK `L10 SYN_CROSS_END`（与 IF(L8) 交叉） |
| 4 | neg4_missing_end_var.st | 两个 VAR 段仅一个 `END_VAR` | BLOCK `L8 SYN_STRAY_END` + `L1 SYN_UNCLOSED` |
| 5 | neg5_single_token_pollution.st | `END_FUNCTION_BLOCK` → `END_FUNCTON_BLOCK`（单 token 污染） | BLOCK `L1 SYN_UNCLOSED FUNCTION_BLOCK` |

样本位于 `C:\tmp_gate_neg\`（库外，未污染 `DL_*`）；另有 L2 侧正向真缺陷命中 4/4（4 件 E048 全部由真编译器捕获，非文本机检冒充）。`dl_gate.py --selftest` = **PASS**（10 反例 + 10 正例全过）。

## 系统性发现

### A. `E048 _ePhase` × 4 件 → 单一根因，单点修法（同码 ≥3 件，按规则单列）

- **根因**：S3 在写「相角出口」时混用了两套命名——`VAR_OUTPUT` 按出口规范写 `ePhase`，函数体按内部量惯例写 `_ePhase`。4 件结构完全同构（连 `ton*` 刷新段、复位段、CASE 段、ELSE 兜底段的行序都一致），属**同一模板/同一生成路径的批量缺陷**，不是 4 个独立错误。
- **为何能同时逃过两道闸又同时被两道闸抓住**：`dl_gate.py` 的 F 检（R244 声明完整性）是唯一硬拦点，L2 的 E048 是唯一硬拦点——两者本轮**互相印证、结果同集合**，可作为「双闸口径一致」的正向证据。但主控交付的 `gate` 列（来自 `r19_gate.py`）不含声明交叉核对，把其中 3 件标成 `PASS`，造成「只有 1 件出问题」的错觉。
- **批量化修法**：4 件同一替换规则（`\b_ePhase\b` → `ePhase`），共 **86 处**（20+21+24+21），已隔离预验证 L1+L2 全绿。
- **预防**：建议 S3 模板层加一条「出口量不得以 `_` 开头」的生成期断言；`dl_gate.py` 的 `OUT_NO_ASSIGN` 需修盲区（下条 B2），该盲区恰好让这 4 件在 L1 只剩一条证据而非两条。

### B. 工具链缺陷 4 项（本席维护职责，R101 前必修，均不阻断本轮裁决）

| # | 工具 | 缺陷 | 证据 | 修法 |
|---|---|---|---|---|
| B1 | 主控交付口径 | 证据包 `gate` 列取自 `r19_gate.py`，**不是 L1**，却当作 L1 结论交付 | 3 件（CokeOvenPushSeq / OilRefineryBatchSeq / IceHarvestSeq）标 `PASS`，本席跑 `dl_gate.py` 全 4 件 BLOCK | 交付模板把 `l1` / `r19` / `l2` 拆成三列，禁一列多名 |
| B2 | `dl_gate.py` | `OUT_NO_ASSIGN` 盲区：`VAR_OUTPUT` 若声明带初值（`:= x`）即被加入 `inited` 而直接跳过赋值检查 | 4 件 `ePhase := e*Idle` 从未在函数体赋值却零报；补扫（带初值且全文件无赋值）精确命中且仅命中这 4 件 | 赋值检查与 `inited` 解耦：初值不等于赋值 |
| B3 | `dl_gate.py` | `F_DECL_MISSING` 行号漂移：`body = re.sub(r"\(\*.*?\*\)","",src)` 删掉注释内换行，行号整体上移 | 报 L53/52/56/54，实际首个引用行 L86/84/95/91（差 33~41 行＝头部注释行数） | 改用已有 `strip_comments_keep_lines()` 构造 `body` |
| B4 | `r19_gate.py` | 正写/反写判据不对称：`guarded` 认正写，`first_guard_pos`/`fault_bodies` 只认反写 → 正写闸一律误判「闸前无预置」 | HexaneResidualChk 实测 `first_guard_pos = None`（正写 L64-66），同文件 M1 却正确认出正写 | 把 `(x = x)` / `(x-x) = 0` 纳入 `first_guard_pos` 与 `fault_bodies` 判定，与 M1 注释口径统一 |

### C. 「绝对路径陷阱」证伪 + 真实机制定位（重要，纠偏交付前提）

主控告知「绝对路径传入 `l2_check.py` 会静默 44/44 全 FAIL 且首错为空」的缺陷。本席实测**未能复现**：

- 相对路径 44 件 → 40 PASS / 4 FAIL
- **绝对路径（正斜杠 `C:/Library/...`）44 件 → 同样 40 PASS / 4 FAIL**（`l2_R100_ABS_probe.json`）
- 绝对路径（反斜杠 `C:\Library\...`）单件 → PASS

真实机制是**路径不可解析**，与「相对/绝对」无关：传入拼错的路径时 RuSTy 返回非零但**不产生任何 `E` 码**，于是 `first_error` 为空、被计为 FAIL。实测 `'C:LibraryDL_ProcessFC_DL_X.st'` → `FAIL LibraryDL_ProcessFC_DL_X.st`（首错空）——这正与「全 FAIL 且首错空」现象吻合（多半是 shell 吃掉了反斜杠）。

**修法建议**：`l2_check.py` 入口加路径护栏——`os.path.exists(target)` 为假时报 `rc=97 PATH_NOT_FOUND` 并单列，不计入 FAIL 分母；否则「路径错」会长期伪装成「代码全坏」。

### D. L3 完全无覆盖（本席如实上报，不冒充）

- `dl_gate.py --numeric` **在本机不存在**：`error: unrecognized arguments: --numeric`（本席人格文件与 `build_team_v2.py` 的文档都写了该参数，但 `dl_gate.py` 从未实现）。
- 44 件**全部无** `_TESTS\<Name>.json` 向量（`_TESTS` 目录只有 `README.md`）。
- 因此 L3 **0/44 有正式结论**，本席不签 L3。为不留空白，手工做了 2 件回代抽检（CaSulfurMolarRatioCalc：500/100.09 ÷ 300/64.06 = 1.0667，量纲 kg/h ÷ g/mol = kmol/h 自洽；GypsumQualityIndexCalc：8%/96%/150ppm → 100×(0.4×0.4667+0.4×1.0+0.2×0.25) = 63.7，0..100 量级正确，归一基准与权重和均有除零闸），2/2 通过——但这只是 **2/44 抽检，不能代表 L3 通过**。
- **派单**：R101 需 (a) 实现 `dl_gate.py --numeric`（或明确废弃该口径并改文档）；(b) 为含除法/系数的件补 `_TESTS` 向量。

## 一句话结论

**R100 44 件：40 件 L1+L2 双绿可入库（L3 全数未覆盖，本席不签 L3）、4 件因「声明 `ePhase` 而函数体全写 `_ePhase`」的同一命名错位被 L1 与 L2 双闸一致否决、不豁免，86 处替换的修法已在隔离副本预验证全绿，请派 S6 一次修净后回本席 `--no-cache` 复裁；另 2 件机检 MAJOR 经复核均为误报（1 件为 `r19_gate.py` 正写/反写判据不对称，1 件为设定值口径过严），「绝对路径导致全 FAIL」的交付前提本席实测证伪，真实机制是不可解析路径不设护栏，须在 R101 前修好 4 项工具缺陷。**
