# S4 复裁报告 · 第二批修复件独立复裁（R102-REJUDGE2）

- 席位：S4 编译闸门官（唯一 PASS 裁定权）
- 时间：2026-12-01
- 口径：**不沿用 S5/S6 任何结论**；全部 L1/L2 由本席当场重跑；L2 一律 `--no-cache` 且 `jobs=1`（串行）。
- 复裁件数：**4**（派单文字称「6 件」但仅列 4 条编号；磁盘实存 4 件，路径与派单一致，无差异。已按「以磁盘实际文件为准」处置，差额 2 件无对象可裁 → 记录派单差异，不虚增分母。）

## 0. 工具链先决事实（影响 L3 可执行性）

**`C:\Library\_tools\dl_gate.py` 无 `--numeric` 参数**（源码 `argparse` 仅含 `--all/--changed-only/--hours/--file/--round/--strict-decl/--selftest/--json-out/--fix-structural/--apply`；`grep -n numeric` 零命中，rc=1）。`_tools/` 下亦无 numeric/vector 类脚本。
→ 本席**不冒充机检数值回代**：L3 全部改为**手工数值回代 + 量纲链推导**，逐件列出算式，可由人复算。**同时向 S0 挂「L3 工具缺失」债：`--numeric` 是派单假定的工具能力，实际不存在。**

## 1. 逐件裁决表

| 件 | 文件 | L1 | L2 | L3 | rc(L1/L2) | 综合 | 错误码 | 一句话定性 | 建议动作 |
|---|---|---|---|---|---|---|---|---|---|
| 1 | DL_MathData\FC_DL_GalvCoatingMassCalc.st | PASS | PASS | PASS(手算) | 0/0 | **PASS** | 无（仅 0 条 WARN） | 量纲链修复正确，克重与 kg/h 双算例自洽 | **入库** |
| 2 | DL_Process\FB_DL_GasifHeatupSeq.st | PASS | PASS | PASS(手算) | 0/0 | **PASS** | WARN DECL_UNKNOWN_TYPE×N（枚举/自定义类型） | 速率判据真改为 TON 驻留窗；tRamp 与 25 h 自洽 | **入库**（附 1 项 MINOR 挂账） |
| 3 | DL_Process\FB_DL_BofBlowCycleSeq.st | PASS | PASS | PASS(手算) | 0/0 | **PASS** | 同上 WARN×N | 3 阈值入非有限闸；ProbeFail 恢复可达 | **入库**（附 2 项 MINOR 挂账） |
| 4 | DL_Process\FB_DL_GrainVentCycleSeq.st | PASS | PASS | PASS(手算) | 0/0 | **PASS** | 同上 WARN×N | PT 改为「总−已用」，bFanFb 三相同判，步号 1..4 一致 | **入库**（附 1 项 MINOR 挂账） |

WARN `DECL_UNKNOWN_TYPE` 系 dl_gate 不识别本库 ENUM/自定义类型所致，非缺陷：L2 真编译 4/4 rc=0 已证伪。

## 2. L3 手工数值回代（逐件算式，可复算）

### 件1 · 克重/锌耗量纲链
- 单面：C = K·P/(S·G) = 54×40 / (120×0.30) = 2160/36 = **60.0 g/m²** ✓ 与头注释一致。
- 双面：60 × DL_GCM_SIDES(2.0) = **120 g/m²** ✓。
- 总锌：`_fZinc := _fC × 2.0 × 1.2 × 120 × 60.0 × DL_GCM_G2KG`
  = 60×2×1.2×120×60×**1.0E-3** = 1 036 800 × 1e-3 = **1036.8 kg/h** ✓ 与头注释 L13 完全一致。
- 量纲链闭合：g/m² × m(宽) = g/m；× m/min(线速) = g/min；× min/h = **g/h**；× kg/g = **kg/h** ✓ 唯一除数 1000，与 L10 声明一致。
- **反证**：若仍为原值 1.0E-6，则得 1.0368 kg/h（**偏小 1000 倍**）→ 常数修复方向与量级均正确。**真修，无新缺陷**。
- 分母防护：`_fDen := S×G` 先合成再判 `_fDen > fEps`（L66-71），判零面收敛一处 ✓；先 `_fDom` 五处正域闸 ✓。

### 件2 · 升温窗算术与速率判据
- tRamp = T#93600S；93600 s ÷ 3600 = **26 h**；ΔT = 900−150 = **750 K**；750 K ÷ 30 ℃/h = **25 h = 90 000 s**；90 000 + 3 600（1 h 余量）= **93 600 s** ✓ **完全自洽**。
- 原 2 h 窗在 30 ℃/h 下仅升温 60 K → 必超时，修复必要性成立。
- 速率判据：CASE 内仅 `ELSIF tonRateLow.Q`（L241）→ **依赖 TON.Q，非单拍差分** ✓ 真修。
- 7 个 TON 全在 CASE 外（L130-135 六个 + L164 tonRateLow；CASE 起于 L200）✓，**全部 `IN ... AND (NOT tonX.Q)` 自复位** ✓（R7/R188 满足）。
- 速率值定义：`_fRateNow := (T − T_win0) × 3600 / 60` → 窗内均值 [℃/h] ✓，窗起点在入相首拍对齐（L155），离相解锁（L160-161）✓。

