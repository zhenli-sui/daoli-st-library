# S4 复裁 R100（修复件 5 件）

- 复裁席：S4 编译闸门官（道莅工业代码库工厂）
- 复裁时间：2026-12-01
- 工作目录：`C:\Library`（全部命令用**相对路径**，绝对路径会因 l2_check 路径解析失败静默 FAIL 且首错为空）
- 口径声明：**不采信 S6 自查结论**。本报告每个数字均可由文末《命令复现清单》重跑得到；S6 报告仅作「待核主张」逐条实测。
- 缓存口径：L2 全部 `--no-cache`，两次运行都打印「缓存 重建」（R18 满足，无缓存命中计入）。

## 逐件裁决表

| 文件 | L1 | L2 | r19 | 裁决 | 依据 |
|---|---|---|---|---|---|
| `DL_Process/FB_DL_FgdAbsorberLevelSeq.st` | PASS | PASS | PASS | **PASS** | L1 0 BLOCK/0 MAJOR；L2 rc=0（`--no-cache` 串行）；r19 0 报（原 2 条 `R19_NF_UNGUARDED` 确已清）。缺陷 A 映射在 L259 单点、件内 0 个 RETURN → 全路径成立；B 三只 REAL 入参（`fLevelM`/`fLvlFillDoneM`/`fLvlLowM`）全入非有限闸 + 配比闸；C `tonHoldTo` 增于 L104、IN 刷新 L123、Hold 两出口 L185/L187，R98 达标 |
| `DL_Process/FB_DL_CokeOvenPushSeq.st` | PASS | PASS | PASS | **PASS** | L1 0/0；L2 rc=0；r19 0 报。映射 L213 单点、0 个 RETURN、`ePhase` 体重零读零写（仅 1 处写）；撤使能/复位先写 `_ePhase` 再映射 |
| `DL_Process/FB_DL_OilRefineryBatchSeq.st` | PASS | PASS | PASS | **PASS** | L1 0/0；L2 rc=0；r19 0 报。映射 L248 单点、0 个 RETURN、六码 0501~0506 与头注逐条对应 |
| `DL_Device/FB_DL_IceHarvestSeq.st` | PASS | PASS | PASS | **PASS** | L1 0/0；L2 rc=0；r19 0 报。映射 L221 单点、0 个 RETURN、五码 0601~0605 与头注逐条对应 |
| `DL_Process/FC_DL_OilFfaNeutralizationCalc.st` | PASS | PASS | PASS | **PASS** | L1 0/0；L2 rc=0；r19 0 报。L3 代数回代见专节：头注算例 141.8 与实现实算 141.8440 一致。遗留 MINOR：头注公式行漏 `FFA%/100`（不阻断）；**修订历史缺 R100 留痕**（不阻断，记账） |

> 版本头 vs registry：5 件均**尚未入库**（`INDEX_REGISTRY.json` 无对应 name），故 `VER_MISMATCH` / `SEG_DUP` 两条 L1 项按工具逻辑不适用（`dl_gate.py:343/349` 以 name 命中 registry 为前置），码段冲突改由本席正文实扫补位，见《码段 CLASH 复核》。

## 缺陷 A 修法专项评估

**结论先行：修法可接受**（4 件同构，逐件实测同结论）。

### 子问题 ① 映射是否在所有路径成立 / 有无陈旧值出口（R22/R19 出口闸）

| 件 | `ePhase := _ePhase;` | 件内 `RETURN` 数 | 映射后是否还有可执行语句 | 是否被 IF 包裹 |
|---|---|---|---|---|
| Fgd | L259（末条，L261 为 `END_FUNCTION_BLOCK`） | 0 | 否 | 否 |
| Coke | L213（末条，L215） | 0 | 否 | 否 |
| Oil | L248（末条，L250） | 0 | 否 | 否 |
| Ice | L221（末条，L223） | 0 | 否 | 否 |

逐路径核对：

- **故障分支**：四件的故障迁移一律先写内部量（`_ePhase := e*Fault`），映射在其后，故**同拍**出口即为 `*Fault`，不存在「相已故障、出口仍报上相」的陈旧窗口。Fgd 段 7 两个兜底块（L235/L243）与段 6 CASE 内四个故障出口同结论。
- **早退 RETURN**：4 件 `grep -c RETURN` = 0，无早退路径，谈不上跳过。
- **撤使能**：四件均在段 4 先写 `_ePhase := Idle`（故障相除外，需复位沿解锁——安全侧正确），映射在后 → 同拍出口 Idle。
- **复位沿**：段 3 先写 Idle 并清 `_uFaultCode`，段 7/8 回放 `uErrorId := _uFaultCode` = 0，映射在后 → 出口相与码同拍一致。
- **调用方不调用 FB 的扫描**：出口保持上拍值——这与「出口即状态量」的直接方案完全同构，非本次修法引入的回归。

