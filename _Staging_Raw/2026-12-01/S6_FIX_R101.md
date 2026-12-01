# S6 定点修复单 · R101 轮（2026-12-01 04:28）

席位：S6 缺陷修复官 ｜ 上游：S5 缺陷清单 ｜ 下游：S4 独立复裁（本单**不自行裁决 PASS**）
纪律：逐行定点修、零整文件重写、零对外接口改动（VAR_INPUT / VAR_OUTPUT 名称与类型全部未动）

---

## 件 1（BLOCK）`C:\Library\DL_Process\FB_DL_MdfMatformerMatHeightCtrl.st`

### 修法选择：走「出口安全侧清零 + 尾闸豁免」路线（非「改用原始测量入参」路线）

**否决另一路线的语义依据**：`_fOut` 是**真实出口**（L218 `fBeltSpeedCmd := _fOut`），单位 m/min；
`fMatHeightMeas` 是板坯高度实测，单位 mm。两者量纲不同，`fMatHeightMeas < fBeltMin` 属跨量纲比较，
不可作为「出口下限判据」。故缺陷单方案一（尾闸改判原始测量入参）在本件语义下不成立。

`_fOut` 的 0.0 清零值本身是**正确的安全侧**（头注释 L9 已按 R191 声明「bEnable=FALSE → fBeltSpeedCmd 降级 0.0 m/min（停带）」），
不得改为 `fBeltMin`（0.2 m/min 会让「未使能」状态带速非零，违反已声明的输出语义）。
因此真因是**尾闸缺「本拍未计算」豁免**，而非清零量错。

### 原行号（修改前）/ 原代码片段 → 改后片段

**① L61（声明区，新增 1 行）**

```st
// 原（无此行）
    _bFin    : BOOL;                         (* 入参有限性当拍量 / Input finiteness *)

// 改后
    _bFin    : BOOL;                         (* 入参有限性当拍量 / Input finiteness *)
    _bLoopCalc : BOOL;                       (* 本拍闭环已计算标志（单拍量，段 1 预清） / Loop computed this scan *)
```

**② L118-119（段 1 单拍量预清零，新增 1 行）**

```st
// 原
bSat := FALSE;                                   (* 饱和指示预清 / Preset saturation *)

// 改后
bSat := FALSE;                                   (* 饱和指示预清 / Preset saturation *)
_bLoopCalc := FALSE;                             (* 闭环计算标志预清 / Preset loop-computed flag *)
```

**③ L157-158（段 4 eRun 计算分支首行，新增 1 行）**

```st
// 原
        ELSE
            _fMassPerM := fMatWeightWet * fBeltWidth;                            (* 单位长度湿坯质量 [kg/m] / Mass per metre *)

// 改后
        ELSE
            _bLoopCalc := TRUE;                                                  (* 本拍执行闭环计算（尾闸量程判仅在此拍生效） / Loop computed this scan *)
            _fMassPerM := fMatWeightWet * fBeltWidth;                            (* 单位长度湿坯质量 [kg/m] / Mass per metre *)
```

**④ L202（段 5 尾闸下限/上限判，改判据 + 前置 1 行说明）**

```st
// 原
IF (NOT _bFault) AND ((_fOut < fBeltMin) OR (_fOut > fBeltMax)) THEN

// 改后
(* 量程判仅对「本拍闭环计算出的候选」生效：eIdle 安全侧清零 0.0 与 eIdle→eRun 首拍（尚未计算）均非越限 *)
IF (NOT _bFault) AND _bLoopCalc AND ((_fOut < fBeltMin) OR (_fOut > fBeltMax)) THEN
```

### 为什么必须加 `_bLoopCalc`，而裸加 `NOT bEnable` 不够

`bEnable=TRUE` 的**入环首拍**：段 4 在 eIdle 分支执行完 `_fOut := 0.0` 后同拍把 `_eState` 置为 eRun，
拍末 `_eState = eRun` 而 `_fOut` 仍为 0.0。若尾闸只写 `NOT bEnable`，该拍 `bEnable` 为真、状态已 eRun，
判据照旧命中 → 故障照旧锁死。故豁免判据必须锚在「本拍是否真的算了」这一事实量上（单拍标志，符合 R107）。

### 三项目标逐条自证

| 目标 | 结论 | 推演 |
|---|---|---|
| ① eIdle 首拍不报故障 | 达成 | 首拍 `_bLoopCalc=FALSE` → 尾闸量程判短路；`_fOut=0.0` 有限性判（L201）不命中；`bError=FALSE` |
| ① 续 eIdle→eRun 首拍不报故障 | 达成 | 同上，入环拍未计算，`_bLoopCalc=FALSE` |
| ② 真故障仍能锁存 | 达成 | 组态/非有限闸（段 3）未动；`_fOut` NaN 闸（L201）未动；计算拍内真越限仍由 L206 锁存（`_bLoopCalc=TRUE` 时判据完整保留） |
| ③ 出口单点完成 | 达成 | 段 6（L212-222）仍是唯一出口裁决点，9 个 VAR_OUTPUT 的赋值位置一条未增未散 |

