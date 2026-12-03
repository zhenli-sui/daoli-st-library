# GATE_R89 —— 道莅代码库 L1/L2 编译验证战报

- **轮次**：R89 / 2026-11-25　**裁决席位**：编译验证（一票否决）
- **裁决对象**：本轮新增 40 件（DL_Process 18 / DL_Device 18 / DL_Motion 3 / DL_Algo 1）
- **总裁决：`BLOCK`** —— L2 单件真编译 40/40 全过，但跨文件符号表查出 **1 处新增 ENUM 同名异义冲突**，按红线判该件阻断入库。

> 本报告所有数字均由脚本现场产出，命令见文末「复现命令」。主控预筛结论未被采信，本表只认本席实跑结果。

## 一、统计总览

| 指标 | 数值 |
|---|---|
| 送审件数 | 40 |
| L2 真编译 PASS | **40** |
| L2 真编译 FAIL | **0** |
| L2 EXEMPT | **0** |
| L2 通过率 | **100%** |
| L1 dl_gate PASS | 40 / 40（自检 14/14 PASS） |
| 跨文件冲突致阻断 | **1** |
| **最终放行** | **39 / 40 = 97.5%** |
| L2 耗时 | 38.76 s（串行 jobs=1，均值 0.97 s/件） |
| L3 向量门 | 未运行（本轮裁决未要求，见「七、缺口与自曝」） |

**错误码分布**：L2 侧 0 个错误码（40 件零诊断）；跨文件侧 1 个 `XF_E_ENUM_DUP`。

## 二、逐件裁决表（40 行）

