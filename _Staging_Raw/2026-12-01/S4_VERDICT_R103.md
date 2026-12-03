# S4_VERDICT_R103 ｜ 编译闸门官裁决书

- 席位：S4 编译闸门官（dlf-gatekeeper）／产线 LINE-A ／ WS-04-GATE
- 班次/工单：SH-R103 ／ WO-R103
- 对象：44 件新增件（DL_Motion 20 / DL_Algo 10 / DL_Process 10 / DL_Base 4）
- 权限边界：**只裁决，不改任何业务代码**；本席未修改、未新建、未删除任何 `.st` 文件

## 一、结论（分层报，不合并）

| 层 | 工具 | 通过/总数 | 失败 | 备注 |
|---|---|---|---|---|
| L1 静态门 | `dl_gate.py`（本席自跑，`--selftest` 先 PASS） | **44 / 44** | 0 | BLOCK 0 / MAJOR 0；MINOR、WARN 不阻断 |
| L2 真编译门 | `l2_check.py --no-cache --jobs 1` | **44 / 44** | 0 | 墙钟 16.26 s，单件 0.370 s，rc=0 |
| L3 向量门 | `vector_runner` | **0 / 44**（未执行） | — | `C:\Library\_TESTS` 内本批 0 件向量；**本轮 PASS 不构成运行期行为认证** |

**综合裁决：PASS 43 件 ／ FAIL 1 件 ／ EXEMPT 0 件（分母 44，无剔除、无豁免）**

## 二、L2 独立复裁（本席实跑，不采信自述）

```
python C:\Library\_tools\l2_check.py <44 个绝对路径> --no-cache --jobs 1 \
       --out C:\Library\_Staging_Raw\2026-12-01\_l2_R103_S4.json
→ 接口预筛: 可用 22 / 排除 0 | 并行 1 进程 | 缓存 重建
→ PASS=44 FAIL=0 TOTAL=44 ；rc=0 ；墙钟 16.26 s ；单件 0.370 s
```

- 与主控 `44/44 PASS，15.7 s` **一致**，差异在测量口径（16.26 s 含解释器启动与 22 个接口桩重建），非结果差异。
- **过程如实披露**：本席第一次 CLI 调用曾得到 `PASS=1 FAIL=43`。查明为**本席调用侧缺陷**——路径清单经 `tr` 换行转空格时残留 CR（`...\r`），43 个目标路径带 `\r` 后不存在，plc.exe 静默 rc=1、stderr 为空。改用 Python 直传 argv 后 44/44 PASS。**该次 43 FAIL 系工具链误用，不得计入任何统计，也不得据以指控主控。**
- 未使用 `--jobs>1`；缓存已用 `--no-cache` 强制重建（`缓存 重建` 已见输出）。

### 负向对照（闸是否空转）

| # | 投毒方式 | 变异生效 | L2 捕获 | 错误码 |
|---|---|---|---|---|
| 1 | `no_end_if`（删首个 END_IF） | 是 | **命中** | E006 Missing expected Token |
| 2 | `undeclared_symbol`（END_VAR 后插入未声明符号赋值） | 是 | **命中** | E007 expected expression |
| 3 | `no_end_var`（删首个 END_VAR） | 是 | **命中** | E007 expected KeywordEndVar |
| 4 | `assign_token_poison`（首个 := 改 =>） | 是 | **命中** | E007 expected KeywordSemicolon |
| 5 | `no_end_method`（FC 内插入不闭合 METHOD） | 是 | **命中** | E001 Methods cannot be declared in a Function |

**负向对照命中率 5/5**，闸未空转。（副本写入 `_neg_s4/`，未触碰原文件）

## 三、AU-01 机检 61 条 MAJOR 逐条真伪判定

> 口径校正：主控报「MAJOR 38」实为**件数**；按码相加 `R19_EXIT_FROZEN 33 + R19_NF_UNGUARDED 17 + R21_NO_SAFE_INIT 11 = 61 条`，与本席机读 `_gate_R103.json` 完全一致。下表逐条覆盖 61 条。