### 出口赋值序列复查（改后逐变量）

| 出口 | 赋值点 | 结论 |
|---|---|---|
| fBeltSpeedCmd | L213 / L218 | 两分支全覆盖，单点 |
| fFf | L214 / L220 | 两分支全覆盖 |
| fErr | L215 / L221 | 两分支全覆盖 |
| fIntAcc | L223（段 6 后无条件） | 全覆盖 |
| bSat | L119 预清 FALSE + L172/L175 置 TRUE | 单拍位，预清归属段 1，合规 |
| bValid | L216 / L221 | 两分支全覆盖 |
| eState | L231 | 单点 |
| eCause | L232 | 单点（锁存回放） |
| bError | L233 | 单点 |
| `_bLoopCalc`（新增内部量） | L120 预清 / L158 置位 | 单拍量，进 R107 预清清单，无跨拍残留 |

无 RETURN 早退（计数 0），无路径漏赋值。

### l2 自证（仅自证，不作裁决）

```
python C:/Library/_tools/l2_check.py C:/Library/DL_Process/FB_DL_MdfMatformerMatHeightCtrl.st --no-cache
接口预筛: 可用 22 / 排除 0 | 并行 1 进程 | 缓存 重建
PASS=1 FAIL=0 TOTAL=1
```

RETURN 计数：**0**

### 附带发现（**未改**，按纪律上报）

1. eIdle→eRun 首拍 `fBeltSpeedCmd = 0.0` 且 `bValid = TRUE`（出口声明「有效」但带速为停带值）。
   属出口语义细节，不在本次缺陷单内，未擅改。建议 S0 定级：是否要求入环拍 `bValid=FALSE` 或改用 `_bLoopCalc` 派生 bValid。
2. `_fRaw` 判据 L165 用 `>` / `<` 排除限值边界（恰等于 fBeltMin 时不积分），与 L170/L173 的 `<=` 侧口径不完全对称，
   属抗饱和口径细节，未在缺陷单内，未改。

---

## 件 2（MAJOR）`C:\Library\DL_MathData\FC_DL_MdfHotpressCureFactorCalc.st`

（实际文件名前缀为 `FC_DL_`，非缺陷单猜的 `FB_DL_`；已按 type/name `FC_DL_MdfHotpressCureFactorCalc` 定位，路径为 DL_MathData）

### 修法选择：**B —— 放宽 MHC_DT_MAX 60 → 120 ℃，并写明依据**

**未选 A 的算术证明（选 A 会变成「改注释说谎」）**：
本件板厚 18.0 mm、单位时间 0.50 min/mm 为声明典型值，则热压时间恒为 9.00 min；
要使 `bCureOk = TRUE` 需 `9.00 × Kt ≥ 40.00` → `Kt ≥ 4.444` → `1 + 0.05·ΔT ≥ 4.444` → **ΔT ≥ 68.9 ℃**。
即：保留 `MHC_DT_MAX = 60` 时，域内最大 `Kt = 1 + 0.05×60 = 4.00`，最大固化因子 `= 36.00 < 40.00`，
**在声明典型厚度下域内不存在任何达标算例**。选 A 只能把注释改成「27.00 或 36.00 >= 40.00 → bCureOk = FALSE」，
既不能展示达标路径，也与 `VAR_INPUT` 默认组合（180/100 ℃，ΔT=80）自相矛盾——
默认组合在 `MHC_DT_MAX=60` 下**必然**触发 L88 域闸（FB32-2 默认值组合跑闸不合格，实例化即 bValid=FALSE）。
故 A 只能修掉「注释字面矛盾」，A 修不掉「默认组合即故障」这条同源真缺陷。

### 原行号 / 原代码片段 → 改后片段

**① L11-12（头注释模型口径：适用域同步）**

```st
// 原
                依 R140 不得在非内核件内联 EXPT）；适用域 |T-Tref| <= 60 ℃，超域判组态故障
// 改后
                依 R140 不得在非内核件内联 EXPT）；适用域 |T-Tref| <= 120 ℃，超域判组态故障
  适用域取值依据：热压固化常用板温 180~200 ℃、等效基准 100 ℃，即实际温差 80~100 ℃；
                MHC_DT_MAX 取 120 ℃ 覆盖常用域并留 20 ℃ 裕度（R101 返修：原 60 ℃ 会使工程量纲
                校验段的 180/100 ℃ 算例与 VAR_INPUT 默认组合 ΔT=80 ℃ 直接落组态故障）
```