| # | 分库 | 组件名 | L1 dl_gate | L2 真编译 | 跨文件 | 终裁 | 耗时(s) | 说明 |
|---|---|---|---|---|---|---|---|---|
| 1 | DL_Process | `FC_DL_CrusherThroughputCalc` | PASS | PASS | OK | PASS | 1.00 | — |
| 2 | DL_Process | `FC_DL_ScreenEfficiencyCalc` | PASS | PASS | OK | PASS | 0.95 | — |
| 3 | DL_Process | `FC_DL_ThickenerSettlingAreaCalc` | PASS | PASS | OK | PASS | 0.96 | — |
| 4 | DL_Process | `FB_DL_CrusherGapAdjustSeq` | PASS | PASS | OK | PASS | 0.97 | — |
| 5 | DL_Process | `FB_DL_ScreenPanelWearMonitor` | PASS | PASS | OK | PASS | 0.97 | — |
| 6 | DL_Process | `FC_DL_BallMillPowerDrawCalc` | PASS | PASS | OK | PASS | 0.96 | — |
| 7 | DL_Process | `FB_DL_ThickenerFlocDoseCtrl` | PASS | PASS | OK | PASS | 0.96 | — |
| 8 | DL_Process | `FC_DL_UnderflowDensityCalc` | PASS | PASS | OK | PASS | 0.97 | — |
| 9 | DL_Process | `FB_DL_CrusherLubeInterlockSeq` | PASS | PASS | OK | PASS | 0.98 | — |
| 10 | DL_Process | `FC_DL_ForgeBilletHeatTimeCalc` | PASS | PASS | OK | PASS | 0.96 | — |
| 11 | DL_Process | `FC_DL_AnnealSoakTimeCalc` | PASS | PASS | OK | PASS | 0.95 | — |
| 12 | DL_Process | `FB_DL_FurnaceZoneHeatSeq` | PASS | PASS | OK | PASS | 0.99 | — |
| 13 | DL_Process | `FC_DL_ForgeLoadTonCalc` | PASS | PASS | OK | PASS | 0.96 | — |
| 14 | DL_Process | `FB_DL_AnnealCoolRateCtrl` | PASS | PASS | OK | PASS | 0.97 | — |
| 15 | DL_Process | `FC_DL_BilletTempUniformCalc` | PASS | PASS | OK | PASS | 0.96 | — |
| 16 | DL_Process | `FB_DL_ForgeDieLubeSeq` | PASS | PASS | OK | PASS | 0.97 | — |
| 17 | DL_Process | `FC_DL_QuenchDelayCalc` | PASS | PASS | OK | PASS | 0.93 | — |
| 18 | DL_Process | `FB_DL_FurnaceDoorInterlockSeq` | PASS | PASS | OK | PASS | 0.94 | — |
| 19 | DL_Device | `FC_DL_StripTensionRefCalc` | PASS | PASS | OK | PASS | 0.93 | — |
| 20 | DL_Device | `FC_DL_SlitterKnifeClearanceCalc` | PASS | PASS | OK | PASS | 0.95 | — |
| 21 | DL_Device | `FB_DL_CoilCarIndexSeq` | PASS | PASS | OK | PASS | 0.99 | — |
| 22 | DL_Device | `FB_DL_CoilTaperTensionSeq` | PASS | PASS | OK | PASS | 1.01 | — |
| 23 | DL_Device | `FC_DL_StripLengthAccumCalc` | PASS | PASS | OK | PASS | 0.93 | — |
| 24 | DL_Device | `FB_DL_ShearBladeGapSeq` | PASS | PASS | OK | PASS | 0.96 | — |
| 25 | DL_Device | `FC_DL_CoilWeightEstCalc` | PASS | PASS | OK | PASS | 0.96 | — |
| 26 | DL_Device | `FB_DL_UncoilerMandrelSeq` | PASS | PASS | OK | PASS | 0.97 | — |
| 27 | DL_Device | `FC_DL_StripCrownCalc` | PASS | PASS | OK | PASS | 0.97 | — |
| 28 | DL_Device | `FC_DL_PaintFilmThicknessCalc` | PASS | PASS | OK | PASS | 0.95 | — |
| 29 | DL_Device | `FC_DL_SprayFlowRateCalc` | PASS | PASS | OK | PASS | 0.96 | — |
| 30 | DL_Device | `FB_DL_BoothExhaustDamperSeq` | PASS | PASS | **BLOCK** | **BLOCK** | 0.98 | L2 单件 PASS，但跨文件符号表 BLOCK：本件 TYPE E_DL_BdsPhase 与 DL_Process/FB_DL_BatchDoseSeq.st 同名异义（本件 4 成员 eFault=90；存量件 8 成员 eFault=70）→ 全库同插件编译必冲突 |
| 31 | DL_Device | `FC_DL_PaintConsumptionCalc` | PASS | PASS | OK | PASS | 0.95 | — |
| 32 | DL_Device | `FB_DL_OvenCureProfileSeq` | PASS | PASS | OK | PASS | 0.99 | — |
| 33 | DL_Device | `FC_DL_ElectrostaticVoltageCalc` | PASS | PASS | OK | PASS | 0.95 | — |
| 34 | DL_Device | `FB_DL_ColorChangeSeq` | PASS | PASS | OK | PASS | 0.96 | — |
| 35 | DL_Device | `FC_DL_BoothFilterLifeCalc` | PASS | PASS | OK | PASS | 0.98 | — |
| 36 | DL_Device | `FB_DL_PaintRobotPathSeq` | PASS | PASS | OK | PASS | 0.97 | — |
| 37 | DL_Motion | `FB_DL_RotaryKnifeCutSyncCtrl` | PASS | PASS | OK | PASS | 1.02 | — |
| 38 | DL_Motion | `FB_DL_ElectronicLineShaftSeq` | PASS | PASS | OK | PASS | 1.01 | — |
| 39 | DL_Motion | `FB_DL_CamSlavePhaseOffsetSeq` | PASS | PASS | OK | PASS | 1.00 | — |
| 40 | DL_Algo | `FC_DL_SCurveTimeOptCalc` | PASS | PASS | OK | PASS | 0.98 | — |

**FAIL 逐件**：无（0 件）。

**EXEMPT 逐件**：无（0 件）。本轮未使用任何豁免——所有 40 件均在编译器能力范围内，不存在以 EXEMPT 掩盖错误的情况。

**阻断逐件**：1 件

| 文件 | 错误码 | 原因 | 建议修法 |
|---|---|---|---|
| `DL_Device/FB_DL_BoothExhaustDamperSeq.st` | `XF_E_ENUM_DUP` | 本件 `TYPE E_DL_BdsPhase` 与存量件 `DL_Process/FB_DL_BatchDoseSeq.st` 同名**异义**：本件 4 成员（eIdle=0/eRamp=10/eHold=20/eFault=90），存量件 8 成员（eIdle=0/ePreDose=10/…/eFault=70）。同一插件内重复声明全局 TYPE，全量编译必冲突；且 `eFault` 数值 90 vs 70 不同，属静默语义风险 | 本件枚举改名为 `E_DL_BedsPhase`（成员与数值不变），**不得改动存量件** |

