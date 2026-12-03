# GATE R91 —— 编译验证席正式裁决（2026-11-25）

**通过率 40/40 = 100.0%**｜裁决 **PASS**｜阻断 0｜豁免 1（工具误报）｜MINOR 13（不阻断入库）｜裁决人：编译验证席（独立复跑，未引用主控预筛结论）
## 1. L2 真编译门（RuSTy 1.0.8 / plc.exe --check / **jobs=1 串行**）
| 项 | 值 |
|---|---|
| total / pass / fail | **40 / 40 / 0** |
| elapsed / 单件 | 12.94 s / 0.32 s |
| 并发痕迹 | 无（逐件独立子进程，无 E004 假阳性） |
| 接口预筛排除 / 依赖回溯 | 0 排除；40 件 dep_rounds=0（自足，无跨件类型依赖） |
| 复现命令 | `python _Staging_Raw/2026-11-25/_r91_l2run.py`（l2_check.check_one 串行） |

审计留痕：首轮我自建路径清单带 CRLF 尾符（路径含 `\r`）→ plc.exe 全 rc=1 无 E 码 → 1/40 假 FAIL，该轮**作废重跑**；上表数字来自无 `\r` 驱动。属我方工具链缺陷，非代码缺陷。
## 2. L1 静态子集（逐条证据）
| 规则 | 计数 | 命中清单（文件:行） |
|---|---|---|
| R1 零 GVL/VAR_EXTERNAL/VAR_GLOBAL | **0** | — |
| R2 零 `%I`/`%Q`/`%M` | **0** | —（另用裸 grep 交叉复核同为 0） |
| R5 声明行中英双语 | 1063/1077 = **98.79%** | 13 处缺英文半边，全为 `_eState`/`_eStatePrev`：`GrateCoolerStrokeWatch:80`、`GrateCoolerStartupSeq:106,107`、`LyoShelfTempRampCtrl:75`、`LyoPressureRiseTestSeq:95`、`LyoVacuumPullSeq:105`、`TcsMoldTempWatch:84`、`TcsBlowdownWatch:83`、`TireCurePressSeq:134,135`、`MercerCausticConcWatch:77`、`JiggerBatchRecipeSeq:133,134` |
| R6 CASE 带 ELSE | 10 件有 CASE，**0 缺 ELSE** | — |
| R7 TON/R_TRIG 顶层刷新 | 87 处调用 / 9 件，**0 处缩进在 IF/CASE 内** | — |
| R10 构造式转换 `LREAL(`/`DWORD(` | **0** | — |
| R11 VAR 声明缺分号 | **0**（1077 行声明全 `;` 收尾） | — |
| R14 PROPERTY | **0** | — |
| 占位符 `// 略`/`// 同上`/`TODO`/裸 `...` | **0** | — |

R5 人工复裁：`FC_DL_OverflowDyeFlowCalc:58`（`// 圆周率 [-] / Pi [-]`）是我判据误报（英文半边仅 2 字母 Pi）→ **PASS 豁免**；余 13 处确为「只有中文、无英文」→ MINOR，允许入库须补注。
## 3. 负向对照 9 组（证明闸不空转）
基线：未变异原件 `FB_DL_RampSoakProfile.st` rc=0、`FC_DL_DyeShadeDeltaCalc.st` rc=0；tmp `_Staging_Raw/2026-11-25/_negctl/`；命令 `python _Staging_Raw/2026-11-25/_r91_negctl.py`。
| # | 注入 | rc | 命中码 | 命中 |
|---|---|---|---|---|
| c1 | 缺 END_METHOD | 1 | **E006**, E007 | ✔ |
| c2 | METHOD 置于代码体后 | 1 | E007（Unexpected METHOD） | ✔ |
| c3 | 未知类型 FOO_BAR_T | 1 | **E052**（Unknown type） | ✔ |
| c4 | 未声明变量 | 1 | E048 | ✔ |
| c5 | 类型不匹配 `REAL := TRUE` | 1 | E037 | ✔ |
| c6 | 缺分号 | 1 | E007（expected KeywordSemicolon） | ✔ |
| c7 | METHOD 内嵌套 METHOD | 1 | E007 | ✔ |
| c8 | 未知函数调用 | 1 | E048 | ✔ |
| c9 | FC 缺 END_FUNCTION | 1 | E007（expected KeywordEndFunction） | ✔ |