### 件3 · 流量偏差与累计量
- `_fFlowDevPct := |fO2FlowNm3h − fO2FlowSp| × 100 / fO2FlowSp`（L207），分母已由 L186 `fO2FlowSp > fEps` + L206 IF 双闸 ✓ 无除零。
- 典型算例：|36000−36000|×100/36000 = **0% < 5%** ✓；扰动 37000 → 2.78% < 5% ✓ 阈值口径正确。
- 氧量累计：`fO2FlowNm3h × DL_BBC_DT(0.1) × DL_BBC_S2H(0.000277778)` = 36000×0.1×2.778e-4 = **1.0 Nm³/拍**；36000 Nm³/h = 10 Nm³/s × 0.1 s = 1.0 Nm³ ✓ 量纲闭合。

### 件4 · 续行残余窗
- 中断：`_nUsedMs := TON.ET + _nOfsMs`（L139-145）→ 二次中断亦不丢已用 ✓。
- 续行：`_nPtMs := TIME_TO_DINT(tMain) − _nUsedMs`（L214）→ tMain=1800 s、已用 900 s → **900 000 ms = 900 s** ✓ 与头注释 L11「tMain − 900 s = 900 s」一致 ✓。
- 负值钳零（L223-225）防在线缩参后 PT<0 ✓。

## 3. 修复有效性独立判定（真修/假修）

| 件 | 派单修复点 | 独立核验证据 | 判定 |
|---|---|---|---|
| 1 | 1.0E-6 → 1.0E-3 | L46 常数实读 = 1.0E-3；L73 引用；算例 1036.8 kg/h 对账通过 | **真修** |
| 2 | 速率判据加 60 s 驻留窗 | L164-165 TON(PT=DL_GHT_RATE_WIN=60 s, IN 含 NOT.Q)；L241 判决取 .Q | **真修** |
| 2 | tRamp 7200 → 93600 s | L80 实读 T#93600S；25 h+1 h 算术自洽 | **真修** |
| 3 | 非有限闸补 3 阈值 | L167-168 含 fHmMinT / fHmMinTempC / fO2PressMinKpa，且 L179-181 减法双判齐全；15 个浮点入参全枚举 | **真修** |
| 3 | SubProbe 入相去 bProbeDone | L279-282 入相仅判 `fCarbonPct <= fCTargetPct`，无 bProbeDone | **真修** |
| 3 | ProbeFail 分支可达 | 路径：Blow（bLanceReady=T、P≥800、dev≤5%）→ 碳≤目标 → SubProbe → bProbeDone 整窗 F → tonProbe(90 s, 含 NOT.Q) 置 Q → L312 → eBofBlowProbeFail。**可达成立** | **真修** |
| 3 | 故障分支实值出口改安全值 | L421-423 `IF 非有限 THEN fO2AccNm3 := 0.0`；L399-407 六路命令 + bDone + bValid 全 FALSE | **真修** |
| 4 | PT = 总时长 − 已用 | L211/214/217/220 四处 `− _nUsedMs`；L209 回填 _nOfsMs；L223 钳零 | **真修** |
| 4 | bFanFb 提到 CASE 外 | L133-136 `_bRunPhase`(Pre/Main/Cool) + `IF ... (NOT bFanFb)` 于 CASE(L151) 外；出口段 L267-269 三相同享 bFanEn | **真修** |
| 4 | 步号 12 → 4 | 声明 L67「0/1/2/3/4」、各相 L165/176/187/198 = 1/2/3/4、头注释 L5 = 1..4 → **三处一致** | **真修** |

**无一件为假修或数字糊弄。**

## 4. 新缺陷 / 遗留缺陷排查（是否因修复引入）

全部 4 件均通过：结构闭合、无 PROPERTY / 无 DOWNTO / 无 LOWER_BOUND、**代码区（去注释后）全角符号 = 0**、除法分母有防护、VAR_OUTPUT 名实一致（无 OUT_NO_ASSIGN）、出口段唯一且在段末（无 RETURN）。

发现 4 项 **MINOR（挂账，不阻断入库）**：

1. **件2 · 速率窗与驻留窗等长，阈值边界存在窄竞态**：`DL_GHT_RATE_WIN`(窗长 60 s) 与 `tonRateLow.PT`(60 s) 同值。窗内均值 rate(t)=R·t/60，仅 t=60 s 才等于真值 R。若实际速率**恰为下限 5 ℃/h**，则 ET 满 60 s 的同拍 `_fRateNow` 仍 ≈4.99<5 → Q 置位 → **边界误跳 eGasifHeatRateLow**（t∈[59.x,60) 窗口）。典型工况 30 ℃/h 在 t=10 s 即达 5，不受影响。
   修法建议（S6）：`tonRateLow.PT := DL_GHT_RATE_WIN + T#10S`，或把窗长取 55 s（`DL_GHT_RATE_WIN_S := 55.0` 与常量同步）。