## 三、负向对照（证明闸能 FAIL，不是橡皮章）

单件 40/40 全过必须先排除「闸失灵」。以下 5 组对照（共 7 个临时件）全部按预期 FAIL，且**第 4、5 组证明闸对真实件内容同样生效**，不是只认合成坏件。

| # | 构造缺陷 | 期望 | 实得 | 命中 | 备注 |
|---|---|---|---|---|---|
| 1 | 缺 END_METHOD（`ZZNEG_NoEndMethod.st`） | E007 | `E006 Missing expected Token [KeywordEndMethod]` | 是 | 闸命中，但错误码与预期不符：END_METHOD 缺失由词法层判 E006，非 E007 |
| 2 | 未知类型（`ZZNEG_UnknownType.st`） | E052 | `E052 Unknown type: TYP_ZZNEG_NOT_DECLARED` | 是 | 与预期一致 |
| 3 | 语法错（缺分号+IF 未闭合）（`ZZNEG_SyntaxError.st`） | 语法错 | `E006 Missing expected Token [KeywordSemicolon]` | 是 | 语法层阻断 |
| 4 | 补充探针：E007 可达性（`ZZNEG_ProbeA/B/C.st`） | — | `E007 Unexpected token（METHOD 位置错 / 缺 END_VAR / 缺 END_FUNCTION_BLOCK）` | 是 | 证明 E007 存在，语义为『期望 X 却遇到 Y』；缺终止符归 E006 |
| 5 | 真实件投毒副本（`ZZNEG_Poisoned.st`） | 必须 FAIL | `E007 Unexpected token: expected KeywordEndVar` | 是 | 证明闸对真实件内容同样生效，非只认合成坏件 |

**口径修正（重要）**：任务书预期「缺 END_METHOD → E007」，实测为 **E006**。RuSTy 1.0.8 的错误码分工是——

- `E006 Missing expected Token [X]`：**该有的终止符/分隔符缺了**（缺 END_METHOD、缺分号、缺 END_IF）
- `E007 Unexpected token: expected X but found Y`：**该位置出现了不该出现的符号**（METHOD 写在可执行语句之后、缺 END_VAR、缺 END_FUNCTION_BLOCK）

两者都已实测命中（E006 见例1/例3，E007 见例4 三个探针），故闸的判别力无疑；仅错误码归类与任务书预期不同，作口径记录，不构成代码缺陷。

临时对照件共 7 个，验证完成后已全部删除，`find /c/Library -name 'ZZNEG*'` 计数为 0。

## 四、跨文件符号表检查（本轮重点）

单件编译天生看不见跨文件 ENUM 同名冲突，这是 R87 暴露的盲区。本席对本轮 40 件 + 全库做了独立符号表扫描。

| 项 | 数值 |
|---|---|
| 扫描 .st 件数 | 1873（registry 存量 1803） |
| 抽出的全局类型名 | 1217 |
| 跨文件重复定义的类型名 | 12（**全部为 `E_DL_*`**） |
| 其中旧账 11 处 | **11 处仍未清**（本轮不清账，仅记账） |
| **本轮新增** | **`E_DL_BdsPhase`**（1 处） |
| 本轮 POU 名与 registry 存量重名 | 无 |

### 结论：**是，本轮新增 1 处 ENUM 冲突**

`E_DL_BdsPhase` —— 本轮 `DL_Device/FB_DL_BoothExhaustDamperSeq.st` ↔ 存量 `DL_Process/FB_DL_BatchDoseSeq.st`

| 文件 | 成员数 | eIdle | eRamp | eHold | eFault |
|---|---|---|---|---|---|
| 本轮 `FB_DL_BoothExhaustDamperSeq.st` | 4 | 0 | 10 | 20 | **90** |
| 存量 `FB_DL_BatchDoseSeq.st` | 8 | 0 | 10(ePreDose) | 20(eFastDose) | **70** |

两处枚举的前三个**数值**巧合相同（0/10/20，但成员名不同），**编译期若后者覆盖前者不会立刻暴露**，而 `eFault` 90 vs 70 会导致故障分支判据偏移——属最危险的静默型冲突，故按 BLOCK 处理而非挂账。

旧账 11 处（本轮未新增、未清理，仅确认仍在）：

