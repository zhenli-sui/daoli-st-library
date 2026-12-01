# S4 复裁报告 · R101（2026-12-01 04:29）

席位：S4 编译闸门官 ｜ 对象：S6 定点修复件（S5 判出真缺陷）
口径：逐件 `l2_check.py --no-cache`，**串行 jobs=1**；L1 `dl_gate.py --file`；L3 数值人工回代（见「工具缺口」）

---

## 复裁件 1 · `DL_Process/FB_DL_MdfMatformerMatHeightCtrl.st`（#35）

**L1**：`python _tools/dl_gate.py --file DL_Process/FB_DL_MdfMatformerMatHeightCtrl.st --round R101-REJUDGE`
→ `GATE: 1 files | PASS 1 | MAJOR 0 | BLOCK 0` ✅ **PASS**（无 BLOCK/MAJOR/MINOR）

**L2**：`python _tools/l2_check.py DL_Process/FB_DL_MdfMatformerMatHeightCtrl.st DL_MathData/FC_DL_MdfHotpressCureFactorCalc.st --no-cache`
→ `接口预筛: 可用 22 / 排除 0 | 并行 1 进程 | 缓存 重建` / `PASS=2 FAIL=0 TOTAL=2` ✅ **PASS**（缓存已强制重建，非命中放行）

### 四点逐条

| # | 断言 | 结论 | 依据 |
|---|---|---|---|
| ① | 编译仍 PASS | ✅ 成立 | 上表 L2 `--no-cache` PASS=2，串行 |
| ② | `_bLoopCalc` 在所有进 eRun 路径置位，无死锁 | ✅ 成立（附 1 项挂账，非本修法引入） | L120 段 1 **无条件**预清（位于段 4 CASE 之前）；L158 为 eRun 计算分支**首行**，`ELSE`(NOT bEnable) 分支正确不置位。三条路径：<br>**(a) eIdle→eRun 首拍**：本拍进 eIdle 分支（`_fOut:=0.0`）只做迁相，CASE 不重入 eRun ⇒ `_bLoopCalc` 保持 FALSE ⇒ 尾闸 L206 豁免 ⇒ 不再首拍误锁（**原缺陷确认已消除**）；次拍进 eRun 即置 TRUE。<br>**(b) eRun 内循环**：每拍前清后置，稳定 TRUE。<br>**(c) 复位恢复**：rtReset.Q → `_bFault:=FALSE`,`_eState:=eIdle` → 段 3 复检（组态/有限性仍坏则**同拍重锁**）→ 段 4 走 eIdle 迁相 → 次拍计算置位。<br>无「进 eRun 而永不置 TRUE」路径：TRUE 的缺失只可能发生在 eIdle 迁相拍，该拍本就未计算。 |
| ③ | 真故障仍能锁存（豁免未放大） | ✅ 成立 | 尾闸 L206 仅被 `_bLoopCalc` 门控；**真故障通道均不经此闸**：段 3（`_bCfgBad`/`NOT _bFin`）、段 5 四项非有限（`_fMassPerM`/`_fFf`/`_fErr`/`_fOut`）完全不受 `_bLoopCalc` 影响。且 eRun 内 `_fOut` 由 L170–178 穷尽钳位链产出（`<fBeltMin`→fBeltMin，`>fBeltMax`→fBeltMax，else 直通）⇒ 计算拍 `_fOut` 恒在域内，尾闸在 `_bLoopCalc=TRUE` 时属**不可达防御backstop**。故豁免不吞任何真故障：实测越下限（如 fHeightMeas=-5000 → _fRaw=104.9）走钳位 `_fOut:=6.0` + `bSat:=TRUE`（既有饱和语义，非故障）；`fFf` 越界为 inf → 段 5 立即锁 `eNonFinite`（数值回代已验）。 |
| ④ | 出口仍文件尾单点裁决，`grep -c RETURN`=0 | ✅ 成立 | `grep -c RETURN` = **0**；段 6（L212–222）为唯一条件出口闸（故障/正常两分支穷尽写 `fBeltSpeedCmd/fFf/fErr/bValid`），段 7 补迁相，段 8 映射 `eState/eCause/bError`。唯一非段 6 的输出写为 L223 `fIntAcc := _fIntAcc;`——**无条件单写者、无竞争分支**，属诊断出口，不构成第二裁决点。 |