| 件数 | 条数 | 真缺陷 | 误报 |
|---|---|---|---|
| 38（含 BLOCK 0） | 61 | **1** | **60** |

### DL_Motion/FC_DL_CasterOscWaveformCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L50 | 误报 | L101-102/L195/L200 | 段1 每拍把 afPosMm/afVelMms 全元素预置 0.0，故障侧只留预置值；fUpDownRatio 在 L195/L200 两处故障分支改写 DL_CWF_RATIO_SAFE |

### DL_Motion/FC_DL_CasterNegStripRatioCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L47 | 误报 | L93-95/L189-191/L196-198 | 段1 三出口预置 0.0，故障与出口污染两分支均再改写 0.0 |

### DL_Motion/FC_DL_CasterOscLeadRateCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L43 | 误报 | L82-84/L145-147/L152-154 | 段1 预置 0.0，两条故障分支逐出口改写 0.0 |

### DL_Motion/FC_DL_CasterMoldSlagFeedCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L45 | 误报 | L84-85/L146-147/L152-153 | 段1 预置 0.0，两条故障分支改写 0.0 |

### DL_Motion/FB_DL_CasterOscTableAxisLimit.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L58 | 误报 | L226-227/L232-233 | 段6 故障分支 fPosActMm/fVelActMms 改写 0.0；锁存分支改写 _fPosSpCl（该量已列入 _bFin L123 与 _bOutFin L202） |

### DL_Motion/FB_DL_CasterOscSyncGuard.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L51 | 误报 | L170-171/L176-177 | 硬故障分支改写 0.0；跳闸分支写意图量 _fSpeedTmp/_fDevPeak，二者已被段5 _bOutFin 过闸 |

### DL_Motion/FB_DL_CasterSecondaryWaterCtrl.st ｜ 判定 3 条（真缺陷 0 ／ 误报 3）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_NF_UNGUARDED | L45 | 误报 | L122-126 | FOR 1..DL_SWC_ZONE(=4) 内逐元素 (x<>x) OR ((x-x)<>0.0)，覆盖声明 [1..4] |
| 2 | R19_EXIT_FROZEN | L49 | 误报 | L211/L214/L221/L224 | 故障与联锁分支对 afWaterLmin 全 4 元素写 0.0、fTotalM3h 写 0.0；段1 L92-93 另有一次整表清零 |
| 3 | R21_NO_SAFE_INIT | L56 | 误报 | L90-95 | REAL[1..4] 无声明初值，但段1 每拍 FOR 1..DL_SWC_ZONE(=4) 全元素清 0.0，先于任何使用 |

### DL_Motion/FC_DL_CasterShellThicknessCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L45 | 误报 | L81-83/L146-148/L153-155 | 段1 预置 0.0，两条故障分支逐出口改写 0.0 |

### DL_Motion/FB_DL_CasterStartCastSeq.st ｜ 判定 2 条（真缺陷 0 ／ 误报 2）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_NF_UNGUARDED | L70 | 误报 | L181-185 | FOR 1..DL_CSS_ZONE(=8) 内逐元素双判，覆盖声明 [1..8] |
| 2 | R19_EXIT_FROZEN | L87 | 误报 | L393-394 | 故障裁决块把 fCastSpeedSp / fMoldOscFreqCpm 双双改写 0.0 |

### DL_Motion/FB_DL_CasterWidthRampSeq.st ｜ 判定 3 条（真缺陷 1 ／ 误报 2）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_NF_UNGUARDED | L66 | 误报 | L188-192 | FOR 1..DL_CWR_FACE(=4) 内逐元素双判，覆盖声明 [1..4] |
| 2 | R19_EXIT_FROZEN | L81 | **真缺陷** | L393（对比 L190-192 与 L139） | 故障侧 L393 把入参数组 afNarrowFacePos[_nIdx] 直接赋给实值出口 afNarrowFaceSp[_nIdx]；同一文件 L190-192 已判定该元素非有限并置 _bFin:=FALSE，故障分支随后仍把该 NaN 元素写进出口，覆盖了段1 L139 的 0.0 安全预置 → 出口未改写安全值（R19 第三集合漏闸） |
| 3 | R21_NO_SAFE_INIT | L89 | 误报 | L137-142 | REAL[1..4] 段1 每拍全元素清 0.0 |