**命中 9/9**。码位勘误确认：缺 END_METHOD = **E006**；未知类型 = **E052**。
## 4. R17 跨文件符号表
- 扫 1953 件 `.st`（排除 `_tools`/`_Staging_Raw`/`_archive`/`_tmp_`），`TYPE E_DL_*` 名 **1191** 个。
- 本轮新增 **10** ENUM：`E_DL_GcsStartupState`/`E_DL_GcsStrokeWatchState`/`E_DL_JbsBatchState`/`E_DL_JbsCausticConcState`/`E_DL_LyoPrTestState`/`E_DL_LyoShelfRampState`/`E_DL_LyoVacuumPullState`/`E_DL_TcsBlowdownState`/`E_DL_TcsMoldTempState`/`E_DL_TcsPressState`。
- **新增冲突 0**：逐个回查全库均仅 1 处定义（即本件自身），批内无互撞。
- **旧账 11 处未清（全部仍开放）**：BfgCause / CssState / CswCause / CswState / DamperState / EscState / GantryState / PurgeState / TempUnit / TransferState / UnitMode（存量，本轮不计入拒收）。
## 5. FAIL / EXEMPT / 欠账
- **FAIL：0 件**，无回派编码席项。
- **EXEMPT：1 处** `FC_DL_OverflowDyeFlowCalc:58`（R5 工具误报）。
- **MINOR 13 处**（见 §2）：建议批量补 `_eState`/`_eStatePrev` 英文半边，下轮抽验。
- **L3 向量门 not-run**：40 件均无 `_TESTS/<Name>.json`，入库前须补边界向量（除零/NaN/钳位/复位/状态机兜底）。
## 6. 结论
L2 40/40 全过（串行、逐件、可复现）；L1 红线 7 项零命中；负向对照 9/9；R17 新增冲突 0。
**裁决 PASS**：40 件准予入库；13 处 R5 MINOR 挂账；L3 向量门欠账须入库前补齐（不推翻本轮 L1/L2 结论）。

---

# 返修复裁（第 2 次召唤）—— 2026-11-25

**范围**：仅 2 件（主控在审校席报 BLOCK 后直接改码，已披露非编码席产出）｜裁决 **PASS×2 / BLOCK 0**｜原缺陷 **成立**｜修复 **可接受**（附 3 项 MINOR 挂账 + 1 项行数收支待披露）｜裁决人：编译验证席（独立复现，未引用主控/审校席结论）

## 7. 裁决表
| # | file | verdict | rc | 原缺陷 | 修复 | 结论 |
|---|---|---|---|---|---|---|
| 1 | `DL_Process/FB_DL_LyoShelfTempRampCtrl.st` | **PASS** | 0 | 成立 | 可接受 | 准予入库；3 项 MINOR 挂账 |
| 2 | `DL_Process/FB_DL_JiggerBatchRecipeSeq.st` | **PASS** | 0 | 成立 | 可接受 | 准予入库；3 项 MINOR 挂账（含头部文档漂移） |

复现命令（串行，禁并行）：
```
python C:\Library\_tools\l2_check.py DL_Process/FB_DL_LyoShelfTempRampCtrl.st   # PASS=1 FAIL=0 rc=0
python C:\Library\_tools\l2_check.py DL_Process/FB_DL_JiggerBatchRecipeSeq.st    # PASS=1 FAIL=0 rc=0
```

## 8. 原缺陷可达性论证（独立复现，非采信审校席）
**方法**：把两件各复制一份到 `_Staging_Raw/2026-11-25/_regate_tmp/*.PREFIX.st`，机械回退为修改前写法（删 段 8.5 / 段 7.5，故障侧出口 `_fSpC` → `fActualC` / `fTempC`），形成"修复前副本"，再对其跑同一 L2 与同一数值语义模型（`_regate_tmp/regate_model.py`，严格照抄语句顺序，IEEE-754 NaN/Inf 语义）。

**① L2 对原缺陷盲视 —— 实测**：修复前副本 L2 **同样 PASS（rc=0）**。即该缺陷**能编译、能过门禁、只在运行期炸**，这是它必须由静态推理 + 向量拦截的原因。

**② 路径逐步（LyoShelf，输入 `fActualC = NaN`）**：
```
段2  _bFinOk := (fActualC > -1e12) AND ...        → NaN 比较恒假 → FALSE
段5  IF (NOT _bFinOk) AND (NOT _bFault) → _bFault := TRUE；_uFault := 0213；_eState := 故障相
段8  IF NOT (_fSpC > -1e12 AND _fSpC < 1e12)      → _fSpC 仍为 30.0（有限）→ 不触发回退
段9  IF _bFault THEN fSetpointC := fActualC       → ★ fSetpointC = NaN
```
**结论**：故障判据、故障码 0213 全部正确置位，但**出口值本身是 NaN**——"已经报了故障，仍在污染设定值"，正是 R19 的二阶危害形态。危害不因故障锁存而终止：任何以 `fSetpointC` 为设定值入口的下游回路（本族内未逐件核对消费者，故此处只作条件性表述）会继续传播 NaN（NaN − x = NaN → 占空比/功率指令乱码）。