**前瞻风险（不构成本轮 FAIL，但必须记账）**：本库主导安全范式是「段 1 出口预置安全缺省 → 段 2/3 故障早退 RETURN」（`r19_gate.py:289-297` 注释明文承认此范式）。第三种方案把映射放**末尾**，一旦将来有人在件内引入 `RETURN`，映射行必被跳过 → `ePhase` 冻结在上拍相、而执行机构已关，落成「出口量与执行态不一致」缺陷，且比原缺陷更隐蔽（两变量都在声明区、都有 R21 初值，静态看毫无异样）。现行机检对此**零覆盖**（详见系统性发现 3）。建议下轮给 `r19_gate.py` 增机检：`件内存在 RETURN 且映射语句位置晚于首个 RETURN → BLOCK`，并纳入 `--selftest` 回归。

### 子问题 ② `ePhase` 作为出口量是否有 R21 安全侧初值

有，且双值一致：

| 件 | `ePhase` 声明（VAR_OUTPUT） | `_ePhase` 声明（VAR） |
|---|---|---|
| Fgd | L87 `: E_DL_FgdLvlPhase := eFgdLvlIdle;` | L99 同初值 |
| Coke | L62 `: E_DL_CokeSeqPhase := eCokeSeqIdle;` | L75 同初值 |
| Oil | L71 `: E_DL_OilSeqPhase := eOilSeqIdle;` | L85 同初值 |
| Ice | L68 `: E_DL_IceSeqPhase := eIceSeqIdle;` | L81 同初值 |

上电首拍两值相等且为安全相（Idle），R21 成立。
**工具盲区记录**：`r19_gate.py` 的 M5（R21）只扫 `VAR` 区 `_` 前缀保持量（`r19_gate.py:220/338`），**VAR_OUTPUT 完全不进入 R21 检查集**。因此四件出口初值这一条是**本席人工核的**，机检通过不代表覆盖（工具报 PASS 属"未检查"而非"已通过"）。

### 子问题 ③ 「出口量禁 `_` 前缀」约定 + 先例核实（不采信，全部自测）

**约定本身核实为真**：全库 `DL_*/*.st` 中 `VAR_OUTPUT` 段内以 `_` 开头的声明 **0 处**（2161 件全扫）。四件修法未违反——出口名 `ePhase` 无前缀，被映射的 `_ePhase` 是 VAR 区内部量。

**S6 主张的 `_bDoneI→bDone` / `_uFaultCode→uErrorId` 先例：核实为真，且确为在库件**：

| 先例 | 在库证据（registry 在库） |
|---|---|
| `uErrorId := _uFaultCode` | `FB_DL_FoulingResistanceEstimator` L519（v1.0.0）、`FB_DL_PassiveHomingMonitor` L427（v1.0.1）、`FB_DL_CapperTorqueTrend` L575（v1.0.1）、`FB_DL_ChamberSeasoningTrack` L385（v1.0.0）、`FB_DL_EscHeLeakCheck` L525（v1.0.1）、`FB_DL_ReactorJacketDeltaT` L440（v1.0.0） |
| `bDone := _bDoneI` | `DL_Base/FB_DL_BitArrayMultiSegMove` L186（v1.0.0） |

**S6 未提及、但对本修法更贴切的先例（本席补测）**：`ePhase := _ePhase;` 这一**枚举相量单点映射**在库内已有 **10 件在库件**在用，10/10 均可查 registry：