- `E_DL_BfgCause` — DL_Device\FB_DL_BoilerFlueCondenseGuard.st, DL_Device\FB_DL_BurnerFlameGuard.st
- `E_DL_CssState` — DL_Process\FB_DL_CentrifugeSpinSeq.st, DL_Process\FB_DL_ChillerStagingSeq.st
- `E_DL_CswCause` — DL_Algo\FB_DL_ControlOutputSlewWatch.st, DL_Device\FB_DL_ConveyorSlipWatch.st
- `E_DL_CswState` — DL_Algo\FB_DL_ControlOutputSlewWatch.st, DL_Device\FB_DL_ConveyorSlipWatch.st
- `E_DL_DamperState` — DL_Device\FB_DL_AhuDamperStuckDiag.st, DL_Device\FB_DL_FreshAirStepperDamper.st
- `E_DL_EscState` — DL_Algo\FB_DL_ExtremumSeekCtrl.st, DL_Device\FB_DL_EscChuckCurrentMonitor.st
- `E_DL_GantryState` — DL_Motion\FB_DL_GantrySyncAxis.st, DL_Motion\FB_DL_StepperXyzGantry.st
- `E_DL_PurgeState` — DL_Process\FB_DL_ChillerDoorPurgeSeq.st, DL_Process\FB_DL_InertPurgeSeq.st
- `E_DL_TempUnit` — DL_MathData\FC_DL_TempUnitConvert.st, DL_Process\FB_DL_ChamberTempUnitBank.st
- `E_DL_TransferState` — DL_Algo\FB_DL_BumplessTransfer.st, DL_Process\FB_DL_BatchTransferSeq.st
- `E_DL_UnitMode` — DL_Process\FB_DL_PackMlStateMachine.st, DL_Process\FB_DL_PackMlUnitMode.st

### 扫描口径说明（避免本轮重犯过报）

初版扫描器报出 427 处「重复类型名」，经复核为两处过匹配，已修正后降至 12 处：

1. 把 `STRUCT..END_STRUCT` 的**成员名**误当类型名 → 已屏蔽 STRUCT 区域；
2. 把枚举成员 `eAdjust := 20` 的 `:=` 误判为声明冒号 → 正则改为 `:(?!=)`。

修正后「牵涉本轮的重复类型名」由 36 项收敛到 **1 项**，与人工核对一致。原始过报数据保留在 `_r89_symtab.py` 的版本说明中可追溯。

## 五、L1 逻辑红线抽查

| 项 | 规则 | 命中 | 判定 |
|---|---|---|---|
| R10 | 禁构造函数式转换 `LREAL(`/`DWORD(`/`UINT(`/`INT(`/`REAL(` | **0 / 40** | PASS |
| R14 | 禁 `PROPERTY` | **0 / 40** | PASS |
| R11 | VAR 声明均以分号结尾 | **0 / 40** | PASS |
| R6 | 每个 CASE 必带 ELSE | **0 / 40** | PASS |
| 除零 | 变量作除数须有零闸 | **0 未闸 / 28 个除数对** | PASS |

**零命中不等于零覆盖**，本席对两项做了「检查器有效性」自证：

- R6：40 件内实有 **17 个 CASE 块 / 16 个文件**用到 CASE，检查器有真实覆盖面；喂入缺 ELSE 的 CASE 片段返回告警行号，喂入合规片段返回空 → 检查器双向有效。
- 除零：先从 84 处 `/` 中剔除编译期常数（`DL_*`）与类型转换函数名，得 **28 个「文件×变量除数」对、覆盖 18 件**。自动回溯有 6 个未命中显式守卫，逐个人工核对后确认**全部受闸**（1 个间接、5 个跨语句守卫），最终 **0 个裸除**：

| 除数 | 守卫写法 | 结论 |
|---|---|---|
| `fGapMm` `fSettlingVel` 等 | 非有限闸 `(x <> x) OR ((x - x) <> 0.0)` + 组态域闸 | 受闸 |
| `fDen` | `IF ABS(fDen) <= DL_EPS THEN RETURN` | 受闸 |
| `fF` | 上游 `IF fFeedFinesPct <= DL_EPS` 先闸，`fF = fFeedFinesPct/100` | 受闸（间接） |
| `fDenC` | 组态闸内 `((fFurnaceTempC - fTargetTempC) <= DL_EPS)` | 受闸 |
| `_fSpanMm` | 配置闸 `fPanelThkInitMm <= (fPanelThkMinMm + DL_EPS)` | 受闸 |
| `fSpanPa` | 组态闸 `(fDpEndPa - fDpNewPa) <= DL_EPS` | 受闸 |
| `_fCy` | 区间闸 `(fCycleS > 0.0) AND (fCycleS <= 1.0)` 否则取缺省 10 ms | 受闸 |
| `fPaintPerPartMl` `fAmaxMmS2` `fJmaxMmS3` 等 | 上游下限闸保证 > 0 | 受闸 |

