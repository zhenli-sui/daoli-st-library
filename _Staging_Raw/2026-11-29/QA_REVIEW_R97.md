# QA_REVIEW_R97 ｜ 道莅工业代码库工厂 · S5 质量审校官

- 批次：R97（2026-11-29）｜ 输入清单：`_Staging_Raw/2026-11-29/_r97_files.txt`（44 件，已 CRLF→LF 归一）
- 上游：L1/L2 由 S4 裁决 44 PASS / 0 FAIL / 0 EXEMPT（本报告不复述 L2 结论，只做 L4 出口静态分析 + 三道去重）
- 审校口径：`daoli-qa-dedup` 人格文件 ｜ `01-coding-standard.md`（含 R45~R153、FB32/33/50/51 固化批次）
- 纪律声明：本席不参与规划、不改码、不判自己修过的件。所有结论均指到 `文件:行号`。

## 汇总

| 项 | 数 |
|---|---|
| 审校 | 44 / 44（12 项定向扫查 18 件：4 复杂件全项 + 14 简单件，5 族各 ≥2） |
| **BLOCK** | **2** |
| **MAJOR** | **11** |
| **MINOR** | **15** |
| **拒收** | **2**（语义重复，含与既有内核重复） |
| 存疑放行 | 1（交 S0 复议） |
| PASS（本席口径无 BLOCK/MAJOR，含仅 MINOR 的 4 件） | **31**（44 − 2 BLOCK − 9 含 MAJOR 件 − 2 拒收） |
| 是否建议整批入库 | **否** —— 需先修 2 BLOCK + 11 MAJOR、撤回 2 拒收件，其余 40 件可入 |

---

## 一、BLOCK（编译阻断 / 安全侧）

### B-1 `DL_Algo\FB_DL_EnvelopeDemodWatch.st` ｜ 包络量从未被计算，报警功能整件静默失效

- 证据：`_fEnv` 全文件只有 4 类出现——声明 `:36`、复位清 0 `:68`、读取 `:80/:87/:98/:112`，**没有任何一条计算/赋值语句**（`grep -n "_fEnv"` 实扫 5 读 1 清 0 写）。
- 后果链：`:80 _bArmTmr := (_fEnv > fThrUm)` → `_fEnv` 恒 0，`fThrUm > 0` 时永远不武装 → `tonDb` 永不运行 → `eR97EnvAlarm` 不可达 → `xAlarm` 恒 FALSE；`:112 fEnvUm := _fEnv` 恒 0 且 `xValid=TRUE`（`:111`）。**现场表现为"振动包络一直为 0、报警永不动作"，且无任何故障码上报**（`_bFault` 不置）。
- 佐证：`fAlpha`（`:15`，注明"包络滤波系数，域 (0,1]"）只参与 `:54` 有限性闸，未进入任何滤波式 —— 与 `_fEnv` 缺失互证：滤波本体（`_fEnv := fAlpha*fRaw + (1-fAlpha)*_fEnv`）整段漏写。`_bEnvInit`（`:35`）声明后只在 `:67` 清零，从未置 TRUE / 从未使用。
- 扫查项：⑫（静默卡死/功能缺失）+ ⑤（出口无实义）+ 头注释 L10「包络跟随」名实不符。
- 修法（派 S6）：在 `eR97EnvTrack` 相内补 `IF NOT _bEnvInit THEN _fEnv := ABS(fRaw); _bEnvInit := TRUE; ELSE _fEnv := (fAlpha * ABS(fRaw)) + ((1.0 - fAlpha) * _fEnv); END_IF`，并把 `fAlpha` 纳入域闸（`> cEps AND <= cAlphaMax`，`cAlphaMax :29` 目前亦未使用）。

### B-2 `DL_Base\FB_DL_RestartAttemptLimiter.st` ｜ 窗口 TON 不自复位，重启次数限制在首个窗口到期后永久失效

- 证据：`:53 tonWin(IN := _bArmTmr AND bEnable AND (NOT _bFault), PT := tWindow)` —— IN 未串 `NOT tonWin.Q`（违反 FB33-2① / R188「窗口类 TON 必须由自身输出取反驱动」）；`:82-86` 在 `eR97RtlAllow` 内 `_bArmTmr := TRUE` 后 `IF tonWin.Q THEN _nUsed := 0;`。
- 后果链：`tWindow`（默认 10 min）到时后 `tonWin.Q` 因 IN 恒 TRUE 而**恒为 TRUE** → 每拍执行 `_nUsed := 0` → `:88` 的 `_nUsed := _nUsed + 1` 永远只能得到 1 → `:89 INT_TO_REAL(_nUsed) > fMaxCnt` 永不成立 → `:90 _bLocked := TRUE` / `:91` 迁 `eR97RtlLocked` **不可达**。
- 安全结论：首窗口内限制有效，**期满后限制器静默退化为恒放行**（`xAllow := (:130) 状态=Allow AND _nUsed<=fMaxCnt` 恒 TRUE）。重启次数限制属安全侧功能，且无任何故障码提示。
- 扫查项：⑥（锁存量/计数复位）+ ⑨（TON 无条件刷新语义）+ ⑫。
- 修法：`tonWin(IN := _bArmTmr AND bEnable AND (NOT _bFault) AND (NOT tonWin.Q))`，到期沿（`R_TRIG` 取 tonWin.Q 上升沿，沿只置内部窗锁存）单拍清 `_nUsed`，禁在 Q 为 TRUE 期间逐拍清零。

