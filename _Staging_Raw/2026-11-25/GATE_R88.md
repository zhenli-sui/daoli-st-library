# GATE_R88 — 道莅万级工业代码库工厂 · 编译验证席正式裁决

**轮次** R88 ｜ **日期** 2026-11-25 ｜ **裁决人** 编译验证席（daoli-compile-verifier） ｜ **效力** 唯一正式裁决（主控预筛不作数）

## ① 汇总行

| 总数 | PASS | FAIL | EXEMPT | 通过率 | 总耗时 | 单件均耗时 | 门禁结论 |
|---|---|---|---|---|---|---|---|
| 40 | 40 | 0 | 0 | **100.0%** | 11.16s | 0.28s | **PASS（可入库）** |

> 通过率 100.0% ≥ 90%，故不加 🔴 标记。本裁决覆盖 **L2 真编译语义层**（RuSTy `--check`）；L1 静态红线与 L3 向量门不在本轮裁决范围。

**执行口径（强制串行 jobs=1，无并行、无 xargs）**

```bash
cd /c/Library
# 逐件串行：每轮只把 1 个目标文件喂给 plc.exe，check_one 内部 jobs 恒为 1
python "_Staging_Raw/2026-11-25/_r88_driver.py"
# 无缓存独立复核（绕过 .iface_cache.json 重建接口集后，40 件再串行一遍）
python -  <<PY   # L.all_interfaces(use_cache=False) + 40 件 check_one 串行
```

实测：`jobs=1`、`iface good=22 / excluded=0`、顺序单进程执行；全程 **未出现 E004 Ambiguous callable symbol**（0 假阳性）。

## ② 逐件裁决表（40 件）

| 序号 | 组件名 | 类别 | 裁决 | 错误码 | 归因 |
|---|---|---|---|---|---|
| 1 | `FB_DL_GearHobAxialShiftSeq` | DL_Motion | **PASS** | — | rc=0，零 error 节点；同文件 ENUM 自足（L1 曾误报，见 §4.1） |
| 2 | `FB_DL_HoneHeadExpansionSeq` | DL_Motion | **PASS** | — | rc=0，零 error 节点；同文件 ENUM 自足（L1 曾误报，见 §4.1） |
| 3 | `FB_DL_ElectrolyzerStackPurgeSeq` | DL_Process | **PASS** | — | rc=0，零 error 节点；同文件 ENUM 自足（L1 曾误报，见 §4.1） |
| 4 | `FB_DL_SputterTargetBurnInSeq` | DL_Process | **PASS** | — | rc=0，零 error 节点；同文件 ENUM 自足（L1 曾误报，见 §4.1） |
| 5 | `FC_DL_GearModuleFromCpCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 6 | `FC_DL_GearAddendumCircleCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 7 | `FC_DL_GearRootCircleCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 8 | `FC_DL_GearBaseCircleCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 9 | `FC_DL_GearSpanMeasurementCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 10 | `FC_DL_GearToothThicknessCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 11 | `FC_DL_GearBacklashAllowCalc` | DL_Algo | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 12 | `FC_DL_GearContactRatioCalc` | DL_Algo | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 13 | `FC_DL_GearUndercutLimitCalc` | DL_Algo | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 14 | `FC_DL_HoneCrosshatchAngleCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 15 | `FC_DL_HoneStonePressureCalc` | DL_Algo | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 16 | `FC_DL_GrindWheelPeripheralSpeedCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 17 | `FC_DL_GrindSpecificEnergyCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 18 | `FC_DL_BoreRoundnessCalc` | DL_Algo | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 19 | `FC_DL_BoreCylindricityCalc` | DL_Algo | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 20 | `FC_DL_PolishPadPressureCalc` | DL_Algo | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 21 | `FC_DL_DeburrBrushSpeedCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 22 | `FC_DL_SurfaceRoughnessRzFromRaCalc` | DL_Algo | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 23 | `FC_DL_ElectrolyzerH2RateCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 24 | `FC_DL_ElectrolyzerCellVoltageCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 25 | `FC_DL_ElectrolyzerEfficiencyHHVCalc` | DL_Algo | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 26 | `FC_DL_ElectrolyzerKohConcCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 27 | `FC_DL_FuelCellStoichAirCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 28 | `FC_DL_FuelCellWaterBalanceCalc` | DL_Algo | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 29 | `FC_DL_H2PurgeIntervalCalc` | DL_Algo | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 30 | `FC_DL_H2LeakRateCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 31 | `FC_DL_ElectrolyzerStackThermalCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 32 | `FC_DL_SputterDepositionRateCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 33 | `FC_DL_SputterTargetUtilCalc` | DL_Algo | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 34 | `FC_DL_EpitaxyGrowthRateCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 35 | `FC_DL_CvdFilmStressCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 36 | `FC_DL_FilmSheetResistanceCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 37 | `FC_DL_DepositionUniformityCalc` | DL_Algo | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 38 | `FC_DL_PlasmaPowerDensityCalc` | DL_MathData | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 39 | `FC_DL_VacuumPumpdownTimeCalc` | DL_Algo | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |
| 40 | `FC_DL_WaferThermalBudgetCalc` | DL_Algo | **PASS** | — | rc=0，零 error 节点；无跨件额外依赖 |

