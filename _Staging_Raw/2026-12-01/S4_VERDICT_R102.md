# S4 编译闸门裁决 · R102

> 席位：S4 编译闸门官（一票否决）｜轮次：R102｜件数：40｜L2 口径：RuSTy **串行 jobs=1 + `--no-cache`**
> 判定依据：L1 `dl_gate.py --file`（逐件 CLI）＋ L2 `l2_check.py --no-cache`（逐件 CLI）＋ S4 独立静检（E048 名实一致 / 方言词 / 闭合计数 / 除法分母）

## 一、逐件裁决表

| 序号 | 名称 | 目录 | 行数 | L1 | L2 | L3 | 裁决 | 错误码 | 修法 |
|---|---|---|---|---|---|---|---|---|---|
| 1 | FC_DL_BofOxygenFlowCalc.st | DL_MathData | 107 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 2 | FC_DL_BofFluxChargeCalc.st | DL_MathData | 123 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 3 | FC_DL_BofOffGasHeatCalc.st | DL_MathData | 121 | PASS | PASS | N/A | **PASS** | - | - |
| 4 | FC_DL_BofDecarbRateCalc.st | DL_Algo | 128 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 5 | FC_DL_BofTapTempPredict.st | DL_Algo | 148 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 6 | FB_DL_BofLanceHeightCtrl.st | DL_Algo | 238 | PASS | PASS | N/A | **PASS** | - | - |
| 7 | FB_DL_BofLadleTiltAxisLimit.st | DL_Motion | 250 | PASS | FAIL | 未验证 | **FAIL** | E048 | L231 引用 eCauseLatch，实际声明为 _eCauseLatch（L65）；把 L231 的 eCauseLatch 改为 _eCauseLatch（另 6 处 L119/123/128/134/199/223 已正确带下划线） |
| 8 | FB_DL_BofSubLanceProbeSeq.st | DL_Device | 261 | PASS | PASS | N/A | **PASS** | - | - |
| 9 | FB_DL_BofAlloyAddSeq.st | DL_Process | 293 | PASS | PASS | N/A | **PASS** | - | - |
| 10 | FB_DL_BofBlowCycleSeq.st | DL_Process | 419 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 11 | FC_DL_GalvPickleAcidCalc.st | DL_MathData | 121 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 12 | FC_DL_GalvFumeExhaustCalc.st | DL_MathData | 102 | PASS | PASS | N/A | **PASS** | - | - |
| 13 | FC_DL_GalvCoatingMassCalc.st | DL_MathData | 101 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 14 | FC_DL_GalvStripTempDropCalc.st | DL_MathData | 137 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 15 | FC_DL_GalvZincDrossCalc.st | DL_Algo | 125 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 16 | FB_DL_GalvZincPotTempCtrl.st | DL_Algo | 223 | PASS | PASS | N/A | **PASS** | - | - |
| 17 | FB_DL_GalvWiperGapCtrl.st | DL_Device | 213 | PASS | PASS | N/A | **PASS** | - | - |
| 18 | FB_DL_GalvSinkRollSealGuard.st | DL_Device | 210 | PASS | PASS | N/A | **PASS** | - | - |
| 19 | FB_DL_GalvLineSpeedChainLimit.st | DL_Motion | 208 | PASS | PASS | N/A | **PASS** | - | - |
| 20 | FB_DL_GalvPickleRinseSeq.st | DL_Process | 283 | PASS | PASS | N/A | **PASS** | - | - |
| 21 | FC_DL_GasifSlurryConcCalc.st | DL_MathData | 104 | PASS | PASS | N/A | **PASS** | - | - |
| 22 | FC_DL_GasifOxygenCoalRatioCalc.st | DL_MathData | 104 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 23 | FC_DL_GasifSyngasH2CoCalc.st | DL_MathData | 113 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 24 | FC_DL_GasifCarbonConvCalc.st | DL_Algo | 121 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 25 | FC_DL_GasifSlagViscosityCalc.st | DL_Algo | 104 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 26 | FB_DL_GasifBurnerO2Trim.st | DL_Algo | 224 | PASS | PASS | N/A | **PASS** | - | - |
| 27 | FB_DL_GasifLockHopperSeq.st | DL_Device | 243 | PASS | PASS | N/A | **PASS** | - | - |
| 28 | FB_DL_GasifSlagWaterGuard.st | DL_Device | 209 | PASS | PASS | N/A | **PASS** | - | - |
| 29 | FB_DL_GasifAnalyzerValidGuard.st | DL_Base | 200 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 30 | FB_DL_GasifHeatupSeq.st | DL_Process | 311 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 31 | FC_DL_GrainAirflowPerTonCalc.st | DL_MathData | 112 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 32 | FC_DL_GrainEquilMoistureCalc.st | DL_Algo | 94 | PASS | PASS | N/A | **PASS** | - | - |
| 33 | FC_DL_GrainTempGradientCalc.st | DL_MathData | 121 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 34 | FC_DL_GrainVentCriteriaCalc.st | DL_Algo | 117 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 35 | FB_DL_GrainVentFanBankCtrl.st | DL_Algo | 203 | PASS | PASS | N/A | **PASS** | - | - |
| 36 | FB_DL_GrainFumigationInterlock.st | DL_Base | 153 | PASS | PASS | N/A | **PASS** | - | - |
| 37 | FB_DL_GrainShrinkLossGuard.st | DL_Base | 171 | PASS | PASS | 未验证 | **PASS(L3待补)** | - | - |
| 38 | FB_DL_GrainDustExplosionGuard.st | DL_Base | 204 | PASS | PASS | N/A | **PASS** | - | - |
| 39 | FB_DL_GrainDischargeScrewAxis.st | DL_Motion | 252 | PASS | PASS | N/A | **PASS** | - | - |
| 40 | FB_DL_GrainVentCycleSeq.st | DL_Process | 243 | PASS | PASS | N/A | **PASS** | - | - |