---

## 二、MAJOR（语义缺陷）

| # | 文件:行号 | 扫查项 | 现象（证据） | 修法 |
|---|---|---|---|---|
| M-1 | `DL_Algo\FB_DL_GearboxVibSignatureScan.st:23-25, 40-41, 79, 105-126` | ⑪ 量纲/换算 + ② 越界夹界 | `fRatio2/3/4` 三路速比入参声明并纳入有限性闸（`:79`），但**全件未参与任何计算**：`:126 _fDomGmf := afTeeth[nIdx] * _fShaftHz` 对二~四级一律用**输入轴转频**，未除速比。真机速比 3 时二级啮合频率偏 3×；同时 `cRatioMin/cRatioMax`（`:40-41`）声明后零引用 → 速比域闸完全缺失 | 二级及以上用 `afTeeth[i] * (_fShaftHz / 累计速比)`；补 `cRatioMin<=fRatio<=cRatioMax` 域闸并落 `uCause` |
| M-2 | `DL_Algo\FB_DL_GearboxVibSignatureScan.st:116, 126` | R140 委托优先（§5.2） | 内联 `teeth × shaftHz` 重实现本批同子库内核 `FC_DL_GearMeshFreqCalc`（该件为啮合频率属主，含 rpm→Hz、齿数域闸、出口复检）。判据「SQRT/内核公式只允许出现在属主件」被违反 | 改调 `FC_DL_GearMeshFreqCalc(fShaftRpm := 该级轴转速, fTeeth := 该级齿数)`，删除内联式 |
| M-3 | `DL_Algo\FB_DL_DistillColumnStartupSeq.st:127-131` | ⑫ 不可达相/静默卡死 | `eR97ClsDone` **无任何退出边**（仅 `_bDraw:=TRUE` 驻留），全件唯一回 Idle 的路径是 bReset（`:86-92`）。撤使能后再使能，状态仍为 Done → `xDrawProduct` 直接 TRUE、`fHeatPct := cHeatProd`，**整段跳过全回流（`:105-112`）与温度稳定判据（`:117`）**。同批 `FB_DL_GearboxVibSignatureScan:132-134` 有 `NOT bEnable → Idle` 边，本件缺失属漏项 | 补 `eR97ClsDone: IF NOT bEnable THEN _eState := eR97ClsIdle; _bDraw := FALSE; END_IF` |
| M-4 | `DL_Algo\FB_DL_DistillColumnStartupSeq.st:134 vs :155-156` | ⑤ 出口语义 + ⑩ 后段覆盖前段 | 故障相内注释与实现声明「故障回到全回流『安全侧』」（`_bTotReflux := TRUE`），但段7 故障裁决把 `xTotalReflux` 与 `xDrawProduct` **双双强制 FALSE** → 上层按出口执行时，故障后塔既无回流也无采出（与声明相反）。同类：`FB_DL_ColdStartDetect.st:89`（内部按冷启动）vs `:108`（出口强制 FALSE） | 二选一并写进头注释：故障态出口保留全回流（安全侧）或明确降为全停；内部与出口必须同源 |
| M-5 | `DL_Motion\FB_DL_ElevatorDoorCycleSeq.st:148, 171` | ⑦ 保持量安全初值（R21） | `_fTorqueOut := fTorqueNm * cTqFrac` 位于 `IF bReset` 的 **ELSE 分支**内、且排在 `END_CASE`（`:147`）之后 → 复位拍不刷新。复位后 state=Idle，`:171 fTorqueOut := _fTorqueOut` 以 `xValid=TRUE` 输出**复位前的陈旧转矩** | 将该行移出 `ELSE(bReset)`，与 `_fOilKpa`/`_fTorqueOut` 一同在段4 复位段置 0 |
| M-6 | `DL_Base\FB_DL_StartupSequenceGuard.st:137, 160` | ⑦（同上型） | `_fOilKpa := fOilBar * cBarToKpa` 同样落在 `IF bReset` 的 ELSE 内 → 复位拍不刷新，复位后以 `xValid=TRUE` 输出陈旧油压（kPa） | 同上，换算行提到复位判断之外 |
| M-7 | `DL_Motion\FB_DL_DoorReopenLatch.st:102-106` | R24（eWait 退出 ≥2）/ ⑫ | `eR97DrpWait` 唯一退出条件 `NOT bObstruct`，无超时、无计数推进。障碍持续存在时永久驻留 → `:87-93` 的重试计数不再递增 → `:95-97` 的**超重试上限故障路径不可达**（nMaxRetry 保护形同虚设） | 补第二条退出：进相解除（`bDoorClosed`）或等待超时（`tRetry` 二次窗），超时即置故障/迁相 |
| M-8 | `DL_Motion\FC_DL_CarZoneSpeedLimitCalc.st:99-108` | ⑫ 死分支 / 名实不符 | `IF fPos>=ZoneB → fLimBMps` 与 `ELSIF fPos>=ZoneA → fLimBMps` **赋同一值、置同一 `xSlowdown:=TRUE`** → `fZoneBMm` 除域闸（`:59`）外无任何功能作用；「A→B 减速段」语义未实现（应斜坡降速或差异化出口）。头注释「分区边界须单调 A<B」因而无实际约束意义 | 合并两分支，或按 A→B 实现斜坡降速（`fLimA→fLimB` 线性插值），使 ZoneB 具备功能作用 |
| M-9 | `DL_Base\FB_DL_RetentiveParamChk.st:95-96` | R190 归因唯一性 + ⑤ | `eR97PckBad` 内**无条件** `_bRangeBad := TRUE`，而进入该相的两条原因（`:84` 越量程 / `:86` 校验和不符）未区分 → 校验和不符被报成「存在越量程参数」，`xRangeBad := _bRangeBad`（`:126`）名实不符，HMI 归因全程误报 | 两条原因各置独立状态位（`_bRangeBad` / `_bSumBad`），出口分列；不要用同一标志覆盖 |
| M-10 | `DL_Base\FB_DL_PermitRevokeGuard.st:103` | ⑪ 量纲（**回代实测 ≈100×**） | `_fHeld := _fHeld + fStableSec` 按**扫描拍**累加秒数（注释自承「近似按拍累加」）。10 ms 任务下真实保持 1 s → 输出 300 s（100 拍 × 3 s）；偏差 = `Tscan` 的倒数倍，量级随平台漂移。且与真实计时器 `tStable`（`:51`）构成双时间源，`fStableSec` 与 `tStable` 无配比声明（R100） | 用 `tonStab.ET` 或 `tStable` 单调差分累加；删除按拍加分；`fStableSec` 与 `tStable` 择一并写配比约束 |
| M-11 | `DL_Algo\FC_DL_FenskeStageCalc.st:92` | ② 越界夹界 / R151 | `nCeil := REAL_TO_INT(fNmin)` **无实数上限钳制**。域闸（`:60-87`）允许 `α→1.0001` 与 xD/xB 极端组合，此时 `fNmin` 可达 1e4~1e5 量级 > INT 上限 32767 → 转换回绕为负 → `fNminCeil`（`:96`）输出**负板数**且 `xValid=TRUE`（`:108`）。R151「实数转整数前必须先做域钳制」 | 先 `IF fNmin > 32000.0 THEN` 钳顶并置域告警码（或改用 DINT 出口），再做截断进位 |