**输出口径说明**：错误码列 `—` 表示 RuSTy `--check` 返回 rc=0 且输出中无任何 `error[E0xx]` 节点，属「实编译通过」，不是「未检」。

- `dep_rounds=0`（40/40）：每件只依赖 22 个接口/标准桩，无一件需按 Unknown type 回溯拉取他件定义 → **每件自足，CI 编译顺序无隐式依赖**。
- 同文件自带 `TYPE`（ENUM）的 4 件：`FB_DL_GearHobAxialShiftSeq`、`FB_DL_HoneHeadExpansionSeq`、`FB_DL_ElectrolyzerStackPurgeSeq`、`FB_DL_SputterTargetBurnInSeq`，均已由 RuSTy 实编译确认类型可解析。
- 单件耗时 0.26 ~ 0.35s（min / avg / max），无 TIMEOUT（阈值 120s）件。

## ③ 负向对照（证明闸能 FAIL，非空过）

方法与主裁决**完全同一代码路径**（`l2_check.check_one`，jobs=1，同一 STUB + 同一 22 桩依赖），仅额外截获原始 clang 格式输出以取行号。三条对照均如预期 FAIL，跑完即删除临时目录 `_negctl/`。

| 对照（临时件） | 实测码 | 行号 | 实测消息 | 裁决 |
|---|---|---|---|---|
| 临时件 1：`INTERFACE` 内写 `PROPERTY`（接口段语法） | **E006** | L3 | `Missing expected Token KeywordEndInterface` | **FAIL** |
| 临时件 2：正文语句先于 `METHOD` 声明（METHOD 位置错 / 未声明先实现） | **E007** | L7 | `Unexpected token: expected expression but found METHOD` | **FAIL** |
| 临时件 3：调用无任何声明与桩的外部函数（桩缺声明） | **E048** | L6 | `Could not resolve reference to DL_NoStubDeclaredFunc` | **FAIL** |
| 变异 A：真实通过件正文首条语句删分号 | **E007** | L134 | `Unexpected token: expected KeywordSemicolon but found 'xCmdMove := FALSE'` | **FAIL** |
| 变异 B：真实通过件正文引用未声明标识符 | **E048** | L127 | `Could not resolve reference to bUndeclaredProbe` | **FAIL** |

**对照结论**：E006 / E007 / E048 三类缺陷**全部被闸判 FAIL**（rc=1，exit code 1），闸的否决能力成立；三条临时件随即删除（`_negctl/` 目录已确认不存在）。

**复现用最小样本（已删除，按内容可复跑）**