### DL_Motion/FC_DL_SmtPlaceTactTimeCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L42 | 误报 | L73-74/L132-133/L138-139 | 段1 预置 0.0，两条故障分支改写 0.0 |

### DL_Motion/FC_DL_SmtTapeIndexCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L42 | 误报 | L70/L117/L124 | 段1 预置 0.0，两条故障分支改写 0.0 |

### DL_Motion/FC_DL_SmtPickDepthCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L42 | 误报 | L70-71/L129-130/L135-136 | 段1 预置 0.0，两条故障分支改写 0.0 |

### DL_Motion/FC_DL_SmtVisionOffsetCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L50 | 误报 | L88-90/L177-179/L184-186 | 段1 预置 0.0，两条故障分支逐出口改写 0.0 |

### DL_Motion/FB_DL_SmtMountHeadAxisLimit.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L62 | 误报 | L204-205/L210 | 故障分支写 DL_HAL_Z_SAFE / DL_HAL_TH_SAFE（安全位常量）；碰撞分支 θ 保持 _fThCmd（L71 已显式安全初值、仅正常分支推进） |

### DL_Motion/FB_DL_SmtFeederBankGuard.st ｜ 判定 5 条（真缺陷 0 ／ 误报 5）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L50 | 误报 | L201 | 故障分支对 afSlotRunHr 全 16 元素写 0.0 |
| 2 | R21_NO_SAFE_INIT | L56 | 误报 | L124 | BOOL 数组，默认 FALSE 即安全侧，且 L124 每拍无条件赋值后才进 TON |
| 3 | R21_NO_SAFE_INIT | L57 | 误报 | L125 | BOOL 数组，默认 FALSE 即安全侧，且 L125 每拍无条件赋值后才进 TON |
| 4 | R21_NO_SAFE_INIT | L58 | 误报 | L102/L112 | BOOL 数组，段2 首扫 L102 显式初值 FALSE，复位沿 L112 再清 |
| 5 | R21_NO_SAFE_INIT | L59 | 误报 | L103/L113 | BOOL 数组，段2 首扫 L103 显式初值 FALSE，复位沿 L113 再清 |

### DL_Motion/FC_DL_SmtStencilSqueegeeCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L49 | 误报 | L90-92/L165-167/L172-174 | 段1 预置 0.0，两条故障分支逐出口改写 0.0 |

### DL_Motion/FB_DL_SmtNozzleSwapSeq.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L78 | 误报 | L351 | 故障分支 fCarrierPosMm 改写 DL_SNS_POS_SAFE（回原点） |

### DL_Motion/FB_DL_SmtBoardMountSeq.st ｜ 判定 2 条（真缺陷 0 ／ 误报 2）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_NF_UNGUARDED | L74 | 误报 | L170-172 | FOR 1..DL_SBM_MARK(=8) 内逐元素双判，覆盖声明 [1..8] |
| 2 | R19_EXIT_FROZEN | L85 | 误报 | L383 | 故障分支 fBoardCycleS 改写 0.0；nPtDone 保留断点值是 R20 续贴语义要求 |

### DL_Algo/FC_DL_AsphaltGradationPassCalc.st ｜ 判定 3 条（真缺陷 0 ／ 误报 3）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_NF_UNGUARDED | L41 | 误报 | L102-104 | FOR 1..DL_AGC_SIEVE_MAX(=12) 内逐元素双判，覆盖声明 [1..12] |
| 2 | R19_NF_UNGUARDED | L42 | 误报 | L102-108 | 同一循环内逐元素双判，覆盖声明 [1..12] |
| 3 | R19_EXIT_FROZEN | L46 | 误报 | L227/L230-231/L238-241 | 故障分支 fGradationMod 写 0.0、afPassPct 全 12 元素写 0.0 |