**② L38（常量值 + 依据注释）**

```st
// 原
    MHC_DT_MAX   : REAL := 60.0;    // 温度偏差适用域 [℃] / Temperature deviation domain
// 改后
    MHC_DT_MAX   : REAL := 120.0;   // 温度偏差适用域 ±[℃]（覆盖热压常用 80~100 并留 20 裕度）/ Temperature deviation domain
```

域闸行 L85/L88（改后行号）`IF ABS(fPlatenTemp - fTempRef) > MHC_DT_MAX` **未改**——只改常量值，判据结构不动，最小干预。

### 注释「典型值 → 期望值」手算复核（要求项）

| 步骤 | 算式 | 结果 | 与头注释 L7-L10 比对 |
|---|---|---|---|
| 热压时间 | 0.50 × 18.0 | 9.00 min | 一致 |
| 温度等效系数 | 1 + 0.05 × (180.0 − 100.0) = 1 + 4.00 | 5.00 | 一致 |
| 固化因子 | 9.00 × 5.00 | 45.00 等效 min | 一致 |
| 域闸 | ΔT = 80.0，`80.0 > 120.0` → FALSE | 不落故障 | **修后自洽**（修前 80 > 60 → 落故障） |
| 达标判定 | 45.00 ≥ 40.00 | TRUE | 一致（修前因故障相被强制 FALSE） |
| 可表上限 | 45.00 ≤ 10000.00 | 通过 | 一致 |

默认组合跑闸复算（FB32-2）：`18.0 / 0.50 / 180.0 / 100.0 / 0.05 / 40.0` →
`_bFault = FALSE`、`fPressTime = 9.00`、`fTempFactor = 5.00`、`fCureFactor = 45.00`、`bCureOk = TRUE`、`bValid = TRUE`。
**修前**同一组合：L88 命中 → `_bFault = TRUE` → 全出口走安全侧 `bValid = FALSE`、`bCureOk = FALSE`。默认组合现可正常出结果。

### l2 自证（仅自证，不作裁决）

```
python C:/Library/_tools/l2_check.py C:/Library/DL_MathData/FC_DL_MdfHotpressCureFactorCalc.st --no-cache
接口预筛: 可用 22 / 排除 0 | 并行 1 进程 | 缓存重建
PASS=1 FAIL=0 TOTAL=1
```

RETURN 计数：**0**

### 出口赋值序列复查（本件未动出口，仍复检一遍）

段 1（L47-52）安全侧预置全部 6 个出口 → 段 5（L117-129）两分支 + `bFault := _bFault` 镜像；
`fPressTime / fTempFactor / fCureFactor / bCureOk / bValid` 两分支全覆盖，`bFault` 段 5 末尾无条件，返回值 L131 单点。
无 RETURN 早退，无冻结路径。本次改动仅动常量值与注释，出口序列零变更。

---

## 交复裁

两件均已定点修完，**等待 S4 独立复裁**（建议 `--no-cache` 重跑两件 + 逐件复推 ①eIdle 入环拍、②真越限锁存、③默认组合跑闸三个场景）。
本席未宣告 PASS。

修复件清单：
- `C:\Library\DL_Process\FB_DL_MdfMatformerMatHeightCtrl.st`（BLOCK，尾闸缺「本拍未计算」豁免 → 已补单拍标志）
- `C:\Library\DL_MathData\FC_DL_MdfHotpressCureFactorCalc.st`（MAJOR，域闸 60 与算例/默认值矛盾 → 放宽 120 并留依据）

---

## 本轮修复暴露的写作模式问题（供 S0 写入进化账本）

**「安全侧清零值」与「自身出口闸的域判」在同一件内互斥——清零即自杀。**
两件同源：件 1 是 `eIdle` 把出口安全值写成 0.0，而文件尾同一个出口闸又拿 [0.2, 6.0] 判它越限；
件 2 是默认/注释算例落在自己域闸之外，实例化即故障。共同写作模式是「闸写完了事，没把闸回代到自己声明的默认态与安全态上跑一遍」。
建议固化为规则（拟 R102 位）：**凡文件尾设统一出口闸的件，交付前必须把三类本件自产状态回代一遍——
① 每个相的静止值 / 安全侧字面量；② 每个相→相的入环首拍（新相尚未计算时出口是什么）；③ VAR_INPUT 默认组合。
任一被自家闸判成故障即判不合格。** 另附一条写作卫生：出口量「本拍是否已计算」必须由显式单拍标志表达，
禁止让下游闸靠猜 `_eState` 或靠魔法值（0.0 / 初值）来区分「未计算」与「算出来就是 0」。