**③ 数值模型矩阵（前 5 行 LyoShelf / 后 5 行 Jigger）**：
| 用例 | 修复前出口 | 修复后出口 |
|---|---|---|
| 实测 25（正常） | 30.00 | 30.00 |
| 实测 **NaN** | **NaN** | 30.0 |
| 实测 **+Inf** | **+Inf** | 30.0 |
| 实测 **1e30**（超量级有限） | **1e+30** | 30.0 |
| 实测 NaN 且 `_fSpC` 亦 NaN | **NaN** | 0.0（安全位） |
| Jig 实测 60（正常） | 60 | 60 |
| Jig 实测 **NaN / +Inf / 1e30** | **NaN / +Inf / 1e+30** | 0.0 / 0.0 / 0.0 |

**④ 对审校席根因的独立修正（应予采信的部分 + 需修正的部分）**：
- **成立（主因）**：故障侧出口直接引用原始实测入参——此因**与 LIMIT 实现无关**。实测两种 LIMIT 口径：`ELSE 透传`（IEC 典型）→ 段7 `_fSpC=NaN`；`MAX(MN,MIN(IN,MX))` → 段7 `_fSpC=300`；**但两条路径的故障侧出口均为 NaN**（因为直接取 `fTempC`）。故"LIMIT 透传 NaN"是加重项，不是必要成因。
- **需修正（表述过强）**：`ABS(NaN) > 限值 恒假 绕过钳制` —— 修复前 Lyo 段 8 后**根本没有 ABS 钳制**（本次才新增），Jig 修复前只有 `LIMIT` 而无 ABS 判据。该条属"若只加 ABS 判据则仍会漏"的**潜在形态**，不是本次原缺陷的实际成因，不应作为根因主述。

## 9. 修复正确性结论（逐项）
| # | 检查项 | 结果 | 证据 |
|---|---|---|---|
| 1 | 二阶终闸为 `NOT (x > -SPAN AND x < SPAN)`（NaN 返回 TRUE 进闸） | **✔ 通过** | `Lyo:237`、`Jig:379`；NaN 比较全假 → `NOT(FALSE)=TRUE` → 进闸置 0.0 |
| 2 | 故障侧出口不再引用原始实测入参 | **✔ 通过** | 全文件仅剩 `fSetpointC := _fSpC`（`:246/:251`）、`fTempSpC := _fSpC`（`:393/:395`），零 `:= fActualC` / `:= fTempC` 于出口 |
| 3 | CASE 结构与开闭配平未被破坏 | **✔ 通过** | Lyo `CASE/END_CASE=1/1`、`IF/END_IF=18/18`；Jig `1/1`、`22/22` |
| 4 | 未引入未声明变量 | **✔ 通过** | 新增段仅用 `_fSpC`/`DL_T_SPAN`/`LIMIT`（均已在 VAR/CONSTANT/标准函数）；L2 无 E048 |
| 5 | 接口签名未变 | **✔ 通过** | 两份修复前副本的 diff 仅含"删除新增段 + 故障侧换源"两类 hunk，VAR_INPUT/VAR_OUTPUT 零改动 |
| 6 | 新增段位于 CASE 之外、注释单层未嵌套 | **✔ 通过** | `Lyo:227 END_CASE` 之后、`Jig:365 END_CASE` 之后；`(* ... *)` 单层 |
| 7 | Version 仍 1.0.0 / Round 仍 R91 | **✔ 通过** | 两件头部 `Version: 1.0.0`、`Round: R91 / 2026-11-25` |

**判定：修复在语义上成立且有效**——把"故障侧取实测"改为"取已过二阶终闸的内部量"，对非有限输入实现 0.0 安全位收口；Jigger 在 `fTempC` 有限时行为与改前**完全等价**（故障相本就有 `_fSpC := fTempC`），即"零行为变更、只修缺陷"。