---

## 三、MINOR（口径瑕疵）

| # | 文件:行号 | 现象 / 修法 |
|---|---|---|
| N-1（系统，10 件） | `FB_DL_EnvelopeDemodWatch.st:28`、`FB_DL_GearboxVibSignatureScan.st:39`、`FB_DL_DistillColumnStartupSeq.st:33`、`FB_DL_DoorReopenLatch.st:30`、`FB_DL_ElevatorDoorCycleSeq.st:34`、`FB_DL_RetentiveParamChk.st:31`、`FB_DL_RestartAttemptLimiter.st:28`、`FB_DL_ColdStartDetect.st:28`、`FB_DL_PermitRevokeGuard.st:29`、`FB_DL_StartupSequenceGuard.st:32` | **全部 10 个 FB 声明 `cDom` 且零次 `:= cDom`**（实扫 `grep -c ":= cDom"` = 0）。凡"组态/域违规"与"超时"故障只置 `_bFault`/迁相，不落成因码 → 段7 故障裁决后 `uCause` 停在 cNone（"无成因"）而 `xValid=FALSE`，HMI 无法区分域违规/超时/非有限。修法：每个域闸与超时分支补 `uCause := cDom`（或分配独立子码），并补 R101 式的「码—标志」配对 |
| N-2（系统，18 件 FC） | 全体 FC 的 `uCause : UINT` 声明在 `VAR`（如 `FC_DL_GearMeshFreqCalc.st:33`、`FC_DL_GillilandStageCalc.st:36`），**不在 `VAR_OUTPUT`** | 成因码是局部量，外部不可观测（= 死变量）；且头注释"防御契约"承诺的语义无法兑现。修法：二选一——出口增加 `uCause`，或删除该量并改由 `xValid` 单出口并在头注释声明"不提供成因码" |
| N-3 | `FB_DL_ElevatorDoorCycleSeq.st:154, 158` | 段6 把「转矩超可表上限 `cTorqueMax`」这一**域违规**记成 `uCause := cNonFin`；且转矩无负值下界判据（负转矩直通出口）。修法：分列域/非有限码，负转矩加 `>= 0.0` 闸 |
| N-4 | `FB_DL_DistillColumnStartupSeq.st:72` | `tonDraw` 的 `PT := tStable` 复用「稳定保持时长」引脚驱动采出相计时，头注释未声明该复用与两窗配比（R100 判据：同件 PT 引用 ≥2 时间引脚需配比约束句）。修法：增 `tDraw` 引脚或补配比声明 |
| N-5 | `FB_DL_DoorReopenLatch.st:17, 58, 118` | `fGapMm`（门缝间隙）仅参与有限性/`<= cGapMax` 判据，**未参与任何功能逻辑** → 声明了门缝监视但实际不判任何事（死引脚）。修法：接入重开判据，或删除该引脚 |
| N-6 | `DL_Base\FC_DL_RestartCauseClassify.st:19, 53, 65` | `fDownSec`（停机时长）同样只做有限性/域闸，未进入分类与置信度计算（死引脚；头注释"按优先级分类"未含时长维度）。修法：接入（如 掉电 vs 人工 的时长判别）或删除 |
| N-7 | `FB_DL_ColdStartDetect.st:16, 53` + `:89 vs :108` | ①`fMaxHours` 只做闸，未与 `fRunHours` 比较（死引脚，运行小时无上限判据）；②故障相内部 `_bCold:=TRUE`（注释"安全侧"）与段7 强制 `xColdStart:=FALSE` 矛盾（同 M-4 型） |
| N-8 | `FC_DL_CarLevelingZoneCalc.st:98-100` | ①`xInZone` 的 `... OR (ABS(fAbsMm-fDeadbandMm) < cEps)` 与 `<=` 已含等号，冗余；②`xOutZone` 的 `AND (ABS(...) > cEps)` 与 `>` 冗余；③由此 `(fRelevelMm, fRelevelMm+1e-6]` 区间 **xRelevel 与 xOutZone 双假** → 分区不覆盖全轴（≤1e-6 空洞）。修法：以 `cEps` 为单侧容差统一三区判据，保证互斥且完备 |
| N-9 | `FC_DL_ShutdownOrderChk.st:27, 100-107` | `cTol := 1.0E-6` 与量级不匹配：REAL 在 86400 s（`cMaxSec`）处分辨率约 7.8e-3 s，1 µs 容差形同虚设，合法毫秒级顺序步会被判"未晚于"→ 假违规。修法：容差按下限（如 1e-3 s）取定并在头注释给出可分辨性依据 |
| N-10 | `FC_DL_GillilandStageCalc.st:92-95` | ①该域退化分支**实际不可达**（`:81` 已保证 `fR>fRmin ⇒ 0<fX<1`）；②即便可达，也只置 `uCause:=cDom` 后继续计算并以 `xValid:=TRUE`（`:113`）交出人为 `fX=0.5` 的伪结果，违反头注释契约「任一闸命中即置 xValid:=FALSE」。修法：删除该死分支或改为置 `xValid:=FALSE` 并早退 |
| N-11 | `FC_DL_SidebandIndexCalc.st:88` | `fIndexCnt := fSpanHz / fModHz` 声称"带宽内可见边带条数（含双侧共 N 条）"，但未取整、未含载波 `+1`，得实数而非条数（如 2.7 条）。修法：`fIndexCnt := INT_TO_REAL(2 * REAL_TO_INT(fSpanHz / (2.0 * fModHz)) + 1)` 或改标称"边带间隔数" |
| N-12 | `FB_DL_GearboxVibSignatureScan.st:122` | `nIdx := i;` 为恒等自赋值残迹（注释称"显式镜像步"但无镜像语义），属 R261 自赋值死语句口径。修法：删除该行直接 `afAmp[i]` |
| N-13（3 件） | `FC_DL_FloodingVelocityCalc.st:28`（`cTwo`）、`FC_DL_FeedThermalCondCalc.st:28`（`cQMax`）、`FC_DL_PermitChainEval.st:31`（`cEps`） | 声明后零引用的死常量。修法：删除，或把 `cQMax`/`cEps` 真正接入对应判据（q 上限钳位、比较容差） |
| N-14 | `FB_DL_RestartAttemptLimiter.st:89, 94-99` | ①`fMaxCnt` 为 REAL 且无域闸（负值/0 → 首拍即闭锁，无码）；②`eR97RtlLocked` 只有 `NOT bEnable` 一条退出边，窗口到期不自动解闭锁 → 与"窗口内允许次数"语义不符，需人工撤使能。修法：补 `fMaxCnt >= 1` 域闸；头注释明确"闭锁需人工复位"或补到期解锁 |
| N-15 | `FB_DL_DoorReopenLatch.st:18, 95` | `nMaxRetry`（INT）无域闸，`<= 0` 时首次重试即 `_nRetry(1) > 0` → 直接故障，无码。修法：补 `nMaxRetry >= 1` 域闸 |