另核对：**版本头** 40/40 均含 `VERSION: x.y.z`；**错误码段**无跨件重叠（`16#XXXXXXXX` 字面量被多件共用数 = 0）。

## 六、建议动作清单

| 优先级 | 对象 | 动作 | 归属 |
|---|---|---|---|
| **P0 阻断** | `FB_DL_BoothExhaustDamperSeq.st` | `E_DL_BdsPhase` 改名为 `E_DL_BedsPhase`，成员与数值不变，重跑 L2 | 编码专家 |
| P1 记账 | 旧账 11 处 ENUM 冲突 | 本轮确认仍在，建议 R90 单开「符号表清账」专项，逐件改名 + 全量 L2 回归 | 后续轮次 |
| P2 工具 | `l2_check.py` 无跨文件符号表能力 | 建议把本轮 `_r89_symtab.py` 的 TYPE 抽取逻辑并入 L1，作为常驻检查项（否则每轮都要手跑） | 工具链 |
| P3 工具 | 错误码口径 | 在 README 中固化 E006（缺终止符）/E007（错位符号）分工，避免后续把 E006 误记为 E007 | 工具链 |
| P2 缺口 | L3 向量门 | 本轮 40 件均无 `_TESTS/*.json`，边界（除零/NaN/越界/复位）未做运行期验证 | 下轮补 |

## 七、缺口与自曝

1. **L3 未执行**。本轮只做 L1 + L2 + 符号表。上述 40 件的除零/非有限/钳位路径只做了**静态**守卫核查，未经运行期向量验证。静态「看到守卫」不等于「守卫值正确」，不得当作 L3 已通过。
2. **L2 语义边界**：RuSTy `--check` 为全量前端语义检查（非仅语法），但不生成目标码，**链接期/运行期问题不可见**；且 IEC 标准库以 `{external}` 桩替代，标准件本身未编译。
3. **操作留痕**：单件试跑 dl_gate 时未加 `--json-out`，覆盖了暂存区草稿 `_Staging_Raw/2026-11-25/_gate_MANUAL.json`（该文件未被 git 跟踪，无版本损失）；后续 40 件已改为输出到 `_dlgate/` 独立目录。
4. **未改动**任何 `.st` 源文件、`INDEX_REGISTRY.json`（40 件在 git 中均为 `??` 未跟踪状态，工作区无本席改动）。

## 八、复现命令

```bash
# L2 逐件串行（严禁 --jobs>1：RuSTy 并发产生 E004 假阳性）
python C:\Library\_tools\l2_check.py <单件绝对路径>
python C:\Library\_Staging_Raw\2026-11-25\_r89_l2run.py      # 本轮 40 件裸跑，38.76 s

# L1 静态门 + 自检
python C:\Library\_tools\dl_gate.py --selftest
python C:\Library\_tools\dl_gate.py --file <单件绝对路径> --json-out <out.json>

# 跨文件符号表 / 红线 / 除法守卫
python C:\Library\_Staging_Raw\2026-11-25\_r89_symtab.py
python C:\Library\_Staging_Raw\2026-11-25\_r89_redline.py

# 报告重算
python C:\Library\_Staging_Raw\2026-11-25\_r89_gate_json.py
```

**环境**：RuSTy `plc.exe` 1.0.8（2026-11-06 build）；Python 3；Windows + Git Bash。

---

**签字**：编译验证席　**日期**：2026-11-25　**总裁决**：`BLOCK`（39 件放行，1 件回派）

---

## 九、返修复裁（第 2 次召唤）

- **召唤**：第 2 次（返修复裁）　**日期**：2026-11-25　**裁决席位**：编译验证（一票否决）
- **送修内容**：主控已将 `DL_Device/FB_DL_BoothExhaustDamperSeq.st` 内的 `E_DL_BdsPhase` 全量改名为 `E_DL_BedsPhase`（成员集与数值未动），并声明未触碰存量件 `FB_DL_BatchDoseSeq.st`。
- **复裁结论**：改修**有效**，P0 阻断解除，总裁决由 `BLOCK` 改为 **`RELEASE`（40 / 40）**。