2. **件2 · 段注释错位**：段 0 标题称「七个 TON 与 R_TRIG 无条件刷新」，但 `tonRateLow` 实际在段 1（L164）。行为无影响（仍在 CASE 外），仅文档错位。
3. **件3 · eBofBlowCarbonHigh(18) 全文件零赋值**（仅 L54 声明）。碳超上限路径实际走 Reblow / ReblowLimit，该故障码名实不符 = 死码。属**本轮修复前既有**，非新引入。建议 S6 二选一：补赋值，或删该枚举成员并同步头注释。
4. **件3 · 头注释计数与实际不符**：称「19 项故障码（10..28）」，实际 **20 项（10..29，含 Illegal=29）**；称「8 个 TON」，实际 **6 个**（段 0 注释写「六个」正确）。仅文档。

附带提示（不计缺陷）：件4 `_nResume=3` 续行分支（L216-218）在现行为下不可达（Pause 相不在 `_bRunPhase`，断点永不存 3），属防御性死分支，无害。

## 5. 汇总（分层报，禁止单一总通过率）

| 层 | 结果 | 说明 |
|---|---|---|
| **L1** | **4 / 4 PASS** | `dl_gate.py --file`，rc=0×4；BLOCK 0 / MAJOR 0；仅 WARN DECL_UNKNOWN_TYPE |
| **L2** | **4 / 4 PASS** | `l2_check.py --no-cache`，jobs=1，**缓存「重建」（非命中）**，PASS=4 FAIL=0 TOTAL=4，rc=0 |
| **L3** | **4 / 4 PASS（手工回代）** | `--numeric` 不存在，改手算；件1/2/3/4 算式见 §2 |
| 综合 | **PASS 4 / FAIL 0 / EXEMPT 0** | 检 4 件 = 派单 4 条编号（派单文字称 6 件，缺 2 件对象） |

**负向对照命中率：10 / 10**（`dl_gate.py --selftest` → SELFTEST PASS；10 反例全 BLOCK 命中：unclosed_if / cross_end / case_no_else / gvl / direct_io / nested_comment / missing_decl / out_no_assign / end_var_missing / var_external；5 正例零假阳性）。满足「≥5 个投毒样本全命中」要求。

## 6. 系统性发现（同一错误码 ≥3 件）

- **`DECL_UNKNOWN_TYPE`(WARN) 命中 3/4 件**（件2/3/4）。根因：`dl_gate.py` 的 `TYPE_PAT` 只认 IEC 基元类型，未把**同文件内 `TYPE ... END_TYPE` 定义的 ENUM 名**回灌进 `declared` 集合（`gate_source` 只解析 `VAR*` 段，不采集 TYPE 段成员名）。→ **闸侧误报**，非代码缺陷；L2 真编译已证伪。
  修法建议（闸维护）：在 `gate_source` 解析 `TYPE X : (...)` 时把 X 及其成员写入 `declared`/`enum_members`，可消掉本库全部 WARN 噪声。
- **`--numeric` 缺失为工具链级缺口**（影响全部含除法/系数的件，本轮件1/件3 直接受影响）。建议补 `--numeric` 或在 MANUAL 中把 L3 明确为「人工回代 + 算式留痕」，避免下轮再出现「假定工具存在」的空跑。

## 7. 最终裁决

**BLOCK 清单：空。**
**4 件全部裁定 PASS，批准入库（含 4 项 MINOR 挂账）。**
MINOR 挂账不阻断入库；其中件2 第 1 项（速率窗边界竞态）建议在下一轮由 S6 一并消缺，**不作为本轮入库前置**。

- 不再回派 S6 做本轮返修（无 FAIL）。
- S0 可据此执行入库；**不得覆判**。
- 派单「6 件 vs 实列 4 件」差额，请 S0/S3 确认是否存在漏派的 2 件（我席位不对不存在的对象出具结论）。

## 8. 复现命令

```bash
python C:\Library\_tools\dl_gate.py --file DL_MathData/FC_DL_GalvCoatingMassCalc.st
python C:\Library\_tools\dl_gate.py --file DL_Process/FB_DL_GasifHeatupSeq.st
python C:\Library\_tools\dl_gate.py --file DL_Process/FB_DL_BofBlowCycleSeq.st
python C:\Library\_tools\dl_gate.py --file DL_Process/FB_DL_GrainVentCycleSeq.st
python C:\Library\_tools\l2_check.py DL_MathData/FC_DL_GalvCoatingMassCalc.st DL_Process/FB_DL_GasifHeatupSeq.st DL_Process/FB_DL_BofBlowCycleSeq.st DL_Process/FB_DL_GrainVentCycleSeq.st --no-cache --out _Staging_Raw\2026-12-01\_l2_rejudge2.json
python C:\Library\_tools\dl_gate.py --selftest
```

证据文件：`_l1_rj2_*.json`（4 份）、`_l2_rejudge2.json`。
