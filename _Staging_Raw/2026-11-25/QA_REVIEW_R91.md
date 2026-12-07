# QA_REVIEW_R91 — 独立审校与去重报告（全量 40 件）

轮次 R91 / 2026-11-25 / 审校席：QA & Dedup（独立，不参与规划）
范围：`r91_targets.json` 全量 40 件（非抽样）· 12 项定向扫查 + 三道去重
基线：GATE_R91.json（L2 40/40 PASS，L3 向量门 not-run）

## 一、12 项定向扫查表

| # | 扫查项 | 命中 | 证据（文件:行号） | 分级 |
|---|---|---|---|---|
| 1 | 非有限闸是否闸断实值通路（R19） | 2 | FB_DL_LyoShelfTempRampCtrl:239 / FB_DL_JiggerBatchRecipeSeq:387 | **BLOCK** |
| 2 | 判据同源（R24，禁先 LIMIT 后判） | 0 | 40 件均「段3 原始值 `_f*Raw*` → 段4 判据 → 段5 才 LIMIT」；入参零改写（全库 0 处 `fXxx :=` 赋入参），如 FC_DL_KilnBypassRatioCalc:82/87/98 | PASS |
| 3 | 冷启动安全初值（R25，含 0.0 直穿） | 0 | 命令位全由状态导出且故障侧 `AND (NOT _bFault)`：FB_DL_TireCurePressSeq:354-363、FB_DL_JiggerBatchRecipeSeq:378-393、FB_DL_GrateCoolerStartupSeq:332-336（未开篦床即 0.0 指令） | PASS |
| 4 | 除零闸（每个分母） | 0 | 41 处分母全部有闸：FB_DL_TireCureBlowdownWatch:166 `ABS(fExpectKgPerAct*INT_TO_REAL(_iAccumAct)) > DL_EPS`（防 `_iAccumAct=0`）；FC_DL_LyoIceVaporPressureCalc:78；FC_DL_PreheaterStageEfficiencyCalc:74；FC_DL_LyoChamberLeakRateCalc:68 | PASS |
| 5 | 物理域钳制与越域判定 | 1 | FC_DL_GrateCoolerBedResistanceCalc:110-115 xValid 未含穿孔风速上限，L119 静默钳 100 m/s 后仍 `xValid=TRUE`（与 FC_DL_PreheaterCyclonePressureCalc:80 口径分裂） | MINOR |
| 6 | 量纲一致性 | 0 | 每件文件头有「量纲自证」段；R91 新增 DL_PCT/DL_SEC_PER_H/DL_PA_PER_KPA 折算因子全部显式常量；`fClinkerOutC` 式减法两侧同量纲（FC_DL_GrateCoolerClinkerTempCalc:94） | PASS |
| 7 | 状态机完整性（全态+ELSE+定时器门控+故障可解除） | 0 | 10 个 FB 全部 CASE 带 ELSE 兜底（非法相 ID 码 16#0091_xxxx8），迁移均 `tonXxx.Q AND 反馈` 双门控（FB_DL_TireCurePressSeq:317/326），故障相复位路径可达（:332 `rtReset.Q AND (NOT xFault) AND _bFinOk AND _bCfgOk`） | PASS |
| 8 | TON/R_TRIG 无条件周期刷新（R7） | 0 | 87 处实例全在 CASE 之前无条件调用，如 FB_DL_TireCureBlowdownWatch:125-127 | PASS |
| 9 | 输出单点赋值（R26） | 0 | 全部走「分支内 RETURN 早退 + 段尾单点映射」或「中间量 + 段尾出口」；命令位无名多处写（FB_DL_TireCurePressSeq:353 段7、FB_DL_JiggerBatchRecipeSeq:377 段8） | PASS |
| 10 | 周期入参（R21）与合理性钳位 | 0 | FB_DL_LyoShelfTempRampCtrl:105-109 `_bCycleBad` 拦 NaN/Inf 与 (0.001,10.0] 外值→缺省 0.1 s + 信息码 0091_0212；FB_DL_TireCureMoldTempWatch:188 分母为已钳 `_fCycleUseS` | PASS |
| 11 | 注释与可读性（R5） | 13 | 见缺陷清单 MINOR-1（13 处 `_eState/_eStatePrev` 声明行仅中文半边） | MINOR |
| 12 | 跨文件符号（R17 命名法） | 0 | 新增 10 个 ENUM 全部 `E_DL_{Gcs/Lyo/Tcs/Jbs}*` 族前缀：`E_DL_GcsStartupState`/`E_DL_LyoVacuumPullState`/`E_DL_TcsPressState`/`E_DL_JbsBatchState` 等，命名法一致，0 冲突（复核闸席结论成立） | PASS |