---

## 四、三道去重结论（44/44 全量）

### 道 1 · 名称查重 —— 零拦截
- 与 `INDEX_REGISTRY.json` **2119** 个 name 比对：精确命中 **0**；归一化（剥离 `FC_DL_/FB_DL_` 前缀 + 小写）命中 **0**；批内互比同名 **0**。
- 结论：44 件名称全部唯一，无"同名避让"痕迹。`E_DL_R97_*` 局部枚举 4 个（`E_DL_R97_GbxScanSt/DoorCycleSt/ColStartSt/StartSeqSt` 及各 FB 内）均带 R97 段号前缀，全库同名 TYPE 计数 = 1（各仅本文件），符合 R70③ 唯一属主口径。

### 道 2 · 签名指纹 `(POU类型, 入参类型序列, 出参类型序列)` —— 零拦截
- **全 REAL 入参桶已剔除**（本批 44 件中 43 件为纯 REAL/BOOL 入参族，FC 件全部落入该桶，桶内三元组必然碰撞）。
- 剔除后：**无任何同构三元组**。24 个 FC 全部落在"全 REAL 入参"桶（例：`(REAL,REAL,REAL)→(REAL,REAL,REAL,BOOL)` 命中 9 件、`(REAL×4)→(REAL×4)` 命中 5 件）——**这 6 组桶内碰撞全部判为有效变体并放行**，逐对已用第三道语义比对证伪同义（如 `FC_DL_DoorDwellTimeCalc` 加性 `base+perPax·pax` vs `FC_DL_PermitWaitTimeoutCalc` 乘性 `base·cnt·(1+margin)`，公式与边界均不同）。
- 10 个 FB 的 `(kind,in_n,out_n)` 粗指纹与 `_dedup_fingerprints.json`(R91,1549 件) 仅存在**桶级**重合（如 `in=5,out=5` 桶有 11 个既有件），无一件出现"同签名 + 同状态机相数"证据；粗指纹不构成判重依据。
- **规则建议（供 S0）**：FC 类件的签名拓扑在本库高度同质（REAL in → REAL+BOOL out），三元组对 FC 几乎无判别力。建议指纹第 4 维加「主公式族词根 + 出口量纲向量」，否则 FC 侧去重长期依赖人工语义道。