**L3（数值回代，人工）**：fFf=3000/(14.5×2.6)/(3600/60)=**1.3259 m/min**（头注 1.326 ✓）；fErr=180−172=8 mm → _fP=0.02×8=**0.16** ✓；_fRaw=1.3259+0.16=**1.4859** ∈[0.2,6.0] ✓（头注 1.486 ✓）；量纲 (kg/h)/(kg/m)/(s/h→min) = m/min 自洽 ✅

**最终裁决：#35 = PASS（准予入库）**

**挂账（MAJOR-观察，非本修法引入、不阻断本次复裁，强制派 S6 下轮修）**
- **O1**：eIdle→eRun 迁相拍出口 `fBeltSpeedCmd=0.0` 且 `bValid=TRUE`（单拍），带速指令 0→1.486 阶跃。建议迁相拍 `bValid:=FALSE` 或同拍即算。
- **O2**：**bEnable 撤销当拍**：eRun 分支 `IF NOT bEnable THEN _eState:=eIdle` 不计算也不清 `_fOut`，出口仍为上一拍 ≥0.2 实值且 `bValid=TRUE`，**次拍**才归零 → 与 R191「bEnable=FALSE 时出口降级 0.0」存在一拍偏差（安全侧）。建议在该分支补 `_fOut:=0.0; bSat:=FALSE;`。注：此缺陷 R101 前既存，S5 未判、S6 未触及，故不并入本次裁决；若厂长要求"零安全缺陷入库"，本件应改判 FAIL 并合入 O2 修复。

---

## 复裁件 2 · `DL_MathData/FC_DL_MdfHotpressCureFactorCalc.st`（#33）

**L1**：`dl_gate.py --file DL_MathData/FC_DL_MdfHotpressCureFactorCalc.st` → `PASS 1 | MAJOR 0 | BLOCK 0` ✅ **PASS**
**L2**：同一 `--no-cache` 批 → PASS ✅（串行）

### 三点逐条

| # | 断言 | 结论 | 依据 |
|---|---|---|---|
| ① | 编译 PASS | ✅ 成立 | L2 `--no-cache` `PASS=2 FAIL=0` |
| ② | 常量改动只动一处、无连带 | ✅ 成立 | `grep -n MHC_DT_MAX` 全库该件仅 3 处：L14 头注依据、**L41 唯一声明 `:=120.0`**、**L88 唯一判据** `ABS(fPlatenTemp-fTempRef) > MHC_DT_MAX`。无第二判据引用；`MHC_CURE_MAX=10000.0`、`MHC_EPS`、`fCureMin` 均未动；`bCureOk := _fCure >= fCureMin`（L127）与温度域解耦，仅经 `_fCure` 间接受影响——即本次改动的**唯一**语义后果是"ΔT∈(60,120] 由故障转为正常计算"。域放宽后 `_fCure` 上界仍受 L100 `> MHC_CURE_MAX` 兜底，未出现新未闸通道。 |
| ③ | 头注「典型值→期望值」与代码自洽 | ✅ 成立 | 默认入参回代：ΔT=180−100=**80 ≤ 120** ⇒ L88 不触发 ✅；`_fTime=0.50×18.0=`**9.00** ✅；`_fKt=1+0.05×80=`**5.00** ✅；`_fCure=9.00×5.00=`**45.00 ≤ 10000** ✅；`bCureOk = 45.00 ≥ 40.0` ⇒ **TRUE** ✅。与头注 L7–L10 逐字一致。头注 L12「适用域 \|T−Tref\| <= 120 ℃」与 L41/L88（`> 120` 判故障，即域界含等号）口径一致，无自相矛盾。 |