### DL_Algo/FC_DL_AsphaltMarshallModulusCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L44 | 误报 | L79-80/L139-140/L145-146 | 段1 预置（模数 0.0／修正系数取中立 1.0），两条故障分支同值改写 |

### DL_Algo/FC_DL_AsphaltVoidParamCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L47 | 误报 | L80-82/L142-144/L149-151 | 段1 预置 0.0，两条故障分支逐出口改写 0.0 |

### DL_Algo/FC_DL_AsphaltBinderFilmCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L42 | 误报 | L76-77/L132-133/L138-139 | 段1 预置 0.0，两条故障分支改写 0.0 |

### DL_Algo/FB_DL_AsphaltBinderTankCtrl.st ｜ 判定 4 条（真缺陷 0 ／ 误报 4）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_NF_UNGUARDED | L48 | 误报 | L123/L126-127 | 在 _bFin 表达式内显式枚举 [1]/[2] 双判，覆盖声明 [1..2] |
| 2 | R19_NF_UNGUARDED | L49 | 误报 | L124/L128-129 | 同 _bFin 表达式显式枚举 [1]/[2] 双判 |
| 3 | R21_NO_SAFE_INIT | L60 | 误报 | L108-109 | REAL[1..2]，段1 显式 _afErr[1]:=0.0 / [2]:=0.0 |
| 4 | R21_NO_SAFE_INIT | L61 | 误报 | L110-111 | REAL[1..2]，段1 显式取中立位 DL_ABT_MID |

### DL_Algo/FB_DL_AsphaltHotBinGuard.st ｜ 判定 3 条（真缺陷 0 ／ 误报 3）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_NF_UNGUARDED | L47 | 误报 | L125-132 | 在 _bFin 表达式内显式枚举 [1..5] 双判，覆盖声明 [1..5] |
| 2 | R21_NO_SAFE_INIT | L60 | 误报 | L107-113 | REAL[1..5]，段2 首扫 FOR 1..DL_AHB_BINS(=5) 全元素显式 0.0 |
| 3 | R21_NO_SAFE_INIT | L61 | 误报 | L111/L148 | BOOL[1..5]，段2 首扫 FALSE + 段5 每拍 L148 先清 FALSE |

### DL_Algo/FC_DL_AsphaltMixTempWindowCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L55 | 误报 | L102-105/L207-210 | 段1 预置 0.0，段6 ELSE（不可信侧）四出口再改写 0.0 |

### DL_Algo/FB_DL_AsphaltMixDesignSeq.st ｜ 判定 2 条（真缺陷 0 ／ 误报 2）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_NF_UNGUARDED | L85 | 误报 | L188-195 | 在 _bFin 表达式内显式枚举 [1..4] 双判 |
| 2 | R19_NF_UNGUARDED | L86 | 误报 | L190-198 | 在 _bFin 表达式内显式枚举 [1..3] 双判 |

### DL_Process/FC_DL_AsuProductYieldCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L45 | 误报 | L73-75/L147-149 | 段1 预置 0.0，段6 ELSE 再改写 0.0 |

### DL_Process/FC_DL_AsuTraceImpurityCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L48 | 误报 | L82-84/L160-162 | 段1 预置 0.0，段6 ELSE 再改写 0.0 |

### DL_Process/FC_DL_AsuExpanderIsentropicCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L49 | 误报 | L83-85/L152-154 | 段1 预置 0.0，段6 ELSE 再改写 0.0 |

### DL_Process/FC_DL_AsuO2PurityCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L45 | 误报 | L76-78/L129-131 | 段1 预置 0.0，段6 ELSE 再改写 0.0 |

### DL_Process/FB_DL_AsuPerliteGuard.st ｜ 判定 2 条（真缺陷 0 ／ 误报 2）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_NF_UNGUARDED | L48 | 误报 | L120-133 | 在 _bFin 表达式内显式枚举 [1..8] 双判 |
| 2 | R19_NF_UNGUARDED | L50 | 误报 | L137 | 标量未列入 _bFin，但段4 域闸 (_bDom: >EPS 且 <=100) 对 NaN/±Inf 全部闭合（NaN 与任意量比较恒 FALSE → _bDom=FALSE），无非有限直穿路径 |