### 道 3 · 语义去重 —— **拒收 2 件**

#### 拒收 1：`DL_Motion\FC_DL_HoistSpeedDiagramCalc.st`
- **与 `DL_Motion\FC_DL_CalcMoveTime` 重复（库内既有件，同子库）**。相似点：既有件功能描述为"梯形 / 三角速度曲线点到点定位的理论耗时估算，输出加速段、匀速段、减速段分段耗时与实际峰值速度，并给出三角退化标志"——与本件 4 个出口 `{fVpeakMps, fTaccSec, fTflatSec, fTtotSec}` **输出集完全一致**，核心式同为 `Sacc=v²/(2a)`、`2·Sacc>=s` 三角退化判据、`Tflat=(s-2Sacc)/v`；既有件还额外支持非零起始速度 `(v²−v0²)/(2a)`（本件更弱）。
- **与 `DL_Motion\FC_DL_ElevatorDoorProfileCalc.st:94-105` 逐行同构**（同批件，仅单位 m vs mm 换皮）：段4 主体 12 行一一对应（`fSacc := v²/(2a)` / `IF 2*fSacc >= dist` / `SQRT(a*dist)` / `(dist-2*fSacc)/v` / `2*tacc+tflat`），域闸结构同为 3 道（行程/峰速/加速度），常量同为 `cTwo/cEps`。
- 判重依据（对照职责 B 第三道）：同公式 + 同边界 + 同输出集；**未提供任何新增工程价值**——仅是 mm↔m 线性缩放，未引入新边界、新数据类型域、新行业约束（提升机与电梯门曲线同属梯形速度图，工程上本应参数化复用）。按 §5.2 委托优先，正确形态是 `FB/FC → FC_DL_CalcMoveTime`。

#### 拒收 2：`DL_Motion\FC_DL_ElevatorDoorProfileCalc.st`
- **与 `DL_Motion\FC_DL_CalcMoveTime`（库内既有）语义等价**，理由同拒收 1；**与本批 `FC_DL_HoistSpeedDiagramCalc` 为 1:1 结构同构**（见上）。
- 说明：本件"门机行程曲线"没有独立于通用梯形曲线内核的行业约束（无门机专有的关门力限、遇阻回退、门宽分档等判据），域闸只是数值上下限，不构成"新增工程价值"。