```iecst
(* 1) E006 *)  INTERFACE C1_IProp
                PROPERTY Value : REAL
                END_PROPERTY
                END_INTERFACE

(* 2) E007 *)  FUNCTION_BLOCK C2_MethPos
                VAR b : BOOL; END_VAR
                b := TRUE;            (* 正文语句出现在 METHOD 之前 -> 位置错 *)
                METHOD M
                VAR_INPUT END_VAR
                END_METHOD
                END_FUNCTION_BLOCK

(* 3) E048 *)  FUNCTION_BLOCK C3_StubMissing
                VAR f : REAL; END_VAR
                f := DL_NoStubDeclaredFunc(1.0);   (* 无声明、无桩 *)
                END_FUNCTION_BLOCK
```

### 3.1 关键发现：任务书给出的错误码映射已过期（工具链文档缺陷，非代码缺陷）

任务书要求「E006 = 接口未知类型」「E007 = METHOD 未声明先实现」。实测 RuSTy 真实码位如下，**以实测为准**：

| 缺陷类 | 任务书假设 | RuSTy 实测码位 | 证据 |
|---|---|---|---|
| 未知类型（`x : DL_NoSuchType`） | E006 | **E052** `Unknown type: DL_NoSuchType` | 补充探测件 |
| 未知 FB 类型（`inst : FB_DoesNotExist`） | E006 | **E052** `Unknown type: FB_DoesNotExist` | 补充探测件 |
| 缺 token 类（缺分号 / 缺 END_INTERFACE） | E006 | **E006** `Missing expected Token ...` | 对照 1 |
| METHOD 位置错 / 正文先于声明 | E007 | **E007** `Unexpected token: expected expression but found METHOD` | 对照 2 |
| 未声明标识符 / 桩缺声明 / 未声明 METHOD 调用 | E048 | **E048** `Could not resolve reference to ...` | 对照 3、变异 B |
| 实参个数不符 | —（未列出） | **E032** `this POU takes 2 arguments but 1 argument was supplied` | 补充探测件 |
| 重复声明 | —（未列出） | **E004** `a: Duplicate symbol.` | 补充探测件 |

→ 闸的否决能力已由 3 条指定对照 + 2 条变异对照实测证明；但**错误码字典需按上表勘误**。建议同步给 L1 `dl_gate.py` 的码段对照表与后续轮次报告模板，否则会出现「码位对不上」的误判争议。

### 3.2 额外加固：变异对照（证明 40 个 PASS 不是空过）

把已通过的真实件 `FB_DL_GearHobAxialShiftSeq.st`（319 行）复制到临时目录做单点变异：

| 变异 | 注入点 | 实测 | 行号 |
|---|---|---|---|
| A 删正文首条语句分号 | 末个 `END_VAR` 之后 | **FAIL E007** `Unexpected token: expected KeywordSemicolon but found xCmdMove := FALSE` | L134 |
| B 正文引用未声明标识符 | 末个 `END_VAR` 之后 | **FAIL E048** `Could not resolve reference to bUndeclaredProbe` | L127 |

原文件双跑仍 PASS（首跑 + 无缓存复核）→ 同一文件「改坏即 FAIL、不改即 PASS」，排除「文件未被真正解析」的空过嫌疑。另已单独验证：目标路径不存在时 RuSTy 直接报 `path ... does not exist` 硬错，不存在「文件被静默跳过当通过」的通路。

## ④ 工具链自愈与异常记录