## 10. 挂账（MINOR，均不阻断入库）
- **M1 边界塌陷（双件，R19 二阶闸的副作用）**：`NOT (x > -300 AND x < 300)` 对**恰等于 ±300.0** 的值也返回 TRUE。而配置域闸用的是闭区间 `ABS(fTargetC) <= DL_T_SPAN`，故 `fTargetC = 300.0`（或 Jig `fTempC = 300.0`）被合法放行 → 出口由 300 塌为 **0.0**。模型实测：Lyo 边界行 `前 300 → 后 0`；Jig 边界行 `前 300 → 后 0`。工程上 300 degC 对冻干搁板/染液均非物理值，且塌陷方向指向 0 degC 安全位，故定 MINOR。**建议最小修法（改后仍 NaN-safe）**：`NOT (x >= -DL_T_SPAN AND x <= DL_T_SPAN)` —— NaN 比较仍全假 → 仍返回 TRUE，边界 300 则不再误塌。由编码席执行。
- **M2 文档漂移（Jigger）**：头部 `:39-40` 仍写"故障侧语义：故障相 `fTempSpC := fTempC`（冻结保持）"，与代码不符（现为 `_fSpC`）。属"名实不符"MINOR，须同步注释（一行改写）。
- **M3 语义重定义（Lyo，需主控确认意图）**：故障相内 `_fSpC` 不随实测更新（`:214-220` 只处理复位），故本次把故障侧出口由 `fActualC` 改为 `_fSpC` 后，**有限值故障场景下出口由"实测温度"变为"最后一次内部设定值"**（模型：实测 25/SP 30 场景，前=25，后=30）。方向位已清零，值域受限 ±300，属可辩护的"保持最后良好设定值"，但**这是超出缺陷本身的非零行为变更**，头部未声明（对比 Jigger 有 R191 条款）。建议在 Lyo 头部"边界条件 6)"后补一条故障侧出口语义声明；同时 `:21` 的"fSetpointC 只在段 7 统一出口写一次"与实现（段 9）不符，属既存口径不准，可一并更正。
- **附：L1 工具误报（不计入本件缺陷）**：`dl_gate.py --strict-decl` 对两件均报 2 条 `F_DECL_MAYBE`（`E_DL_*State`、本件 `FB_DL_*` 自身名）。根因已在源码定位：`_tools/dl_gate.py:284` 的 `declared` 集合未纳入 `TYPE ... END_TYPE` 与 `FUNCTION_BLOCK` 名，而 `local_pat`（`:285`）恰好匹配 `E_`/`FB_` 前缀。默认口径（不严判）**两件 PASS、BLOCK 0**；真编译器 L2 rc=0 已证声明完整。→ 工具缺陷挂 `_tools` 维护账（下轮修 `declared` 集合并补 fixture），不在本件判负。

## 11. 改动范围确认
- **声明范围**：2 处（新增 段 8.5 / 段 7.5）+ 2 处故障侧换源 + 新增段注释 —— 体积上符合。
- **行数收支不平（须披露，MINOR）**：门禁时快照 `lines`（`count("\n")+1` 口径）= Lyo **259**、Jig **403**；现行为 Lyo **266**、Jig **409**，净增 **+7 / +6**。而现行新增段体积为 **11 / 7** 行 → 存在**净 −4 / −1 行**的未声明差异。结构计数（CASE/IF 配平、接口零改动、L1 零 BLOCK）表明**无结构性增删**，最可能是注释换行/重排所致；但我**不能仅凭行数证明其为纯注释差异**。→ 请主控披露这 4 行/1 行的内容，或提供门禁时 sha256 基线以闭环。**不改判本件 PASS**（L2 rc=0 + 语义模型 + 配平均支持"修复有效"）。
- **其余语义零漂移**：无新增 `VAR_*`、无 TON/R_TRIG 进 IF/CASE、无 `%I/%Q/%M`、无 GVL/VAR_EXTERNAL、注解未嵌套。

## 12. 返修复裁结论
2 件均 **PASS（rc=0）**：原缺陷**真实可达**（修复前副本 L2 亦 PASS，属"能编译的运行期缺陷"，只有静态推理 + 向量能拦），修复方向**正确且有效**（非有限输入 → 0.0 安全位收口，Jigger 有限输入路径行为等价）。**准予入库**，无回派编码席的 BLOCK 项；M1/M2/M3 与行数收支 −4/−1 挂账，M1/M2 建议下轮由编码席最小修（`>=`/`<=` + 头部注释同步），M3 需主控确认故障侧出口意图。

**L3 向量门（本 2 件）**：仍未建 `_TESTS/<Name>.json`。本裁定的 NaN / ±300 边界 / Inf 结果均来自数值模型，**不能替代 IEC 运行期向量**。入库前须补 3 类向量：`fActualC/fTempC ∈ {NaN, +Inf, -Inf}`、`fTempC = ±300.0`、故障相复位路径。