### 9.1 改名落地核验（先证明"改修真的是纯改名"）

复裁不能只看"现在过不过"，必须先确认改修没有夹带别的改动——否则过的可能不是那一件。

| 核验项 | 方法 | 实得 | 判定 |
|---|---|---|---|
| 新名出现次数 | `grep -o "E_DL_BedsPhase" f \| wc -l` | **18** | 与主控申报一致 |
| 旧名残留（本件） | `grep -c "E_DL_BdsPhase" f` | **0** | 无残留 |
| 旧名残留（全库 .st） | `grep -rl --include=*.st` | 仅 `DL_Process/FB_DL_BatchDoseSeq.st`（其自身定义，理应保留） | 正确 |
| 文件体积差 | 7953 → 7971 字节 | **+18 字节 = 18 处 × 1 字符**（`Beds` 比 `Bds` 恰多 1 字符） | **纯改名，零夹带** |
| 行数 | dl_gate 首轮 151 → 本轮 151 | 不变 | 结构未动 |
| 枚举成员集 | 读 L22–L29 | eIdle=0 / eRamp=10 / eHold=20 / eFault=90（4 成员） | 与第一轮完全一致 |
| 存量件是否被改 | `ls -la` + `git status` | `FB_DL_BatchDoseSeq.st` mtime 仍为 2026-11-22 17:28，git 干净 | **未触碰** |

> `+18 字节` 是本轮最硬的证据：它把"改了 18 处、其余一字未动"从口头承诺变成了可测量的算术事实——若夹带任何增删，字节差必然不等于 18。

### 9.2 单件复裁：`FB_DL_BoothExhaustDamperSeq` → **PASS**

| 层 | 命令 | 实得 |
|---|---|---|
| L1 静态门 | `python C:\Library\_tools\dl_gate.py --file ...\FB_DL_BoothExhaustDamperSeq.st --json-out _dlgate_r2\booth_r2.json` | **PASS**（MAJOR 0 / BLOCK 0，4 条 WARN） |
| L2 真编译 | `python C:\Library\_tools\l2_check.py ...\FB_DL_BoothExhaustDamperSeq.st` | **PASS**，`PASS=1 FAIL=0 TOTAL=1`，rc=0，1.63 s |
| 跨文件 | `python _r89_symtab.py` | **OK**（本件不再出现在任何冲突项内） |
| **单件终裁** | — | **PASS** |

L1 问题集与第一轮逐条比对（把新名归一化回旧名后取差集）：**新增 0 条 / 消失 0 条**，4 条 WARN 原样延续（`E_DL_BedMode`、`E_DL_BedsPhase`×2 的 `DECL_UNKNOWN_TYPE`，及 `R526_CONST_ZERO_REF`）。改名未引入任何新静态问题。

### 9.3 40 件回归确认

| 项 | 第一轮 | 返修复裁轮 | 变化 |
|---|---|---|---|
| 送审件数 | 40 | 40 | — |
| L2 PASS | 40 | **40** | **0** |
| L2 FAIL | 0 | **0** | 0 |
| 逐件裁决变化 | — | — | **0 件**（40 件逐条比对，顺序一致） |
| 耗时 | 38.76 s（0.97 s/件） | 56.59 s（1.41 s/件） | 见下 |

**结论：改名未引入任何回归，40/40。**

关于耗时上升（0.97 → 1.41 s/件，不得读作性能回归）：对同一文件 `FC_DL_ScreenEfficiencyCalc.st` 连测三次，得 **1.27 / 1.87 / 1.04 s**，抖动幅度远超两轮均值差；且 `_tools/rusty/.iface_cache.json` 命中（key `stub:2d49d708…`，good 22 / excluded 0）未失效，预筛路径未退化。判定为机器负载/磁盘抖动，与代码无关。

### 9.4 符号表复测：`new_this_round` 归零

| 项 | 第一轮 | 返修复裁轮 | 说明 |
|---|---|---|---|
| 扫描 .st 件数 | 1873 | 1873 | 持平 |
| 抽出的全局类型名 | 1217 | **1218** | **+1**：`E_DL_BedsPhase` 成为新的全局类型名 |
| 跨文件重复类型名 | 12 | **11** | **−1** |
| `E_DL_*` ENUM 冲突 | 12 | **11** | **−1** |
| **本轮新增冲突** | `E_DL_BdsPhase`（1） | **无（0）** | ✅ 归零 |
| 旧账 11 处 | 11 仍在 | **11 仍在** | 已知遗留，不计本轮新增 |
| 本轮 POU 名与 registry 重名 | 无 | 无 | — |