> 两件建议由 S6 改写为对 `FC_DL_CalcMoveTime` 的薄封装（保留各自单位/域闸口径），否则不入库。若 S0 认为"电梯/提升机专用命名入口"本身有复用价值，可裁定为"有效变体"并降级为 MINOR 存疑放行——本席按纪律**先列拒收**，同时列入下方复议清单。

#### 存疑放行 1（不拒收，供 S0 复议）
- `FC_DL_ShaftOrbitRatioCalc` vs `FC_DL_ShaftMisalignRatioCalc`：二者共享"2×/1× 幅值比"同一公式（`:88` vs `:97`），当 `fRunoutUm=0` 时 `fOrbitRatio ≡ fMisRatio2`。但 Orbit 件独有"扣机械跳动 `fCorr1xUm` + 轨迹直径 `fOrbitDiaUm`"，Misalign 件独有"3×/1× + 轴向/径向"与 ISO 20816 分档口径 → 判为**有效变体**（新增边界与行业约束），放行。

#### 跨族/跨批 grep 核对（关键词，非全库通读）
- `fSacc|cTwo * fSacc|三角曲线` → 命中 5 件：`FB_DL_LineInterp2Axis`、`FB_DL_TrapezoidProfilePlanner`、`FC_DL_CalcMoveTime`（既有）+ 本批 2 件 → 证实拒收依据。
- `Teeth * | * _fShaftHz` → 啮合频率内核属主确认仅 `FC_DL_GearMeshFreqCalc`（其余命中为 `GearSpanMeasurement/GearToothThickness/ChipLoadPerTooth`，公式不同）。
- F1 振动族、F3 精馏族、F4 基础族内部逐对判：`MinRefluxRatio↔RefluxDuty`（比 vs 负荷）、`Fenske↔Gilliland`（互补关联式，Gilliland 以 Fenske 的 Nmin 为入参）、`RetentiveParamChk↔RestartCauseClassify↔ColdStartDetect`（校验和 / 归因 / 冷热判）均**功能不等价**，放行。

---

## 五、12 项定向扫查覆盖矩阵（18 件）

复杂件 4 件全项；简单件 14 件且 5 族各 ≥2（F1:4 / F2:4 / F3:4 / F4:2 / F5:3，实为 17 件，超出下限）。①除零 ②夹界 ③容差 ④非有限三集 ⑤故障不改写实值 ⑥锁存清零 ⑦保持量初值 ⑧CASE ELSE ⑨TON 无条件 ⑩后段覆盖 ⑪量纲 ⑫不可达/卡死。

| 文件 | ①|②|③|④|⑤|⑥|⑦|⑧|⑨|⑩|⑪|⑫ | 结论 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| FB_DL_GearboxVibSignatureScan | ok | **F** | ok | ok | ok | ok | ok | ok | n/a | ok | **F** | **F** | MAJOR×3 |
| FB_DL_ElevatorDoorCycleSeq | ok | **F** | ok | ok | ok | ok | **F** | ok | ok | ok | ok | ok | MAJOR×1 + MINOR×2 |
| FB_DL_DistillColumnStartupSeq | ok | ok | ok | ok | **F** | ok | ok | ok | ok | **F** | ok | **F** | MAJOR×2 + MINOR×1 |
| FB_DL_StartupSequenceGuard | ok | ok | ok | ok | ok | ok | **F** | ok | ok | ok | ok | ok | MAJOR×1 |
| FC_DL_GearMeshFreqCalc | ok | ok | ok | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | ok | PASS |
| FC_DL_CrestFactorCalc | ok | ok | ok | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | ok | PASS |
| FC_DL_BearingFaultFreqCalc | ok | ok | ok | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | ok | PASS |
| FC_DL_ShaftMisalignRatioCalc | ok | ok | ok | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | ok | PASS |
| FC_DL_DoorObstructForceCalc | ok | ok | ok | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | ok | PASS |
| FC_DL_DoorClosingEnergyCalc | ok | ok | ok | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | ok | PASS |
| FC_DL_DoorDwellTimeCalc | ok | ok | ok | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | ok | PASS |
| FC_DL_CarLevelingZoneCalc | ok | ok | **F** | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | ok | MINOR×1 |
| FC_DL_MinRefluxRatioCalc | ok | ok | ok | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | ok | PASS |
| FC_DL_FenskeStageCalc | ok | **F** | ok | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | **F** | MAJOR×1 |
| FC_DL_TrayPressureDropCalc | ok | ok | ok | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | ok | PASS |
| FC_DL_TrayMurphreeEffCalc | ok | ok | ok | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | ok | PASS |
| FC_DL_GillilandStageCalc | ok | ok | ok | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | **F** | MINOR×1 |
| FC_DL_PermitChainEval | ok | ok | ok | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | ok | MINOR×1（死常量） |
| FC_DL_PermitWaitTimeoutCalc | ok | ok | ok | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | ok | PASS |
| FC_DL_HoistSpeedDiagramCalc | ok | ok | ok | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | ok | **拒收**（重复） |
| FC_DL_HoistTripTimeCalc | ok | ok | ok | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | ok | PASS |
| FC_DL_HoistOverwindMarginCalc | ok | ok | ok | ok | ok | n/a | n/a | n/a | n/a | ok | ✓ | ok | PASS |