## 二、三道去重（全量 40 件）

| 道 | 方法 | 原始命中 | 排除假阳后判重 | 说明 |
|---|---|---|---|---|
| 1 名称 | 规范化后与 1,882 在册名精确比对 + difflib≥0.90 | 0 | **0** | 放宽到 0.82 仅 1 对近邻：`JiggerLiquorRatioCalc`↔`DyeLiquorRatioCalc`=0.821（见存疑清单，已判非重复） |
| 2 签名指纹 | (VAR_INPUT 名+类型) 序列 + (VAR_OUTPUT 名+类型) 序列 | 17 桶 | **0** | 17 条命中**全部**落在「全 REAL 入参 + 同数量输出」桶（如 `FC_DL_LyoChamberLeakRateCalc` 与 15 件同桶），按 R90 已知假阳规则整体排除；非全 REAL 桶 0 命中 |
| 3 语义同义 | 输入语义 + 输出语义 + 算法三要素 | 0 拒收 | **0** | 4 对重点候选逐对比对，全部判「非重复」（见下） |

### 道 3 逐对裁决（含理由）

| 本轮件 | 在册比对件 | 三要素比对 | 裁决 |
|---|---|---|---|
| FC_DL_JiggerLiquorRatioCalc | FC_DL_DyeLiquorRatioCalc | 输入 `(V, m, Lo, Hi)` vs `(kg, 浴比, 现有量, 流量)`；输出 `fRatioLkg/fDevLkg`（V÷m 反算浴比）vs `fTotalL/fAddL/fAddMin`（kg×浴比正算液量）；算法反向 | **非重复**（同族对偶量，输入输出契约无交集；文件头 L7-9 已自证） |
| FC_DL_MercerShrinkageCalc | FC_DL_SinterShrinkageCalc | 前者经纬密度比→收缩率（4 入 5 出）；后者烧结密度比→线收缩+模具尺寸（3 入 4 出）；量纲与行业约束全不同 | **非重复** |
| FC_DL_DyeExhaustionCalc | FC_DL_MolassesExhaustionCalc | 前者 `(C0−C1)/C0`（吸光度/浓度）；后者糖蜜纯度差（fMassePurityPct）；同输出名 `fExhaustPct` 但算法与输入语义不同 | **非重复**（建议入库后加 function_tags 区分，避免下次误判） |
| FB_DL_JiggerBatchRecipeSeq | FB_DL_DyeBatchRecipeSeq | 前者 21 入/11 出，按 7 相步序（进布→进液→升温→保温→降温→水洗→出布）由离散反馈推进；后者 17 入/12 出，分段配方执行（`afSegTarget/atSegHold/anSegDose`+`bDoseAck`） | **非重复，存疑放行**（同「染批」域，需总监复议） |

## 三、缺陷清单