`FB_DL_LossInWeightFeeder` L252 ｜ `FB_DL_MsaGrrStudySeq` L222 ｜ `FB_DL_SortDiverterSeq` L201 ｜ `FB_DL_UvDoseCtrl` L210 ｜ `FB_DL_EStopDualChannel` L178 ｜ `FB_DL_SignalSeqGuard` L214 ｜ `FB_DL_BilletShearGaugeSeq` L206 ｜ `FB_DL_BushingDrawStartSeq` L206 ｜ `FB_DL_CipCaneJuiceLineSeq` L234 ｜ `FB_DL_CondensateDrainSeq` L174`

→ 结论：第三种方案不是新发明，是库内成熟范式的延续；先例核实成立（非循环论证：上述 10 件与本轮 5 件无交集，且均已在库）。

## 头注量级复算（L3 代数值回代）

源码算式（`FC_DL_OilFfaNeutralizationCalc.st` L74-88）：

```
fFfaLoc      := fFfaPct  / 100.0;
fNaohLoc     := fNaohPct / 100.0;
fPureNaohKgH := fOilLoc * fFfaLoc * (DL_M_NAOH / DL_M_OLEIC);   // 40.0 / 282.0
结果         := fPureNaohKgH / fNaohLoc;
```

即：`NaOH[kg/h] = Oil[kg/h] × (FFA%/100) × (40/282) / (NaOH%/100)`

逐步回代（Oil=10000 kg/h, FFA=2.0 wt%, NaOH=20 wt%）：

| 步 | 计算 | 结果 |
|---|---|---|
| 摩尔质量比 | 40 / 282 | 0.1418439716（头注 L11 写 ≈0.1418 ✓） |
| FFA 分数 | 2.0 / 100 | 0.02 |
| 纯 NaOH | 10000 × 0.02 × 0.1418439716 | 28.368794 kg/h |
| 碱液总量 | 28.368794 / (20/100) = /0.2 | **141.8440 kg/h** |

**结论：头注 141.8 kg/h 与实现一致（1 位小数舍入），L3 通过。** S5 报的 14.18 与正确值差 10.00 倍；另注：14.1844 恰等于把算例取 Oil=1000/FFA=1.0%/NaOH=10% 的结果，说明旧头注更像是**另一组算例**的数而非本算例十进制错位——无论成因，现头注与本算例实算相符。

**残余 MINOR（不阻断，建议下轮合并）**：头注 L8 公式行 `油量 × FFA% × (M_NaOH/M_OA) / (碱液浓度%/100)` 只把碱液浓度除了 100，**没把 FFA% 也除 100**；按字面代入 FFA%=2.0 得 14184.4 kg/h（大 100 倍）。算例行 L14 写的是 0.02 口径、正确。建议公式行改为 `油量 × (FFA%/100) × (M_NaOH/M_OA) / (碱液浓度%/100)`。此项与 S6 自陈「未处理项 7：公式行一字未动」一致。

## 码段 CLASH 复核（本轮不修，不据此判 FAIL；点名新增发现）

**正文实扫**（剥掉注释后逐 4 位码计数，排除 `16#0000_0000` 无故障哨兵）：5 件共 26 个非零码位，其中 **12 个与在库件冲突**——与派单口述的「12 个」独立吻合：

| 件 | 冲突码 | 在库占用件（正文赋值处） |
|---|---|---|
| Fgd | `0301` / `0302` | `FB_DL_ToggleButtonBank`（L102） / `FB_DL_MutexOwnerAudit`（L153） |
| Coke | `0402` / `0403` / `0404` / `0405` | `FB_DL_MutexOwnerAudit`+`FC_DL_TimeRatioCalc` / `FC_DL_TimeRatioCalc` / `FC_DL_RatioToPwrDb` / `FC_DL_RatioToPwrDb` |
| Oil | `0502` | `FB_DL_MutexOwnerAudit`（L186） |
| Ice | `0601` `0602` `0603` / `0604` `0605` | `FC_DL_SearchMinMaxDint`（L96/106/137/141） / `FC_DL_SearchMinMaxUdint`（L96/106/137） |

**新增码 04BF/04C0 干净**：全库正文实扫 0 引用；且 `16#0001_03xx` 正文实扫 **256/256 全满**（含头注引用），S6 的「03xx 无空槽故开新子带」派号理由**核实成立**（本席初以 registry `code_segment` 字段测得 217/256，改用正文实扫后才与 S6 一致——见下条口径差）。

**两条必须点名的新发现（交 S0）**：

1. **台账 vs 正文口径差**：registry 的 `code_segment` 把 `0303/0304` 记在 `FC_DL_LwordToLrealChk`、`0401` 记在 `FC_DL_DintMsToTod`，但这两件**正文里并不出现**该三码（仅存在于区间文字/元数据）。若 S0 按台账重排码位，会把三个真空槽误判为已占。另：`1412/2161` 件 `code_segment` 为空（**65% 无台账**）→ 任何「已满/有空槽」结论都必须以正文实扫为准，不能以 registry 字段为准。
2. **`16#0001_0001~0004` 是全库共用通用码带**（正文使用者：`0001` 68 件、`0002` 32 件、`0003` 43 件、`0004` 46 件，语义统一为「非有限输入 / 域无效 / 负值钳位 / 结果非有限」）。故 `FC_DL_OilFfaNeutralizationCalc` 的 4 个码**不算 CLASH**（勿误判）。副作用：本带内 `SEG_DUP` 类判据天然失效，且 `dl_gate.py:349` 的码段唯一性检查只比 `code_segment` 字段、对未入库件不生效——本轮码段冲突完全由本席补扫发现，非工具发现。