未列入矩阵的其余 22 件（`Sideband/ShaftOrbit/OrderAmp/Envelope/DoorProfile/LevelOffset/CarDecel/ZoneSpeed/ReopenLatch/FeedThermal/Flooding/RefluxDuty/ParamChk/AttemptLimiter/ColdStart/ShutdownOrder/RunHour/PermitRevoke/RetentiveParam/ParamChk…`）已做全量通读 + 三道去重 + 关键项抽查，其中 `Envelope/Sideband/ZoneSpeed/ReopenLatch/ParamChk/AttemptLimiter/ColdStart/ShutdownOrder/PermitRevoke/Flooding/FeedThermal` 的缺陷已计入上表各条目。

---

## 六、代数值回代（15 件，5 族各 ≥2；与注释声称的量纲/公式对照）

| # | 件 | 输入 | 手算 | 注释声称 | 结论 |
|---|---|---|---|---|---|
| 1 | FC_DL_GearMeshFreqCalc | rpm 1500，teeth 20 | 25 Hz，GMF 500 Hz，边带 475/525 Hz | `rpm÷60=Hz`；`teeth×Hz` | ✓ 一致 |
| 2 | FC_DL_BearingFaultFreqCalc | 25 Hz，n=9，d=12，D=60，α=0° | BPFO 90.0 / BPFI 135.0 / FTF 11.25 / BSF 59.1 Hz | 四式标准 | ✓ 一致 |
| 3 | FC_DL_CrestFactorCalc | peak 5 µm，rms 2 µm | Crest 2.5，2.5→7.96 dB | `fCrest=fPeak/fRms`，`20·lg` | ✓（cLn10 6 位有效数字，REAL 精度内） |
| 4 | FC_DL_ShaftOrbitRatioCalc | 1×=20，2×=8，runout=2 µm | corr1x 18，ratio 0.444，dia 52 µm | 扣跳动后 2×/1× | ✓ 一致 |
| 5 | FC_DL_DoorObstructForceCalc | 10 Nm，r=50 mm，η=100% | 200 N，20.4 kgf，余量 −50 N | `F=T/r×η` | ✓（负余量=超限，注释已声明） |
| 6 | FC_DL_ElevatorDoorProfileCalc | 1000 mm，1000 mm/s，1000 mm/s² | 2·Sacc=1000≥1000 → 三角：vpeak 1000、tacc 1 s、总 2 s | 三角退化 | ✓ 一致（边界取 `>=` 正确） |
| 7 | FC_DL_DoorClosingEnergyCalc | 100 kg，0.447 m/s | E=10.0 J，限速 0.447 m/s | `½mv²`、`√(2E/m)` | ✓ 双向自洽 |
| 8 | FC_DL_MinRefluxRatioCalc | xD .95 / xF .50 / α 2.5 | A=1.9，B=0.25，Rmin 1.10，Roper 1.43 | Underwood 二元式、×1.3 | ✓ 一致 |
| 9 | FC_DL_RefluxDutyCalc | R=2，D=100，λ=30000 | V=300 kmol/h，2500 kW=2.5 MW | `V=(R+1)D`，`÷3600` 得 kW | ✓ 一致 |
| 10 | FC_DL_TrayPressureDropCalc | K=2，ρV=2，u=10，h=50 mm，ρL=800 | 干板 200 Pa + 液层 392 Pa = 592 Pa = 0.592 kPa | `½Kρu²`、`ρgh`、`÷1000` | ✓ 一致 |
| 11 | FC_DL_TrayMurphreeEffCalc | α=2.5，xn=.5，yn=.65，yn+1=.55 | y*=0.7143，E=0.609→60.9% | `(yn−yn+1)/(y*−yn+1)` | ✓ 一致 |
| 12 | FC_DL_PermitWaitTimeoutCalc | 10 s，4 项，20%，cap 120 s | 48 s（未钳位，xClamped F） | `base×n×(1+m)` | ✓ 一致 |
| 13 | FC_DL_RunHourPermitCalc | run 1250，limit 1000，over 500 | overFrac 0.5 → 降额 85% | 线性至 70% | ✓ 一致 |
| 14 | FC_DL_ShutdownOrderChk | t=1/2/3/4 s | 违规 0，span 3 s | 严格递增 | ✓ 全程一致（容差可分辨性问题见 N-9） |
| 15 | FC_DL_HoistOverwindMarginCalc | 限位 50 m，钩位 45 m，减速带 10 m | 余量 5 m=5000 mm，xSlowReq TRUE、xOverLimit FALSE | `限位−位置` | ✓ 一致 |
| 16 | FC_DL_HoistTripTimeCalc | 100 m，2 m/s，5 s | 55 s / 0.917 min / 110 s | `d/v+delay`、`×2` | ✓ 一致 |
| 17 | FB_DL_PermitRevokeGuard | 10 ms 任务，真实撤销保持 1 s | 输出 **300 s** | 出口 `fHeldSec [s]` | ✗ **≈100×** 偏差 → **MAJOR（M-10）** |