### DL_Process/FC_DL_AsuCooldownRateCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L50 | 误报 | L80-82/L143-145 | 段1 预置 0.0，段6 ELSE 再改写 0.0 |

### DL_Process/FB_DL_AsuMolecularSieveSwitchSeq.st ｜ 判定 3 条（真缺陷 0 ／ 误报 3）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_NF_UNGUARDED | L84 | 误报 | L183-188 | 在 _bFin 表达式内显式枚举 [1]/[2] 双判 |
| 2 | R19_EXIT_FROZEN | L91 | 误报 | L489/L502 | 故障与首因锁存两分支对 afValveCmd 全 8 路写 DL_AMS_V_CLOSE（全关） |
| 3 | R21_NO_SAFE_INIT | L99 | 误报 | L162-167/L244 | REAL[1..8]，段2 首扫 FOR 1..DL_AMS_VALVES(=8) 全置 DL_AMS_V_CLOSE，段5 L244 每拍再全关 |

### DL_Process/FB_DL_AsuColdBoxCooldownSeq.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_NF_UNGUARDED | L94 | 误报 | L200-210 | 在 _bFin 表达式内显式枚举 [1..6] 双判 |

### DL_Base/FC_DL_SaltCrystMagmaDensityCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L50 | 误报 | L85-87/L152-154 | 段1 预置 0.0，段6 ELSE 再改写 0.0 |

### DL_Base/FC_DL_SaltCrystUniformityCalc.st ｜ 判定 3 条（真缺陷 0 ／ 误报 3）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_NF_UNGUARDED | L50 | 误报 | L111-124 | 在 _bFin 表达式内显式枚举 [1..8] 双判 |
| 2 | R19_NF_UNGUARDED | L51 | 误报 | L115-118 | 在 _bFin 表达式内显式枚举 [1..8] 双判 |
| 3 | R19_EXIT_FROZEN | L55 | 误报 | L95-98/L285-288 | 段1 预置 0.0，段6 ELSE 四出口再改写 0.0 |

### DL_Base/FC_DL_SaltCrystMetastableWidthCalc.st ｜ 判定 1 条（真缺陷 0 ／ 误报 1）

| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |
|---|---|---|---|---|---|
| 1 | R19_EXIT_FROZEN | L50 | 误报 | L83-85/L163-165 | 段1 预置 0.0，段6 ELSE 再改写 0.0 |

## 四、真缺陷清单（行号级，直接派 S6）

| 文件 | 行号 | 错误码 | 事实 | 一行修法 |
|---|---|---|---|---|
| `DL_Motion/FB_DL_CasterWidthRampSeq.st` | **L393** | R19_EXIT_SET_UNGUARDED | 故障分支把未过闸的入参数组元素直写实值出口 afNarrowFaceSp | L393 改为 afNarrowFaceSp[_nIdx] := 0.0（保留段1 安全值），或改为先对该元素单独双判、非有限取 0.0 |

说明：该条的**机检结论方向正确、但依据写错**（机检称「故障分支未改写出口、闸前无预置」——事实上 L139 有预置、L393 有写；真正的问题是**写进去的值不是安全值**，而是取自被判为可能非有限的入参数组）。本席按 R19 第三集合口径改判为真缺陷，不因机检理由错误而放过。

## 五、系统性发现（同一码 ≥3 件 → 单列根因）

### R19_EXIT_FROZEN ｜ 33 条 ｜ 真缺陷 1 ／ 误报 32