## 负向对照（5 投毒样本，链级命中 5/5）

投毒基底：`DL_Process/FB_DL_CokeOvenPushSeq.st` 副本，落于 `_Staging_Raw/2026-12-01/_negctl/`（该目录已被各闸的扫描排除逻辑跳过，不污染全库）。

| # | 投毒形态 | L1 dl_gate | L2 rusty | r19 |
|---|---|---|---|---|
| NEG1 | 缺 `END_METHOD`（插入无收尾 METHOD） | BLOCK `SYN_CROSS_END`（与 METHOD@L86 交叉） | FAIL `E006 Missing expected Token [KeywordEndMethod]` | BLOCK `STRUCT_UNCLOSED` METHOD=1/END_METHOD=0 |
| NEG2 | 未声明符号（`_bDoneI`→`_bDoneTypo`） | BLOCK `F_DECL_MISSING`（L134） | FAIL `E048 Could not resolve reference to _bDoneTypo` | 未命中（预期） |
| NEG3 | 缺 `END_IF` | BLOCK `SYN_CROSS_END`（与 IF@L97 交叉） | FAIL `E006 Missing expected Token [KeywordEndIf…]` | BLOCK `STRUCT_UNCLOSED` IF=11/END_IF=10 |
| NEG4 | 缺 `END_VAR` | BLOCK `SYN_STRAY_END` + 2×`SYN_UNCLOSED` | FAIL `E007 expected KeywordEndVar but found 'VAR_OUTPUT'` | BLOCK `STRUCT_UNCLOSED` VAR 4/END_VAR 3 |
| NEG5 | 单 token 污染（`CASE … OF`→`OFF`） | BLOCK `SYN_MISSING_OF`（L121） | FAIL `E007 expected KeywordOf but found OFF` | 未命中（预期） |

- **链级命中率 5/5**；L1 单独 5/5；L2 单独 5/5。
- r19 单独 3/5 属**覆盖面差**而非闸失效：符号解析（NEG2）与关键字必备（NEG5）不在 r19 判据集内（`--list-rules` 无对应项），其定位是「R19~R22 出口类确定性预筛」而非语法闸。**结论：闸链有效，本轮 5 件 PASS 非「闸失效放水」。**

## 系统性发现（同一错误码/同源缺陷 ≥3 件）

1. **同码 CLASH 12 处跨 4 件**（明细见上表），根因不在本轮修法，而在 R99 批次派号时未与在库件正文比对。修法建议：派号前跑正文实扫（含头注）而非查 registry 台账；S0 收口时按「正文 256/256 已满」重排。
2. **4 件同构修法同源 → 一条生成模板缺陷**（本席独立复核口径与 S6 一致，但结论由实测得出而非采信）：L1 的 F 检只做单向「引用→声明」核对（`dl_gate.py:286-293`），声明了却没被引用的量不报；`OUT_NO_ASSIGN`（L296-299）又被「声明带初值」短路（`if o in inited: continue`）。两个盲区叠加 → 同一生成路径批量产出 4 件同构缺陷且双闸同时放行。建议给 `dl_gate.py` 增两条判据并纳入 `--selftest` 回归集：① 声明↔引用**双向**集合核对；②「`VAR_OUTPUT` 带初值仍须在函数体出现赋值」。本轮不改判据（改判据须先跑回归，且不属复裁授权范围），列下轮工具维护。
3. **三条工具盲区（本轮全靠人工读，机检覆盖率为 0 的项）**：
   - **L3 工具不存在**：`dl_gate.py --numeric` **未实现**（实测 `error: unrecognized arguments: --numeric`；全 `_tools/*.py` 无此功能），本席跨席规范里写的 L3 自动代值是空头承诺 → 本轮 FC 的量级回代是**手算 + 脚本复算**完成的。
   - **R21 不覆盖出口量**：M5 只扫 VAR 区 `_` 前缀（`r19_gate.py:220`），`VAR_OUTPUT` 初值无人查。
   - **出口闸只认 REAL/LREAL**：`outs_real` 过滤使**枚举出口**（`ePhase`）完全不进 R19_EXIT_FROZEN/EXIT_MISS 检查（`r19_gate.py:218`）→ 本轮 4 件的核心出口（相）在机检里等于不存在。缺陷 A 从产生到放行，根因就是这条盲区。
