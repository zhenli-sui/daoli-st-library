# S4 编译闸门官 · R101 初裁报告

- 轮次：**R101**　时间：2026-12-01 04:21　裁决席位：**S4 编译闸门官（一票否决）**
- 待裁件：40 件（`r101_targets.json`，DL_MathData/DL_Algo/DL_Device/DL_Motion/DL_Process）
- 工具：L1 `dl_gate.py` 逐件 40 次；L2 `l2_check.py --no-cache --jobs 1`（RuSTy 1.0.8 `plc.exe --check`）

## 一、逐件裁决表

| 序号 | 名称 | 复杂度 | 行数 | L1 | L2 | L3 | 裁决 | 错误码 | 建议动作 |
|---:|---|---:|---:|:--:|:--:|:--:|:--:|:--:|---|
| 1 | FC_DL_RovingHankCountCalc | 1 | 113 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 2 | FC_DL_RingSpindleSpeedCalc | 1 | 119 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 3 | FC_DL_CardingSliverWeightCalc | 1 | 115 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 4 | FC_DL_WeavingWeftDensityCalc | 1 | 118 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 5 | FB_DL_SliverCardingFeedCtrl | 2 | 225 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 6 | FB_DL_RingFrameYarnBreakWatch | 2 | 169 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 7 | FB_DL_CreelYarnTensionCtrl | 2 | 228 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 8 | FB_DL_LoomLetOffTensionCtrl | 2 | 235 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 9 | FB_DL_RingSpinningDoffCycleSeq | 4 | 269 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 10 | FB_DL_LoomWeavePatternChangeoverSeq | 3 | 319 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 11 | FC_DL_StarchSlurryBaumeCalc | 1 | 106 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 12 | FC_DL_StarchLiquefactionDeCalc | 1 | 123 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 13 | FC_DL_SaccharificationSugarBalanceCalc | 1 | 126 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 14 | FC_DL_GlucoseSyrupBrixCompCalc | 2 | 112 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 15 | FC_DL_StarchSlurryFinenessCalc | 1 | 110 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 16 | FB_DL_StarchJetCookerTempCtrl | 2 | 213 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 17 | FB_DL_GlutenSeparatorFeedCtrl | 2 | 228 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 18 | FB_DL_SyrupEvaporatorLevelCtrl | 2 | 252 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 19 | FB_DL_StarchSaccharificationBatchSeq | 4 | 317 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 20 | FB_DL_GlucoseIonExchangeRegenSeq | 3 | 301 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 21 | FC_DL_CableStrandingLayLengthCalc | 1 | 123 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 22 | FC_DL_CableConductorResistanceCalc | 1 | 119 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 23 | FC_DL_CableInsulationWallCalc | 1 | 112 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 24 | FC_DL_CableArmoringWirePitchCalc | 1 | 117 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 25 | FB_DL_CablePayoffTensionCtrl | 2 | 253 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 26 | FB_DL_CableTapingHeadSyncCtrl | 2 | 235 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 27 | FB_DL_CableSheathCrossheadTempCtrl | 2 | 253 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 28 | FB_DL_CableAccumulatorLoopCtrl | 2 | 251 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 29 | FB_DL_CableSheathLineStartupSeq | 4 | 296 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 30 | FB_DL_CableSizeChangeoverSeq | 3 | 314 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 31 | FC_DL_MdfFiberResinRatioCalc | 1 | 113 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 32 | FC_DL_MdfMatDensityCalc | 1 | 115 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 33 | FC_DL_MdfHotpressCureFactorCalc | 2 | 130 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 34 | FC_DL_MdfBoardThicknessDevCalc | 2 | 169 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 35 | FB_DL_MdfMatformerMatHeightCtrl | 2 | 231 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 36 | FB_DL_MdfPrepressBeltTrackingCtrl | 2 | 222 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 37 | FB_DL_MdfSanderDustExtractCtrl | 2 | 195 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 38 | FB_DL_MdfCoolingStarWheelCtrl | 2 | 169 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 39 | FB_DL_MdfHotpressCycleSeq | 4 | 298 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |
| 40 | FB_DL_MdfResinRecipeChangeoverSeq | 3 | 340 | PASS | PASS | 未执行 | **PASS** | — | 入库（交 S0 注册） |

> L3 列全为「未执行」：`dl_gate.py --numeric` 在本机 argparse 中**不存在**（`grep -n numeric dl_gate.py` 0 命中，`_tools/vector_runner.py` 亦不存在）。按纪律不虚报、不伪造数值回代结论。

## 二、统计（必须分层）

| 层 | 结果 | 说明 |
|---|---|---|
| **L1 文本闸** | **40/40 PASS** | 逐件 `--json-out`，0 BLOCK / 0 MAJOR；MINOR 仅 VER_HEADER/DECL_WARN 类，不阻断 |
| **L2 编译闸** | **40/40 PASS** | `--no-cache --jobs 1` 串行真编译，rc 全 0，无 rc=97 |
| **L3 数值闸** | **0/40 未执行** | 工具缺口（见上），不计入分母 |

**综合：PASS=40　FAIL=0　EXEMPT=0　未验证=0　总 40**

**通过率：L1 40/40 = 100.0% ｜ L2 40/40 = 100.0% ｜ 综合 40/40 = 100.0%**（综合通过率分母 40，全部为真编译通过件，无桩替代、无缓存命中、无未编译件混入）

### 首错码分布