| 项 | 状态 | 说明 |
|---|---|---|
| `stub_fix.py --full` | **未执行（有意）** | 40 件零失败，无「桩缺声明类批量失败」，不触发自愈；遵守「不许以此为由整批豁免」的口径 |
| 接口桩模式 | 生效 | `_iface_stubs/` + `_all_types.st` 通路，可用 22 / 排除 0 |
| `.iface_cache.json` | 首跑命中；复核从零重建 | 复核 `use_cache=False` 重建耗时 2.9s（good=22 / exc=0），两跑结论完全一致 |
| 并行 | **全程 jobs=1** | 未用 `--jobs>1`、未用 xargs；无 E004 假阳性 |
| TIMEOUT | 0 件 | 阈值 120s，最慢件 0.35s |
| 源文件改动 | **0 字节** | 未修改任何 `.st`（40 件 mtime 均停在 02:34–02:50，早于本轮跑批）；临时对照件全在 `_Staging_Raw` 内且已删除 |
| 工具本身异常 | 无故障 | 仅 2 处已知工具缺口，见下 |

### 4.1 已知工具缺口（记录挂账，不影响本轮裁决）

1. **L1 检查器不索引「同文件 TYPE 块」**：主控预筛 `_gate_MANUAL.json` 对 `FB_DL_GearHobAxialShiftSeq` 报 10 条 `DECL_UNKNOWN_TYPE`（`E_DL_HobShiftState`、`TON`、`R_TRIG`），经核为**误报**：该 ENUM 在同一文件 L46 以 `TYPE ... END_TYPE` 自声明；`TON`/`R_TRIG` 属 IEC 标准件，`iec_std_stub.st` 已声明；L2 实测 rc=0 佐证。建议给 `dl_gate.py` 加「同文件 TYPE/ENUM 先行登记」，否则每轮 4 个带内嵌 ENUM 的 FB 都会刷假 WARN（R88 命中 4 件）。
2. **`INTERFACE` 内 `PROPERTY` 是 RuSTy 硬缺口**（实测 E006 `Missing expected Token KeywordEndInterface`），正是 `iface_stub_gen.py` 降级桩存在的根因。本轮 40 件全为 FB/FC，无 `I_DL_*` 目标，故 **EXEMPT 计数 = 0**：无一件需要走「编译器不支持合法 IEC 语法」的豁免通道，同时也没有把任何真错误报成 EXEMPT。

## ⑤ 90% 阈值

通过率 100.0% ≥ 90%，**不触发 🔴 低于 90% 标记**。

## ⑥ 裁决与放行

- **verdict = PASS**：40 件全部可入库，`blocking: []`，注册脚本可写 registry。
- **FAIL = 0**：无需回派编码席，无需隔离。
- **EXEMPT = 0**：无豁免件。
- 挂账项（不阻断入库，请主控排本轮修）：§3.1 错误码字典勘误、§4.1 L1 同文件 TYPE 误报。

**数据可复现性**：本报告全部数字取自 `_r88_raw.json`（逐件 rc / first_error / 耗时）与 `_r88_negctl.json`（对照实测码 / 行号），由 `_r88_driver.py`、`_r88_negctl_run.py` 生成，本文件由 `_r88_report.py` 渲染，复跑命令见 §①。

---

## 返修件复裁（第 2 次召唤）

> 背景：上一轮 40/40 PASS 后审校席判出 3 条 BLOCK，主控改源修复。旧 PASS 对改动件失效，本节为重出裁决。
> 口径：严格串行 `jobs=1`，逐件 `cd C:/Library && python _tools/l2_check.py <file>`；不做负向对照（上一轮已做）；不改源码。

### ⑦ 三件复裁表