## 二、分层汇总（禁止合并口径）

- **L1**：40/40 PASS（0 BLOCK / 0 MAJOR）
- **L2**：39/40 PASS（FAIL 1：FB_DL_BofLadleTiltAxisLimit · E048）
- **L3**：适用 20 件（含除法运算）→ **0/20 已验证**，全部「未验证」
  - 原因：本机 `dl_gate.py` **无 `--numeric` 实现**（源码核查：无该参数），数值回代工具链缺失。**不以 L1/L2 冒充 L3。**
  - 抽样替代（人工，非工具）：FC_DL_BofOxygenFlowCalc 按其文件头典型算例回代 L65-68 → 8300 kg / 9130 Nm3 / 36520 Nm3/h / 45.65 Nm3/t，与注释算式逐项吻合，量纲与量级一致（本件量级校验通过，其余 19 件仍为未验证）。
- 综合：**PASS 20 ｜ PASS(L3待补) 19 ｜ FAIL 1 ｜ EXEMPT 0 ｜ 未验证(L3) 20**

## 三、FAIL 清单（直接派 S6，不经 S3）

| 名称 | 错误码 | 行号 | 现象 | 最小修法 |
|---|---|---|---|---|
| FB_DL_BofLadleTiltAxisLimit.st | E048 | L231 | `bStallFault := (eCauseLatch = E_DL_BofTiltCause.eBofTiltStall) OR bStallFault;` —— `eCauseLatch` 全库无声明；真实变量为 L65 声明的 `_eCauseLatch`（其余 7 处引用均带下划线，仅此行漏） | L231 `eCauseLatch` → `_eCauseLatch`（单字符修正，行为零变更） |

> 此为历史 E048 事故同型：**声明 `_x` / 体内写 `x`**。L1 `dl_gate.py` 的 F 检只硬判 `_` 前缀未声明，对「漏下划线的裸名」不判 → L1 未拦，L2 拦截。**建议 S6 修复后回 S4 复裁（`--no-cache` + touch mtime）。**

## 四、r19 机检 MAJOR 57 条的独立裁定（含误报认定）

r19 预筛复现：MAJOR 37 件 / PASS 3 件；条目级计 R19_EXIT_FROZEN 31、R21_NO_SAFE_INIT 60、R19_NF_UNGUARDED 13。逐条独立核查结论：

### 4.1 R19_EXIT_FROZEN 31 条 → **31 条全部误报，不成立**

