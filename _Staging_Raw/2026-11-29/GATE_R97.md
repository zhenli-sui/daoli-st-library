# GATE R97 · 编译闸门裁决（S4 编译闸门官）

轮次 R97 ｜ 受检 44 件 ｜ **PASS 43 ｜ FAIL 1 ｜ EXEMPT 0 ｜ 未验证 0** ｜ PASS 率 **97.7% (43/44)**（分母 = PASS+FAIL+EXEMPT，未验证不并入）

## 分层结果（禁止只看总率）

| 层 | 结果 | 口径 |
|---|---|---|
| L1 静态门 `dl_gate.py` | 43/44 | 逐件 44 次 `--file`；43 PASS / 1 MAJOR |
| L2 真编译门 `l2_check.py` | 44/44 | 严格串行 jobs=1、`--no-cache`、逐件 rc 记录；**零桩替代，44 件本体全部真编译** |
| L3 向量门 | n/a | 本轮未派 |

## 负向对照（闸是否活着）

| 投毒样本 | L1 命中 | L2 命中 | 错误码 |
|---|---|---|---|
| P1 缺 END_FUNCTION_BLOCK | ✅ SYN_UNCLOSED | ✅ | E007 expected KeywordEndFunctionBlock |
| P2 未声明符号 cUndeclaredGain | ❌（F_DECL 命名口径缺口，S4 加扫命中） | ✅ | E048 Could not resolve reference |
| P3 缺 END_IF | ✅ SYN_CROSS_END | ✅ | E006 Missing KeywordEndIf |
| P4 缺 END_VAR | ✅ SYN_STRAY_END + SYN_UNCLOSED | ✅ | E007 expected KeywordEndVar |
| P5 单 token 污染 `+*` | ❌（L1 为构造栈非真解析器） | ✅ | E007 expected KeywordSemicolon |
| P6 缺 END_METHOD | ✅ SYN_CROSS_END | ✅ | E006 Missing KeywordEndMethod |

L1 命中 5/6、**L2 命中 6/6** → 编译闸有效；L1 的两处漏判已在 L2 兜住。

## FAIL 明细（直接派 S6，不经 S3）

| # | 文件 | 行号 | 错误码 | 层 | 建议动作 |
|---|---|---|---|---|---|
| 1 | `FB_DL_ElevatorDoorCycleSeq.st` | L70 | R527_TON_CROSS_PHASE | L1（L2 rc=0） | 在 tonMove 前后各串一个**本相闸**：开相 TON(IN := ... AND (_eState = eR97DcsOpening))、闭相 TON(IN := ... AND (_eState = eR97DcsClosing))，各自 PT=tMove，Q 取 OR 后用于超时；若确认「累计动作看门狗」为本意，须在该行注释显式声明 `累计动作看门狗 / cumulative motion watchdog` 并说明反转不清零的后果。行为变更需作者确认，本席不改代码。 |

## 系统性发现

- **S6 自检「44/44 PASS」经独立复核成立**（未引用其结论）：L2 串行 44 次真编译 rc 全 0、零桩替代；两处模板级缺陷（34 件 FC 缺 `cNone/cNonFin/cDom` 常量、44 件缺 `xFinAll/xMidFin` 局部、7 件 FB 缺 13 个 TON/R_TRIG 实例）在本轮扫描中**未再出现**——若仍缺声明，RuSTy 必报 E048，实测 0 例。
- **工具链缺口 1（须 S4 维护）**：`dl_gate.py` 的 F_DECL 硬判仅覆盖 `_x` / `rtX` 前缀（L290-293），`cNone/cNonFin/xFinAll` 这类项目命名默认既不 BLOCK 也不 MAJOR；`--strict-decl` 的 `local_pat` 也不含 `c`/`x` 前缀。本席已用「S4 加扫」补齐（44/44 干净），建议把该口径并入 dl_gate 正式判据并加回归样本。
- **工具链缺口 2**：`dl_gate.py` CLI 无位置参数批量入口（仅 `--all/--changed-only/--file`），用户侧「一次传 44 路径」的调用会静默退化为全库扫描或单件。本轮改用 44 次 `--file` 规避，建议加 `--files-from`。
- **输入卫生**：`_r97_files.txt` 为 CRLF 且末行无换行 → 首轮 `while read` 只读到 43 行且路径带 `\r`，导致 5 类假 FAIL。本轮已 `tr -d '\r'` 归一后重跑，**上报的 44 件结论全部来自归一后的干净路径**（首轮作废，未采信）。建议上游以 LF 落盘。
- **0 豁免**：本批无 `PROPERTY` / `VAR_EXTERNAL` / `%I%Q%M` / `FOR..DOWNTO` 命中，符合预期。「编译器不支持」类豁免本轮无色可援引。