| 分级 | 文件:行号 | 现象 | 建议改法 |
|---|---|---|---|
| **BLOCK** | FB_DL_LyoShelfTempRampCtrl:239 | 故障侧 `fSetpointC := fActualC`。`fActualC` 即非有限闸的**污染源本身**：PT100 断线/超量程 → `fActualC=NaN` → `_bFinOk=FALSE` → `_bFault` 锁存 → 出口仍取 `fActualC`，**NaN 直穿 `fSetpointC` 进入温控回路 SP**，下游 PID 偏差恒 NaN，加热/冷却执行器输出不确定（可能全开）。属 R19「闸只写判据不闸通路」同型，与近 3 轮 BLOCK 同类。 | 故障侧改双支：<br>`IF _bFault THEN`<br>`  IF _bFinOk THEN fSetpointC := fActualC;   (* 仅有限值才回落实测 *)`<br>`  ELSE fSetpointC := 0.0; END_IF        (* 非有限：给安全常数 *)`<br>`ELSE fSetpointC := _fSpC; END_IF`<br>（行为在 NaN 工况变更 → 不就地修，挂 R92） |
| **BLOCK** | FB_DL_JiggerBatchRecipeSeq:387 | 同一型：故障侧 `fTempSpC := fTempC`，`fTempC=NaN` 时 NaN 直穿温度设定值出口；且 L372-375 内部兜底 `_fSpC := fTempC`（仍为 NaN）后再 `LIMIT`，对 NaN 无定义，兜底链全断。 | 同上：故障侧先判 `_bFinOk`，非有限时 `fTempSpC := 0.0`；L372 兜底改为 `_fSpC := DL_T_SPAN` 之外的有限缺省（如 `0.0`）而非 `fTempC`，避免「回落源=污染源」。 |
| MINOR | 13 处声明行（见下） | `_eState/_eStatePrev` 等内部状态量声明行仅有中文注释，缺英文半边（R5）。逐条：FB_DL_GrateCoolerStrokeWatch:80、FB_DL_GrateCoolerStartupSeq:106/107、FB_DL_LyoShelfTempRampCtrl:75、FB_DL_LyoPressureRiseTestSeq:95、FB_DL_LyoVacuumPullSeq:105、FB_DL_TireCureMoldTempWatch:84、FB_DL_TireCureBlowdownWatch:83、FB_DL_TireCurePressSeq:134/135、FB_DL_MercerCausticConcWatch:77、FB_DL_JiggerBatchRecipeSeq:133/134 | 各补 ` / <English>`；`FC_DL_OverflowDyeFlowCalc:58` 经复核为工具误报（英文半边 `Pi [-]`），维持豁免，闸席结论成立。 |
| MINOR | FC_DL_GrateCoolerBedResistanceCalc:110-115 | `xValid` 判据未含穿孔风速上限，`fOpenVelMs` 在 L119 被静默钳到 100 m/s 后 `xValid` 仍可能为 TRUE；同类件 FC_DL_PreheaterCyclonePressureCalc:80 把「风速超上限」判 `xValid=FALSE`，族内口径分裂。 | 段4 增一条 `AND (_fOpenVelRawMs <= DL_VEL_HI_MS)`，与预热器件对齐。 |

**就地修记录**：无。两条 BLOCK 的修复都会改变 NaN 工况下的输出行为，超出 R333 例外（行为零变更）范围，按纪律挂 R92。

## 四、挂账清单（R92 优先级序）

1. FB_DL_LyoShelfTempRampCtrl:239 NaN 直穿（BLOCK，安全侧）
2. FB_DL_JiggerBatchRecipeSeq:387 + 372 兜底源=污染源（BLOCK，安全侧）
3. **同族观察项**：上述两件为同型（<3 件，未触发扩面复审），建议 R92 对全部 10 个 FB 增设机检锚点——「故障侧 REAL 输出的右值不得为非有限闸的被检入参本身」。
4. FC_DL_GrateCoolerBedResistanceCalc 风速上限判据补齐
5. R5 13 处英文半边
6. **L3 向量门 40 件均无用例**：入库前必须补 `_TESTS/<Name>.json`，否则本轮 40 件仍属「仅语法+人工审校」放行。

## 五、存疑放行（供总监复议）

- **FB_DL_JiggerBatchRecipeSeq ↔ FB_DL_DyeBatchRecipeSeq**（语义相邻，正文相似度 0.772/0.811）：两者均为「染批」域状态机，输入输出契约与相数完全不同（7 相步序 vs 分段配方）。判定**有效变体**，但建议总监确认是否需合并为「步序 + 配方」两层。
- **FC_DL_JiggerLiquorRatioCalc ↔ FC_DL_DyeLiquorRatioCalc**：判**非重复**（正向算液量 vs 反向算实际浴比），建议入库时给前者加 `liquor-ratio-actual` 标签，防止后续再被误判。
- 闸席 L3 not-run 属流程缺口，非本件缺陷，但影响入库节奏。

## 六、总计

- 审校 40/40 件；BLOCK **2**、MAJOR **0**、MINOR **14**（含 R5 13 处 + 口径 1 处）、PASS **24** 件
- 三道去重：d1=0、d2=0（17 桶全为全 REAL 假阳）、d3=0 → **拒收建议 0 件**，存疑放行 3 条
- 本轮严重缺陷率（BLOCK/总）= 5.0%，集中在「非有限值闸的故障侧回退源 = 污染源」这一新变体，已转为机检规则候选。