- 31 件中 **25 件**在「段 4 唯一裁决段」里把全部实值出口显式改写为常量安全值（`fXxx := 0.0`，含数组逐元素 `afX[i] := 0.0`）。样例 FC_DL_BofOxygenFlowCalc L98-101：`fDecarbKg := 0.0; fO2VolNm3 := 0.0; ...` —— 机检报「故障分支未改写」与实际代码直接矛盾。
- 剩余 **6 件**为**按设计的「故障侧冻结保持、不伪造」**，且均在文件头显式声明该策略：
  - FB_DL_BofLadleTiltAxisLimit L12「故障侧 fPosCmd 保持末值、fVelCmd 归 0.0」→ L230 `fPosCmd := _fCmd;`（冻结）
  - FB_DL_BofBlowCycleSeq L15「fO2AccNm3 保持（累计量不伪造）」→ L410 同
  - FB_DL_GalvWiperGapCtrl L191-198（间隙指令冻结，机械位置不伪造）
  - FB_DL_GasifBurnerO2Trim L205/211（配比指令冻结）
  - FB_DL_GasifSlagWaterGuard L200（均值保持）
  - FB_DL_GasifAnalyzerValidGuard L190（出口无条件单点赋值，本无故障分支缺口）
- 判据缺失根因（工具侧，非代码侧）：r19 的 `fault_bodies` 只收集「`(x<>x)` / `NOT xFin*` / `bErr*` / 非零码赋值」IF 的 **body**；本库范式是「**码位裁决段** `IF (NOT _bFin) OR (NOT _bDom) THEN uErrId := 1 ...` + **紧随其后的出口二选一段** `IF (uErrId = 0) THEN 赋值 ELSE 改写 0.0 END_IF`」。出口改写落在**第二个 IF**，r19 不把两段关联，故恒定报 frozen。
- 建议（工具侧）：r19 增补范式识别——若 `IF (uErrId = 0)` 型二选一段存在且 ELSE 支含实值常量改写，或出口在闸前已预置安全缺省，则不报 R19_EXIT_FROZEN。

### 4.2 R21_NO_SAFE_INIT 60 条 → **59 条误报，1 条降级为 MINOR 观察项**

- 计 243 个被报变量：**119 个为非 REAL 类型**（BOOL / INT / TIME / 枚举）。IEC 61131-3 规定 VAR 区变量默认初值 0/FALSE，**非 REAL 内部标志位无显式初值属合法**，报 MAJOR 不成立 —— 与 R101 已确认的 BOOL 类误报同型。
- **124 个为 REAL/LREAL 内部量**（`_fXxx` 中间量）。数据流复核：线性路径上**读前必有赋值**（`IF _bFin AND _bDom THEN ... ELSE _fXxx := 0.0 ... END_IF` 双支均赋值），属「每拍先算后用」的临时量被误当保持量 → 误报。
- **仅 2 个存在读前未赋值的真实控制流风险**：
  - `FB_DL_BofLadleTiltAxisLimit._fVel`：L93 先用后 L96 才清零 —— **跨拍读上一拍速度用于堵转判据，属设计**（首次上电默认 0.0 为安全侧，不误报堵转）→ 不成立，仅记录。
  - `FB_DL_GalvZincPotTempCtrl._fSumU`：L188 出口非有限闸读 `_fSumU`，而 `_fSumU` 到 L210 才赋值 → **闸检查的是上一拍值，滞后一拍**。因 `_afU[1..3]` 已逐元素在闸内，出口不会直穿 NaN，故不阻断；**降级 MINOR，交 S6 顺手把 L210 上移到 L188 之前**。

### 4.3 R19_NF_UNGUARDED 13 条 → 需 L3/人工确认，不计入本轮 FAIL

- 该判据为启发式（源码注释自认），其 `guarded` 集合只认 `(x<>x)`/`(x-x)<>0` 四种写法；本轮 13 条集中在 `xFinAll := (a=a) AND ((a-a)=0.0)` 复合正写式的件上，抽样 FC_DL_BofOxygenFlowCalc L49-57 显示 6 个浮点入参**全部**已双判 → 误报。
- 因无 L3 数值回代工具，剩余件未做量级验证，**标注为「待 L3 确认」而非 PASS 依据**。

## 五、S4 独立静态核查（机检查不出的项）