- **根因**（`C:\Library\_tools\r19_gate.py`，只读核查，本席未改动）：r19_gate.py L272-275 用 `IF ... THEN ... 首个 END_IF` 截取『故障分支 body』，条件段最多回溯 400 字符，导致把段2 的 _bFin:=… <> … 赋值行当成 IF 条件，body 落到段4『意图量计算』而非段6『统一裁决』；L306 的 touched 判定用 \b名字\s*:= 匹配，数组元素写法 afXxx[i] := 无法命中 → 数组出口一律算『未改写』；L311 的 pre_initialised 豁免仅在 early_return 为真时生效，本批 R22 统一裁决式（无 RETURN）不享受豁免
- **修法建议**：判据改为：先定位最后一个对目标出口赋值的 IF 链，条件是 _bFin/_bDom/_bOutFin/bFault 的否定；touched 与 pre_initialised 的正则改为 \b名字\s*(\[[^\]]*\])?\s*:=；预置豁免脱离 early_return 条件

### R19_NF_UNGUARDED ｜ 17 条 ｜ 真缺陷 0 ／ 误报 17

- **根因**（`C:\Library\_tools\r19_gate.py`，只读核查，本席未改动）：r19_gate.py L248 用 \b名字\b\s*(=|<>)\s*\b名字\b 判『已双判』，名字与运算符之间插入数组下标 [i] 即失配；逐元素枚举写法（_bFin 表达式内 [1]<>[1] OR [2]<>[2] …）全部漏认
- **修法建议**：正则改为 \b名字\s*\[[^\]]*\]\s*(=|<>)\s*名字 或对『声明为 ARRAY 的入参』改用『元素级双判出现在 _bFin 赋值块内』的结构判据；另建议承认『域闸闭合』（NaN 与任意量比较恒 FALSE 即被 _bDom 拦下）为等效非有限闸

### R21_NO_SAFE_INIT ｜ 11 条 ｜ 真缺陷 0 ／ 误报 11

- **根因**（`C:\Library\_tools\r19_gate.py`，只读核查，本席未改动）：r19_gate.py L338 只读声明处 `:=` 作为 init 依据，完全不看段1 每拍清零 / 段2 首扫显式初始化；且不区分类型，BOOL 数组默认 FALSE（安全侧）也被判 MAJOR；L339 每件只报前 4 条，实际同类量更多，属抽样上报
- **修法建议**：init 判定扩展为『声明初值 ∪ 首扫 _bInit 分支显式赋值 ∪ 段1 每拍无条件清零（循环覆盖全维度）』；BOOL/BYTE 位型量默认 FALSE 应豁免；取消 no_init[:4] 截断

共性结论：**本批 44 件统一采用「段1 安全预置 → 段2/3 入参闸 → 段4 只算意图 → 段5 出口集闸 → 段6 唯一裁决写出口」的 R22 范式**。机检三条判据（EXIT_FROZEN / NF_UNGUARDED / NO_SAFE_INIT）全部按「单点 IF + 标量名」的旧范式编写，对这套范式的三处结构性盲区（数组下标、段间预置、统一裁决 vs 早期 RETURN）逐条命中，因此 60/61 为系统性误报，而非散点噪声。

## 六、纪律声明

- 分母：44 件全部保留在分母内，**未剔除任何一件**，**无豁免件**（EXEMPT 0）。
- 本席耗时与规模数字均为实测（16.26 s / 44 件 = 0.370 s/件），未估算；第一次异常结果亦如实披露。
- 未修改任何业务代码、registry、JSONL、文档；只读与本轮裁决产物写入 `_Staging_Raw/2026-12-01/`。
- L2 结论仅代表**编译通过**；R19/R20 类语义安全由机检 + 本席逐条判真伪承担，L3 未覆盖（见第一节）。

## 七、下游接口

- **S0**：可按本结论入库 43 件；`DL_Motion/FB_DL_CasterWidthRampSeq.st` **必须隔离**，不得入 JSONL。
- **S6**：只接 1 件（`FB_DL_CasterWidthRampSeq.st` L393）。修完回本席 `--no-cache` 复裁，缓存命中不作证据。
- **AU-01**：建议按第五节修 `r19_gate.py` 三条判据后重跑本批，预期 MAJOR 由 61 降到 1。