| # | 组件 | L2 裁决 | 错误码 | 行号 | 修复有效性核验（源码级） |
|---|---|---|---|---|---|
| 1 | `DL_Motion/FB_DL_HoneHeadExpansionSeq.st` | **PASS** | 无（rc=0，编译器零诊断） | — | ✅ 段 10 结构已正确：L288–289 两命令先默认断 → L290–292 按状态置 `xExpandCmd` → L293–300 CASE ELSE（L298–299）**只清 `xRetractCmd`**，不再覆盖 `xExpandCmd`。涨开相/保压相（eExpand/eDwell）与缩回相（eRetract）为互斥状态，故两命令仍互斥；L301–305 中止段独占覆盖（`xExpandCmd:=FALSE`、`xRetractCmd:=(_uAbortStage=2)`）优先级正确。原「涨开命令恒不输出」缺陷已消除。 |
| 2 | `DL_Process/FB_DL_ElectrolyzerStackPurgeSeq.st` | **PASS** | 无（rc=0，编译器零诊断） | — | ✅ ①L170 已补 `fLeakDropBarPerMin` 非有限闸并入 `_bSigBad`（复用既有 3F02）；②L233、L263 两处判据均为 `NOT (fLeakDropBarPerMin <= fLeakLimitBarPerMin)`，欠序比较在 NaN 时为 FALSE → NOT → TRUE → 判超限，fail-closed 成立。③额外确认无残留宽松路径：L169 若 `fLeakLimitBarPerMin` 本身为 NaN，`NaN<=DL_EPS` 为 FALSE 不被 _bCfgBad 捕获，但落到 L233 同样 fail-closed 判 3F03，仍不会「NaN 判合格」。 |
| 3 | `DL_MathData/FC_DL_GearSpanMeasurementCalc.st` | **PASS** | 无（无错误码，FC 件） | — | ✅ L50 已改 `TRUNC(fTeeth*fPressureDeg/180.0 + 1.0)`。全有效域穷举（z=5…200 步进 1 × α=10.05…29.95 步进 0.05）与 `ROUND(z·α/180+0.5)` 不一致数 **0**；标准表 z=20/30/40 → **3/4/5** 与旧式 2/3/4 对比，确认原式少算 1 齿且已修正。类型链无隐患：`fK`、`nSpanTeeth` 均 REAL（L15/L21），`TRUNC` 返回 REAL，无 REAL→INT 隐式转换风险；L51–53 保留 k≥1 饱和，L66 保留 `k<z` 域闸。 |

**三件 L2 复核（--no-cache 重建接口预筛）**：三件均 PASS=1 FAIL=0，与缓存跑结论一致，排除缓存掩弊。

### ⑧ 40 件回归确认（机检，不计入裁决）

```
python _tools/l2_check.py --jobs 1 <r88_targets.json 全 40 件>
→ 接口预筛: 可用 22 / 排除 0 | 并行 1 进程
→ PASS=40 FAIL=0 TOTAL=40   (exit 0)
```

- **回归 PASS = 40 / 40**，FAIL=0，EXEMPT=0 —— 修复未波及其他件，与上一轮结论一致。
- 源码零改动佐证：跑批前后 40 件 md5 全等，**变动 0 件**（基线 `_r88b_baseline.json`）。

### ⑨ 口径与保留意见（重要，勿省）

1. **L2 PASS 不等于修复有效**：三件修复前**同样可编译**（上一轮 40/40 PASS 已含此三件），故 L2 对「逻辑缺陷型」修复不具区分力。上表第 6 列是我另做的**源码核验 + 数值穷举**，与 L2 结论是两件事，不得混算。
2. **L3 向量门 = 未覆盖**：`_TESTS/` 下无此三件向量（现有仅 `README.md`）。按三层门禁模型，L3 未跑即**不算通过**，本轮裁决范围仅到 L2。建议主控补向量：①珩磨头两命令互斥与中止段 A 不退刀；②吹扫检漏 NaN 输入判 3F03/3F02 而非放行；③跨齿数 z=20/30/40 及 z<5 边界。
3. **新错误码：无**。三件所用码均落在既有码段内（`0B01–0B08`、`0B11`；`3F01–3F09`、`3F81`、`3F82`），修复点 ② 复用既有 `3F02`，未新开码段、无跨件冲突。
4. **verdict = PASS（L2 层）**，`blocking: []`；`l3.status = not-covered`。

**数据可复现性**：本节数字出自 `_r88b_raw.json`（逐件 rc/错误码/修复锚点/回归统计）与 `_r88b_baseline.json`（md5 基线），复跑命令即上列两条。