**空**（40 件首错码全为空，即无编译器报错）。负向对照首错码分布：E006×2 / E007×2 / E048×1。

## 三、负向对照（闸是否活着）

| 投毒品 | L1 判定 | L2 判定 | 命中 |
|---|---|---|---|
| P1_missing_END_METHOD | BLOCK SYN_CROSS_END | FAIL E006 | 双闸命中 |
| P2_undeclared_symbol | BLOCK F_DECL_MISSING | FAIL E048 | 双闸命中 |
| P3_missing_END_IF | BLOCK SYN_CROSS_END | FAIL E006 | 双闸命中 |
| P4_missing_END_VAR | BLOCK SYN_STRAY_END+SYN_UNCLOSED | FAIL E007 | 双闸命中 |
| P5_single_token_pollution | **PASS（漏）** | FAIL E007 | L2 兜住 |

- **L1 命中 4/5**；**L2 命中 5/5**；**L1+L2 复合 5/5**。
- 缺口定性：L1 `dl_gate.py` 自研 tokenizer 只做结构/红线/声明三件事，**无表达式语法栈**，故 `fOut := fIn +;`（悬空算符）漏检。该缺口由 L2 真编译 `E007 expected expression but found ;` 100% 兜住，不构成入库风险，但**必须记入 dl_gate 回归集缺口**（建议：表达式栈或直接声明「单 token 污染归 L2 独管」）。

## 四、重点风险点复核（按 S3 交办）

| 风险点 | 复核方法 | 结论 |
|---|---|---|
| 遗留 `RETURN` 早退导致出口冻结 | 40 件 `grep -n '\bRETURN\b'` | **0 命中**，40 件全部为「不早退 + `_bFault` 累加 + 段尾单点出口闸」范式，无出口冻结残迹 |
| #29 全角 `）` 作注释终结符 | 注释开闭计数 + 全角括号定位 | **已修**：`(*`188 / `*)`188 配平，`//` 0 处，全文 `）` 仅出现在 `(* *)` 注释正文内，无注释吞行；L1 无 R4_NESTED_COMMENT / SYN_UNCLOSED |
| #33 线性温度等效 `CF=t(1+k·ΔT)` | 只判编译合法性 | **编译合法**（L2 PASS）。域闸 `ABS(fPlatenTemp-fTempRef) > MHC_DT_MAX` 已把 \|ΔT\|>60℃ 判 `_bFault`，与声明适用域自洽；算法优劣不在本席裁决范围 |
| #21 `SQRT` 内核属主 | 40 件内 `grep SQRT` | **唯一**：仅 `FC_DL_CableStrandingLayLengthCalc` L91 出现（含属主声明 L11），其余 39 件 0 命中，属主口径未破 |

## 五、证据强度自证（防「空转绿灯」）

1. **耗时**：40 件串行 `--no-cache` 合计 **13.0s**（含 22 个接口依赖预筛重建）。无任何单件 <1s 且 FAIL 的 PATH_NOT_FOUND 形态；rc 分布 **{0: 40}**，无 97/98/99。
2. **突变试验**：对 #21 施加两处单点突变 —— `SQRT→__SQRTX`、`_fLay→_fLay2` —— 两件均被拒（`E048 Could not resolve reference`）。证明 plc.exe 是**逐件读文件真解析**，不是按文件名空转放行。
3. **串行纪律**：全程 `--jobs 1`，无 E004 假阳性；`--no-cache` 强制重建接口预筛，无缓存命中冒充验证。
4. **一次操作事故（留痕）**：首轮批调用因我用 shell 传参时 args 文件 CRLF 残留 `\r`，40 件全 FAIL 且 `first_error` 全空（rc=1，0.12s/件）。该结果**已作废、未计入任何统计**，改用 Python 直传绝对路径重跑得 40/40 PASS。记录在此以免后人误读 `_l2_all.json` 的中间版本。

## 六、系统性发现

1. **L1 无表达式语法能力（1 件实证）**：单 token 污染漏检。建议 `dl_gate.py` 增加最小表达式栈（算符后必须跟操作数），或正式在人格文件里声明「表达式级污染归 L2 独管」，二选一，避免口径漂移。
2. **L3 工具缺口连续 4 轮未闭合**：`dl_gate.py --numeric` 名实不符（`_r100_retro.py`/`_r100_evo.py` R786 已挂 P0）。本轮 40 件含除法/系数的件（#1~#4、#11~#15、#21~#24、#31~#34 共 19 件）**全部无量化回代**，量纲/量级不符无法在本闸暴露 → 建议 S0 将 R786 提级，否则 S4 的「L3 一票否决」条款形同虚设。
3. **接口预筛 22/22 可用、排除 0**：说明本轮无 PROPERTY/METHOD 硬缺口污染，接口降级桩无「未验证件」产出，`unverified=0` 口径干净。

## 七、交办

- **S0**：40 件按本裁决**准予入库**（L1+L2 双绿、无豁免、无未验证）。**但 L3 未执行**，涉及除法/系数的 19 件请挂「L3 待回代」标签，不得在 MANUAL 中声称已过数值闸。
- **S6**：本轮**零派单**（FAIL=0）。
- **S4 下轮**：若 L3 工具仍未落地，本席将在每轮报告中重复标注该缺口，不代签。

---
S4 编译闸门官 · R101 初裁　证据：`S4_EVIDENCE_R101.json`　明细：`_l1/*.json`、`_l2_all.json`、`_l2_poison.json`、`_neg_l1.json`