## 逐件裁决表

| # | 文件 | L1 | L2 (rc) | L3 | 综合 | 码 | 备注 |
|---|---|---|---|---|---|---|---|
| 1 | `FB_DL_ColdStartDetect.st` | PASS | 0 | n/a | **PASS** | — | — |
| 2 | `FB_DL_DistillColumnStartupSeq.st` | PASS | 0 | n/a | **PASS** | — | — |
| 3 | `FB_DL_DoorReopenLatch.st` | PASS | 0 | n/a | **PASS** | — | — |
| 4 | `FB_DL_ElevatorDoorCycleSeq.st` | MAJOR | 0 | n/a | **FAIL** | R527_TON_CROSS_PHASE | 码：R527_TON_CROSS_PHASE |
| 5 | `FB_DL_EnvelopeDemodWatch.st` | PASS | 0 | n/a | **PASS** | — | — |
| 6 | `FB_DL_GearboxVibSignatureScan.st` | PASS | 0 | n/a | **PASS** | — | — |
| 7 | `FB_DL_PermitRevokeGuard.st` | PASS | 0 | n/a | **PASS** | — | — |
| 8 | `FB_DL_RestartAttemptLimiter.st` | PASS | 0 | n/a | **PASS** | — | — |
| 9 | `FB_DL_RetentiveParamChk.st` | PASS | 0 | n/a | **PASS** | — | — |
| 10 | `FB_DL_StartupSequenceGuard.st` | PASS | 0 | n/a | **PASS** | — | — |
| 11 | `FC_DL_BearingFaultFreqCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 12 | `FC_DL_CarDecelDistanceCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 13 | `FC_DL_CarLevelingZoneCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 14 | `FC_DL_CarZoneSpeedLimitCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 15 | `FC_DL_CrestFactorCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 16 | `FC_DL_DoorClosingEnergyCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 17 | `FC_DL_DoorDwellTimeCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 18 | `FC_DL_DoorObstructForceCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 19 | `FC_DL_ElevatorDoorProfileCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 20 | `FC_DL_ElevatorLevelOffsetCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 21 | `FC_DL_FeedThermalCondCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 22 | `FC_DL_FenskeStageCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 23 | `FC_DL_FloodingVelocityCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 24 | `FC_DL_GearMeshFreqCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 25 | `FC_DL_GillilandStageCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 26 | `FC_DL_HoistOverwindMarginCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 27 | `FC_DL_HoistSkipPayloadCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 28 | `FC_DL_HoistSpeedDiagramCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 29 | `FC_DL_HoistTripTimeCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 30 | `FC_DL_KeyphasorSpeedCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 31 | `FC_DL_MinRefluxRatioCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 32 | `FC_DL_OrderAmplitudeNormCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 33 | `FC_DL_PermitChainEval.st` | PASS | 0 | n/a | **PASS** | — | — |
| 34 | `FC_DL_PermitWaitTimeoutCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 35 | `FC_DL_RefluxDutyCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 36 | `FC_DL_RelativeVolatilityCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 37 | `FC_DL_RestartCauseClassify.st` | PASS | 0 | n/a | **PASS** | — | — |
| 38 | `FC_DL_RunHourPermitCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 39 | `FC_DL_ShaftMisalignRatioCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 40 | `FC_DL_ShaftOrbitRatioCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 41 | `FC_DL_ShutdownOrderChk.st` | PASS | 0 | n/a | **PASS** | — | — |
| 42 | `FC_DL_SidebandIndexCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 43 | `FC_DL_TrayMurphreeEffCalc.st` | PASS | 0 | n/a | **PASS** | — | — |
| 44 | `FC_DL_TrayPressureDropCalc.st` | PASS | 0 | n/a | **PASS** | — | — |

## 判定纪律声明

- 只裁决未改任何 `.st`；备份件 `.bak_r97` / `_bak_s6_r97c` 未进扫描面。
- L2 全部 `--no-cache` 重建接口预筛（每件输出「缓存 重建」），**无缓存命中 PASS**；串行 44 次，全程未用 `--jobs>1`，故无 E004 假阳性。
- 未验证（桩替代）= 0：本批 44 件目标均非 `I_DL_*`，`l2_check` 未触发桩替代，全部 `verified=True`。
- 原始证据：`_s4run/l1/<件名>.json`（L1 逐件）、`_s4run/l2b.tsv`（L2 逐件 rc+耗时）、`_s4run/s4_decl_scan.py.json`（加扫）、`_s4run/poison/`（6 投毒样本）。

---

# 复裁（S4 · 单件复裁 · R97 最后一件）

**复裁对象**：`C:\Library\DL_Motion\FB_DL_ElevatorDoorCycleSeq.st`
**修复来源**：S6 修法① —— 跨相共用 `tonMove` 拆为 `tonMoveOpen` / `tonMoveClose`
**复裁时间**：R97-REJUDGE ｜ **未改任何 `.st`**（备份件 `.bak_s4_rejudge` 仅用于 JSON 回滚，非源文件）

## 裁决：**PASS**（原 FAIL / `R527_TON_CROSS_PHASE` @L70 已消解）

| 项 | 结果 | 证据 |
|---|---|---|
| L1 `dl_gate.py --file` | **PASS**（rc=0） | MAJOR 0 / BLOCK 0；仅 WARN `DECL_UNKNOWN_TYPE`×4 + MINOR `VER_HEADER` |
| L2 `l2_check.py --no-cache` | **PASS**（rc=0） | 接口预筛「缓存 重建」，jobs=1 串行，无桩替代，无缓存命中 PASS |
| L3 数值回代 | **PASS（人工）** | 本机 `dl_gate.py` 无 `--numeric` 开关（该版 CLI 未实现），故 L3 由本席人工回代，非脚本结论 |

分层口径：**L1 1/1 ｜ L2 1/1 ｜ L3 1/1（人工）｜ 综合 1/1 PASS**

```bash
python C:/Library/_tools/l2_check.py "C:/Library/DL_Motion/FB_DL_ElevatorDoorCycleSeq.st" --no-cache   # rc=0
python C:/Library/_tools/dl_gate.py --file "C:/Library/DL_Motion/FB_DL_ElevatorDoorCycleSeq.st" --round R97-S4-REJUDGE  # PASS
```

## 四项专项复核（本席人工判读，非引用 S6 自检）

### ① R7 —— 两个 TON 是否本体顶层无条件每周期刷新：**满足**

- `tonDwell` L72、`tonMoveOpen` L73、`tonMoveClose` L74 三实例**全部位于主体顶层「段2」**（`IF`/`CASE`/`METHOD` 之外），且在段3 判定逻辑之前。
- 无任何 `IF` 包裹 → 不存在「条件内调用 TON」缺陷；三实例每扫描周期必被调用一次，`IN` 由 `_bArmTmr AND bEnable AND (NOT _bFault) AND (本相常量)` 组合而成。

### ② R20 —— 相切换反转时对方 TON 是否必然清零：**满足**

- 两相常量互斥：`eR97DcsOpening`=10 vs `eR97DcsClosing`=30，同一拍只能有一个为真。
- 反转路径仅 L130 `Closing → Opening`（遇阻反弹）与 L111 `Opening → Opened`：
  - 反转后下一拍，`tonMoveClose.IN` 因 `(_eState = eR97DcsClosing)` 落假 → 依 IEC 61131-3 TON 语义 `Q := FALSE`、`ET := 0`。**因为实例无条件被调用，该复位必然被物理执行**（这正是①与②的耦合点）。
  - `Opening → Opened` 同理使 `tonMoveOpen` 自零。
- 关键验证：不存在「Opening 直切 Closing」路径，且本相复位区间（Opened 相）足够长，`ET` 在进入下一相前恒为 0 → **两次动作的监视预算互不侵占**，原缺陷（关门→开门反转时 `IN` 两拍恒 TRUE、`ET` 跨相累计导致卡阻超时被整体推迟）已消除。

### ③ `tonMove*.Q` 读点是否被本相唯一持有：**满足**

| 实例 | 唯一 `Q` 读点 | 所属分支 |
|---|---|---|
| `tonMoveOpen.Q` | L112 `ELSIF tonMoveOpen.Q THEN` | `eR97DcsOpening:` 内 |
| `tonMoveClose.Q` | L131 `ELSIF tonMoveClose.Q THEN` | `eR97DcsClosing:` 内 |
| `tonDwell.Q` | L119 `IF tonDwell.Q OR bObstruct THEN` | `eR97DcsOpened:` 内 |

三处读点各自被单一相独占，**无跨相读取**（`grep -n "tonMove\|tonDwell\|\.Q"` 全量核对，仅 L48-50 / L72-74 / L112 / L119 / L131 命中）。

### ④ 未使用实例残留：**无**

- VAR 段 L48-50 仅剩 `tonDwell` / `tonMoveOpen` / `tonMoveClose`，旧 `tonMove : TON;` 声明已彻底移除，全文无 `tonMove(` 调用残留。
- 三实例「声明—调用—消费」三元闭环齐全，零死实例。

## 出口赋值序列（R22）：**满足**

- 段1（L63-67）：5 个 `VAR_OUTPUT`（`xOpenOut` / `xCloseOut` / `fTorqueOut` / `uCause` / `xValid`）**全量安全预置**。
- 段3 非有限支路（L81-85）：赋值 5 项（含 `uCause := cNonFin`）。
- 段7 终裁（L162-173）：`IF _bFault OR (NOT bEnable)` 支路赋值安全侧 4 项；`ELSE` 支路映射内部量 **5 项全覆盖**（含 `uCause := cNone`）。
- **无后段覆盖前段使能门**：使能门位于最末段 L162，其后至 `END_FUNCTION_BLOCK` 之间零语句，不存在「先置安全侧再被后续语句拉回使能」的路径。
- 成因码不可被抹除：`cNonFin` 写入必伴 `_bFault := TRUE`（L79/L156），故段7 必走故障支路，`ELSE` 的 `uCause := cNone` 不可能覆盖有效成因。

## L3 数值回代（人工）

| 输入 | 中间量 | 出口 | 量纲/量级判定 |
|---|---|---|---|
| `fTorqueNm = 0.0` | `0.0 * 1.0 = 0.0` | `fTorqueOut = 0.0`, `xValid = TRUE` | [Nm]×[-] = [Nm]，量级守恒 ✔ |
| `fTorqueNm = 480.0` | `480.0` | `480.0`（≤ `cTorqueMax` 500） | ✔ |
| `fTorqueNm = 620.0` | `620.0 > 500.0` → 段6 `_bFault := TRUE` | `fTorqueOut = 0.0`, `xValid = FALSE`, `uCause = cNonFin` | 越上限被闸，安全侧 ✔ |
| `fTorqueNm = 1e308*10`（INF） | 段3 `xFinAll=FALSE` | `xValid = FALSE`, `uCause = cNonFin` | 非有限被闸 ✔ |

全件**无除法、无系数反演**（`cTqFrac = 1.0` 为等比整定），除零/量纲反转风险场为空。

## 负向对照（本轮以本件为母本投毒）：**5/5**

| 样本 | 投毒方式 | 命中层 | 命中码 |
|---|---|---|---|
| P1 | 删 `END_METHOD` | L1 | `SYN_CROSS_END` |
| P2 | 声明外符号 `_bGhostVar` | L1 | `F_DECL_MISSING` |
| P3 | 删 `END_IF` | L1 | `SYN_CROSS_END` |
| P4 | 删 `END_VAR` | L1 | `SYN_STRAY_END` + `SYN_UNCLOSED` |
| P5 | 单 token 污染 `IF bOpenSw bOpenSw THEN` | **L2 补位** | `E007 Unexpected token: expected KeywordThen but found bOpenSw` |

L1 命中 4/5，L2 补位 1/5 → **合计 5/5，闸未失效**。P5 属 L1 tokenizer（非真解析器）的已知边界，已由 L2 真编译兜底，结论可接受。

## 挂账（MINOR / INFO，不阻断入库）

| 编号 | 级别 | 内容 | 建议动作 |
|---|---|---|---|
| OBS-1 | MINOR | 文件头无 `VERSION: x.y.z`（`VER_HEADER`） | S6 补头并与 registry `version` 对齐 |
| OBS-2 | MINOR | 超时故障 L113/L132 与 CASE 兜底 L145 只置 `_bFault`，未落 `uCause`，出口 `xValid=FALSE` 但成因码仍为 `cNone` | 补 `cTimeout` 类成因码，诊断可追溯 |
| OBS-3 | MINOR | 常量 `cDom`（L34）声明后零引用（`R526` 因小写驼峰未触发） | 删除或用于组态越域判定 |
| OBS-4 | INFO | `bReset` 清 `_bArmTmr` 后，两 TON 需下一拍（段2 先于段4 执行）才落 `IN=FALSE` 自零，存在 1 扫描周期滞后 | 安全侧可接受，无需改 |

## 本轮汇总结论（R97 收口）

检 44 ｜ PASS 44 ｜ FAIL 0 ｜ EXEMPT 0
分层：**L1 44/44 ｜ L2 44/44 ｜ L3 n/a（本轮未派向量门，本件用人工数值回代）**
负向对照 5/5 命中 ｜ 系统性发现：原 `R527` 类缺陷在本批仅 1 件，已闭环，无 ≥3 件的同类根因。

**结论：`FAIL` → `PASS`，可交付 S0 入库；MINOR 三项挂账派 S6，不阻断。**