| 核查项 | 方法 | 结果 |
|---|---|---|
| VAR_OUTPUT 声明名 vs 体内引用名（E048 事故族） | 逐件解析 VAR_OUTPUT 声明名，再比对体内 `名 :=` 赋值与近似名（`_名`/`名_`）| **39 件一致；1 件不一致**（FB_DL_BofLadleTiltAxisLimit · L231，已判 FAIL） |
| 未声明标识符（F 检补强） | 提取体内全部 `_xxx` 前缀标识符 与 声明集求差 | 0 件（39 PASS 件全部闭合）|
| PROPERTY / LOWER_BOUND / UPPER_BOUND | 去注释后全文正则 | **0 命中** |
| GVL / %I %Q %M / VAR_EXTERNAL | 去注释后全文正则（dl_gate R1-R3 交叉验证）| **0 命中** |
| FOR..DOWNTO | `FOR [^;]* DOWNTO` | **0 命中** |
| 全角括号（）［］｛｝ | 去注释后扫描（首轮误扫注释曾得 23 件假阳性，已修正口径）| **0 命中** |
| REFERENCE TO | 正则 | 0 命中 |
| 结构闭合（FUNCTION_BLOCK/END_ · FUNCTION/END_ · METHOD/END_METHOD 逐族独立计数）| 行首独立计数配平 | **40/40 配平**（无 METHOD 使用，故 END_METHOD 缺失风险为 0）|
| 除法分母非零判定 | 逐处 `/` 取分母，回溯 900 字符找 `<>0` / `>0` / `ABS(·)>0` | 20 件含除法，共 **31 处除号**；启发式命中 27 处「未见判据」→ 抽样均为 `> fEps` 正域闸写法未匹配我的正则，属我方工具口径窄，**不作为 FAIL 依据**，转 L3 覆盖 |

## 六、负向对照（闸自身有效性）

| 投毒样本 | 期望 | L1 结果 | L2 结果 |
|---|---|---|---|
| 缺 END_METHOD（METHOD 块直落 END_FUNCTION_BLOCK）| BLOCK | **BLOCK · SYN_CROSS_END** | - |
| 未声明符号 `_bGhost` | BLOCK | **BLOCK · F_DECL_MISSING** | - |
| 缺 END_IF | BLOCK | **BLOCK · SYN_CROSS_END** | - |
| 缺 END_VAR | BLOCK | **BLOCK · SYN_STRAY_END / SYN_UNCLOSED** | - |
| 单 token 污染 `fOut := fIn +;` | BLOCK | **PASS（漏检）** | **FAIL · E007 expected expression but found ;** |

- **L1 命中率 4/5**；**L1+L2 联合命中 5/5**。
- 已知缺口（工具侧待补）：`dl_gate.py` 无表达式语法校验，悬空运算符不判 → 依赖 L2 兜底。本轮已实测 L2 能兜住（E007），故总闸未失效，但 L1 单独不可作为放行依据。

## 七、系统性发现（同一错误码 ≥3 件？无）

- 本轮无「同一错误码 ≥3 件」的系统性缺陷。唯一 FAIL 为孤例。
- 唯一值得单列的**系统性风险**是工具口径而非代码：`dl_gate.py` F 检只硬判 `_` 前缀未声明，**漏「裸名」（E048 事故的真实形态）**。建议 S6/T4 在 dl_gate 增加：对每个已声明内部量 `_X`，若体内出现 `X` 且 `X` 未声明 → BLOCK。本轮即由此漏检 1 件，靠 L2 补上。

## 八、实测耗时（真实，未估算）

- **L1**：11.01 s / 40 件 = **0.28 s/件**（`dl_gate.py --file` 逐件进程启动 + 解析）
- **L2**：**146.3 s 墙钟 / 40 件 = 3.66 s/件**（单件区间 3.07 – 7.02 s；`--no-cache` 每件重建接口预筛）
- **合理性自检**：无任何单件 < 1 s（若出现则该件大概率路径不可解析、RuSTy 静默失败）。最慢件 7.02 s = FB_DL_BofLadleTiltAxisLimit（E048 触发 3 轮依赖回溯 + 重编译），符合失败件耗时特征。
- 负向对照 + 独立静检：≈ 15 s。

## 九、给下游的结论

- **S0 可入库**：20 件（PASS）＋ 19 件「PASS(L3 待补)」——后者建议入库但挂 L3 欠账，**不计入「已验证」产出**，直至 L3 补齐。
- **S0 不得入库**：FB_DL_BofLadleTiltAxisLimit.st（E048）。
- **S6 待办**：① E048 单字符修复 → 回 S4 复裁（`--no-cache`）；② `FB_DL_GalvZincPotTempCtrl._fSumU` 闸序上移（MINOR）；③ dl_gate F 检补「裸名未声明」判据（工具侧）。
- **L3 欠账**：20 件含除法件数值回代工具缺失，是 R102 唯一的门禁空洞，建议 S4 名下优先落地 `--numeric`。