4. **留痕缺口 1 件**：`FC_DL_OilFfaNeutralizationCalc.st` 头注 L14 已被改（`14.18 → 141.8`），但修订历史（L23-24）**无 R100 条目**，与其余 4 件 FB「2026-12-01 v1.0.0 R100 S6 定点修复」的写法不一致。属 MINOR（文档留痕、不改行为，允许入库），建议 S0 入库时补一行。

## 汇总

- **检 5 ／ PASS 5 ／ FAIL 0 ／ EXEMPT 0**
- 分层：**L1 5/5 ｜ L2 5/5 ｜ L3 1/1**（L3 分母=适用件：4 件 FB 代码内除法运算符实测 **0 处**，纯 BOOL/TIME 状态机，L3 不适用记 N/A，不计入分母）
- 负向对照命中率：**5/5**（L1 5/5、L2 5/5、r19 3/5 属覆盖面差，非闸失效）
- 系统性发现：同码冲突 12 处（4 件）｜ 同源生成缺陷 1 类（4 件）｜ 工具盲区 3 条 ｜ 留痕缺口 1 件
- 派单去向：**无 FAIL 件派 S6**；5 件可交 S0 入库。入库前建议 S0 处理两件 MINOR 记账（FC 公式行 `FFA%/100`、FC 修订历史补行）与 12 处码段重排（本轮按派单明令不修）。

## 命令复现清单

```bash
# 工作目录 C:\Library，全部相对路径
# L1 逐件（逐件落独立 JSON，避免 dl_gate 默认路径互相覆盖）
python _tools/dl_gate.py --file DL_Process/FB_DL_FgdAbsorberLevelSeq.st --round R100 --json-out _Staging_Raw/2026-12-01/_l1_R100_FB_DL_FgdAbsorberLevelSeq.json
python _tools/dl_gate.py --file DL_Process/FB_DL_CokeOvenPushSeq.st        --round R100 --json-out _Staging_Raw/2026-12-01/_l1_R100_FB_DL_CokeOvenPushSeq.json
python _tools/dl_gate.py --file DL_Process/FB_DL_OilRefineryBatchSeq.st    --round R100 --json-out _Staging_Raw/2026-12-01/_l1_R100_FB_DL_OilRefineryBatchSeq.json
python _tools/dl_gate.py --file DL_Device/FB_DL_IceHarvestSeq.st           --round R100 --json-out _Staging_Raw/2026-12-01/_l1_R100_FB_DL_IceHarvestSeq.json
python _tools/dl_gate.py --file DL_Process/FC_DL_OilFfaNeutralizationCalc.st --round R100 --json-out _Staging_Raw/2026-12-01/_l1_R100_FC_DL_OilFfaNeutralizationCalc.json

# L2 真编译：--no-cache 串行（输出须含「缓存 重建」）
python _tools/l2_check.py DL_Process/FB_DL_FgdAbsorberLevelSeq.st DL_Process/FB_DL_CokeOvenPushSeq.st DL_Process/FB_DL_OilRefineryBatchSeq.st DL_Device/FB_DL_IceHarvestSeq.st DL_Process/FC_DL_OilFfaNeutralizationCalc.st --no-cache --jobs 1 --out _Staging_Raw/2026-12-01/_l2_R100_rejudge5.json

# r19 出口闸预筛
python _tools/r19_gate.py DL_Process/FB_DL_FgdAbsorberLevelSeq.st DL_Process/FB_DL_CokeOvenPushSeq.st DL_Process/FB_DL_OilRefineryBatchSeq.st DL_Device/FB_DL_IceHarvestSeq.st DL_Process/FC_DL_OilFfaNeutralizationCalc.st --json _Staging_Raw/2026-12-01/_r19_R100.json

# 负向对照 5 投毒样本（样本在 _Staging_Raw/2026-12-01/_negctl/）
python _tools/l2_check.py _Staging_Raw/2026-12-01/_negctl/NEG1_no_end_method.st _Staging_Raw/2026-12-01/_negctl/NEG2_undeclared_symbol.st _Staging_Raw/2026-12-01/_negctl/NEG3_missing_end_if.st _Staging_Raw/2026-12-01/_negctl/NEG4_missing_end_var.st _Staging_Raw/2026-12-01/_negctl/NEG5_single_token.st --no-cache --jobs 1 --out _Staging_Raw/2026-12-01/_l2_R100_negctl.json

# L3 工具缺口取证
python _tools/dl_gate.py --numeric DL_Process/FC_DL_OilFfaNeutralizationCalc.st   # → error: unrecognized arguments: --numeric
```

**产物**：`_l1_R100_*.json`×5、`_l2_R100_rejudge5.json`、`_r19_R100.json`、`_l2_R100_negctl.json`、`_negctl/`×5。