**L3（数值回代，人工）**：如上 9.00 / 5.00 / 45.00 / TRUE，量纲 [min]·[1/℃]·[℃]=[-]·[min]=等效 min 自洽 ✅
**边界**：ΔT=120（如 220/100）→ 不触发故障、_fKt=7.00、Cure=63.00、bCureOk=TRUE（域界含端点，与注释一致）；ΔT=121 → 故障、出口全安全侧 0.0/1.0/0.0/FALSE/FALSE ✅

**最终裁决：#33 = PASS（准予入库）**

---

## 负向对照（证明闸未空转）

对 #35 副本施加**单点突变**（源文件未改动，全部写在 `_Staging_Raw\2026-12-01\_negctl_R101\`）：

| # | 突变 | L1 判定 | 命中错误码 |
|---|---|---|---|
| N1 | 删除 `END_IF` | BLOCK ✅ | `SYN_CROSS_END` L234（END_FUNCTION_BLOCK 与 IF@L81 交叉） |
| N2 | L206 单处 `_bLoopCalc`→`_bLoopCalcX`（未声明） | BLOCK ✅ | `F_DECL_MISSING` L197 |
| N3 | 删除 `VAR CONSTANT` 的 `END_VAR` | BLOCK ✅ | `SYN_STRAY_END`/`SYN_UNCLOSED` |
| N4 | `CASE _eState OF` → 去 `OF` | BLOCK ✅ | `SYN_MISSING_OF` L145 |
| N5 | 删除 `END_CASE` | BLOCK ✅ | `SYN_CROSS_END` L234（与 CASE@L145 交叉） |

**L2 交叉验证**：N2 → `FAIL E094 Expected a boolean, got 'VOID'`（L1+L2 双闸同向拒收）

**负向对照命中率 = 5/5 ✅ 闸未空转。**
（过程留痕：首版 N2 用 `sed s/_bLoopCalc/_bLoopCalcX/g` 全量替换，声明处同步改名故 L1 PASS——**样本无效非闸失效**；改单点替换后命中。已如实记录，避免把无效样本算作命中。）

---

## 汇总（分层）

| 层 | 结果 |
|---|---|
| L1 | **2/2 PASS** |
| L2（--no-cache, jobs=1） | **2/2 PASS** |
| L3（数值回代，人工） | **2/2 PASS** |
| 综合 | 检 2 ｜ PASS 2 ｜ FAIL 0 ｜ EXEMPT 0 |
| 负向对照 | **5/5 命中** |

## 系统性发现

1. **工具缺口（须上报，影响口径合规）**：`dl_gate.py` 当前**无 `--numeric` 参数**（`--help | grep -c numeric` = 0），我席位规范中 L3「`dl_gate.py --numeric`」在本机不可用。本轮 L3 已降级为**人工数值回代并全程给出算式**，不得据此声称"L3 工具化通过"。建议 S0 立项补 `--numeric`（对含 `*` `/` 与系数的件自动取默认入参回代、比对头注算例）。
2. **同型缺陷（≥3 件风险）**：「域闸常量与头注工程量纲算例互相矛盾」在 #33 已实证 1 例（`MHC_DT_MAX` 60 vs ΔT=80）。此为**头注算例未参与回归**的结构性漏洞——建议 L1 增一条锚点 `R5xx_DOMAIN_VS_HEADER`：抽取头注「A/B→C」算例与 `VAR CONSTANT` 域闸做一致性交叉，避免同类件继续靠人眼抽检。
3. **`_bLoopCalc` 型单拍标志的通用风险**：本次修法正确，但「单拍标志 + 尾闸豁免」一旦标志漏置位即**静默失效（永不锁故障）**，是最难被 L1/L2 发现的一类。建议纳入模板：标志置位点必须在计算分支首行，且尾闸豁免条件须以注释声明豁免范围（本件 L205 注释已合规）。

## 派单

- **S6**：#35 挂账 O1/O2（O2 优先，安全侧一拍残值）→ 修完回 S4 复裁 `--no-cache`。
- **S0**：#35、#33 可入库；O2 以"已知缺陷"登记，下轮必须闭环。
- **S3/S5**：O1/O2 为既有缺陷漏检，建议补入缺陷库模板。