> 量级偏差 ≥10× 的仅 1 例（M-10），已单列 MAJOR；其余 16 例量级与注释声称一致。

---

## 七、系统性漏洞与规则建议（供 S0 写入红线）

1. **成因码成对性只做了一半**：本批 10 个 FB 全是"置 `_bFault` 不落码"（N-1），18 个 FC 全是"落码但码不出口"（N-2）。R101 只判「码后有 bError」的**单向配对**，未判「标志置位必须有对应码」。建议红线补一条反向判据：`_bFault := TRUE` 的 3 行内必须出现 `uCause := <非 cNone 常量>`；机检对 `uCause` 只写 cNone 的件直接 FAIL。
2. **"域闸常量声明后零赋值"应立为独立机检项**：`cDom`/`cRatioMin`/`cAlphaMax`/`cQMax` 这类常量在本批 13 处声明未用（N-1、N-13、M-1），说明域闸是"抄模板抄出来的"，实际判据并未接入。机检判据：`c[A-Z]\w*` 声明后全文件引用次数 ≤1 → 挂账。
3. **FC 类签名指纹无判别力**（道 2）：建议指纹增加第 4 维「主公式词根 + 出口量纲向量」，否则 R140 委托优先与去重会持续依赖人工阅读。
4. **"单位换皮"式重复造件**（本次拒收 2 件）：建议红线增加"同一算法族已有内核者，新件必须为薄封装/委托，不得以不同单位或不同行业命名新建独立实现"；机检可用「公式骨架归一化后哈希」（去变量名、去单位后缀）比对库内既有件。
5. **`eWait`/等待类相单出口**在本批 2 件复现（M-3 Done 相无退出、M-7 Wait 相单出口），R24 已有规则但未进入模板。建议把"等待/完成相必须 ≥2 出口或显式声明为终态并由出口位承载"写进状态机模板，机检扫描"相内无 `_eState :=` 的 CASE 分支"。

## 八、派单与授权

- **派 S6 修**：B-1、B-2、M-1~M-11、N-1~N-15（BLOCK 优先）。修完回本席复检；本席不复检自己参与过的修件（本报告未改任何代码，符合"不判自己修过件"约束）。
- **拒收 2 件**（`FC_DL_HoistSpeedDiagramCalc`、`FC_DL_ElevatorDoorProfileCalc`）待 S0 裁决：维持拒收 / 改薄封装 / 判有效变体。**S0 不得跳过本拒收结论直接入库。**
- **本席 PASS 授权（可入库 31 件，条件：MINOR 挂账下轮不阻断入库）**：`FC_DL_GearMeshFreqCalc`、`FC_DL_CrestFactorCalc`、`FC_DL_KeyphasorSpeedCalc`、`FC_DL_BearingFaultFreqCalc`、`FC_DL_ShaftMisalignRatioCalc`、`FC_DL_OrderAmplitudeNormCalc`、`FC_DL_SidebandIndexCalc`、`FC_DL_ShaftOrbitRatioCalc`、`FC_DL_DoorObstructForceCalc`、`FC_DL_DoorClosingEnergyCalc`、`FC_DL_DoorDwellTimeCalc`、`FC_DL_ElevatorLevelOffsetCalc`、`FC_DL_CarDecelDistanceCalc`、`FC_DL_CarLevelingZoneCalc`、`FC_DL_MinRefluxRatioCalc`、`FC_DL_RelativeVolatilityCalc`、`FC_DL_TrayPressureDropCalc`、`FC_DL_TrayMurphreeEffCalc`、`FC_DL_FloodingVelocityCalc`、`FC_DL_RefluxDutyCalc`、`FC_DL_FeedThermalCondCalc`、`FC_DL_GillilandStageCalc`、`FC_DL_RestartCauseClassify`、`FC_DL_PermitChainEval`、`FC_DL_PermitWaitTimeoutCalc`、`FC_DL_RunHourPermitCalc`、`FC_DL_ShutdownOrderChk`、`FB_DL_ColdStartDetect`、`FC_DL_HoistTripTimeCalc`、`FC_DL_HoistOverwindMarginCalc`、`FC_DL_HoistSkipPayloadCalc`（其中 `Sideband/ShaftOrbit/CarLeveling/Gilliland/ColdStart` 5 件带 MINOR 挂账）。
- **整批入库建议：否（Hold）**。修完 2 BLOCK + 11 MAJOR、清 2 拒收后，本席可出"整批放行"复签。