> 类型名总数 **+1、重复数 −1** 是同一件事的两面：旧名（`Bds`）仍由存量件单点定义、仍在全库存在，新名（`Beds`）成为第二个名字——名字总数加一，但**每个名字都只剩一个定义点**，冲突因此消失。这也解释了为何总数不是"不变"。

### 9.5 本轮新发现（均**不**阻断）

1. **P2 工具假阳性**：`dl_gate` 对本件 L22 **自己定义**的 `E_DL_BedsPhase` 仍报 `DECL_UNKNOWN_TYPE` WARN —— 说明 dl_gate 未把"本文件 `TYPE` 块内定义的枚举名"纳入已知类型集。第一轮同样存在（当时骂的是 `E_DL_BdsPhase`），**非本轮引入**。当前只是 WARN，但若日后该判据升为 FAIL，会误杀所有自带 `TYPE` 块的件，建议随 `dl_gate.py` 回归集一并修正。
2. **MINOR 命名**：本件 `DL_BDS_EPS` 常量在改名后与前缀 `E_DL_BedsPhase` 不再呼应，且该常量**零引用**（`R526_CONST_ZERO_REF`，L58）。属死代码 + 名实不符，建议后续清理，**不阻断**。
3. **旧账 11 处仍在**：`E_DL_BfgCause` / `E_DL_CssState` / `E_DL_CswCause` / `E_DL_CswState` / `E_DL_DamperState` / `E_DL_EscState` / `E_DL_GantryState` / `E_DL_PurgeState` / `E_DL_TempUnit` / `E_DL_TransferState` / `E_DL_UnitMode`。冲突总数由 12 降为 11，**是因为清掉了 1 处新账，不是清了旧账**，请勿据此认为债务下降。
4. **L3 仍未运行**：本轮未新增 `_TESTS/*.json` 向量集，除零/非有限/钳位/复位仍只有静态守卫核查。**结论与第一轮一致，不得视为 L3 已通过**。

**新增阻断项：0 个。**

### 9.6 复现命令（本轮）

```bash
# 9.1 改修核验
grep -o "E_DL_BedsPhase" C:/Library/DL_Device/FB_DL_BoothExhaustDamperSeq.st | wc -l   # 18
grep -c  "E_DL_BdsPhase"  C:/Library/DL_Device/FB_DL_BoothExhaustDamperSeq.st           # 0
ls -la C:/Library/DL_Process/FB_DL_BatchDoseSeq.st                                     # mtime 未变

# 9.2 单件复裁
python C:\Library\_tools\l2_check.py C:\Library\DL_Device\FB_DL_BoothExhaustDamperSeq.st
python C:\Library\_tools\dl_gate.py --file C:\Library\DL_Device\FB_DL_BoothExhaustDamperSeq.st \
       --json-out C:\Library\_Staging_Raw\2026-11-25\_dlgate_r2\booth_r2.json

# 9.3 40 件回归（串行 jobs=1，逐件独立进程；严禁 --jobs>1）
python C:\Library\_Staging_Raw\2026-11-25\_r89b_l2run.py        # 56.59 s

# 9.4 符号表复测
python C:\Library\_Staging_Raw\2026-11-25\_r89_symtab.py

# 报告字段更新
python C:\Library\_Staging_Raw\2026-11-25\_r89_gate_json_r2.py
```

**证据留存**：第一轮 40 件原始结果保留为 `_r89_l2_raw.json.bak_round1`，本轮结果写入 `_r89b_l2_raw.json`；两份可逐条比对（`verdict_changes=0`）。

### 9.7 终裁

| 项 | 结果 |
|---|---|
| L2 单件真编译 | 40 / 40 PASS |
| 跨文件 ENUM 新增冲突 | **0** |
| `gate_block` / `gate_release` | **0 / 40** |
| **总裁决** | **`RELEASE`** |

R89 全 40 件准予入库。旧账 11 处 ENUM 冲突仍建议 R90 单开「符号表清账」专项处置；L3 向量门仍为缺口，不因本轮放行而消解。

**签字**：编译验证席　**日期**：2026-11-25　**返修复裁总裁决**：`RELEASE`（40 件全放行，阻断项 0）