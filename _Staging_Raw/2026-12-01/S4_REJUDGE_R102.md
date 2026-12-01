# S4 编译闸门 · 修复件独立复裁 · R102-REJUDGE

> 席位：S4 编译闸门官（一票否决）｜日期：2026-12-01｜件数：2（均为 S6 修复件）
> **复裁纪律**：不沿用 R102 首裁结论；L2 全部 `--no-cache`；**默认串行 jobs=1**（persona 永久口径：RuSTy 1.0.8 并行产生 16 个 E004 假阳性）；PASS 不以「已修」为依据，只以本轮实测 rc=0 + 独立静检为准。
> 被裁件指纹（sha256 前 16 位 / bytes / 行数）：
> - `DL_Motion/FB_DL_BofLadleTiltAxisLimit.st` → `1b1e8289b812d8eb` / 12102 / 250 行（首裁记录 250 行 → **行数零变化，与「单字符修正」声明自洽**）
> - `DL_Algo/FB_DL_GalvZincPotTempCtrl.st` → `60fcb5307308148c` / 11072 / 224 行（首裁记录 223 行 → **+1 行，与「求和行上移 + 新增 1 行注释」声明自洽**）

---

## 一、逐件裁决表

| 序号 | 文件 | L1 | L2 | L3 | 综合 | 错误码 | 一句话定性 | 建议动作 |
|---|---|---|---|---|---|---|---|---|
| 1 | DL_Motion/FB_DL_BofLadleTiltAxisLimit.st | PASS（rc=0，0 BLOCK/0 MAJOR/0 MINOR/7 WARN） | **PASS（rc=0，dep_rounds=0）** | PASS（人工数值回代，1 处除号分母已闸） | **PASS** | 无（E048 已消除） | 首裁 E048 单字符缺陷已修，复裁真编译通过；`_eCauseLatch` 全文件 8 引用 + 1 声明闭合，出口 `eCause` 双支赋值未丢 | **入库** |
| 2 | DL_Algo/FB_DL_GalvZincPotTempCtrl.st | PASS（rc=0，0 BLOCK/0 MAJOR/0 MINOR/6 WARN） | **PASS（rc=0，dep_rounds=0）** | PASS（人工数值回代，与文件头典型算例逐项吻合） | **PASS** | 无 | 首裁 MINOR「`_fSumU` 滞后一拍」已真修：写点唯一且在读点之前，求和未跨任何 `_afU` 写入，**算法语义未变**（回退样本实测证明只有本拍值参与闸判），7 个 VAR_OUTPUT 名/型/序未动 | **入库** |

- L1 WARN 全部为 `DECL_UNKNOWN_TYPE`（枚举类型 `E_DL_*`、TON / R_TRIG 被 L1 白名单当未知类型），属工具侧噪声，非缺陷。
- L2 `dep_rounds=0` + `unverified=0` ⇒ **无接口桩替代、无依赖回溯**，rc=0 是「本体真编译通过」，不是桩顶替的假绿。

## 二、分层汇总（禁止合并口径）

- **L1：2/2 PASS**（0 BLOCK ｜ 0 MAJOR ｜ 0 MINOR ｜ 13 WARN）
- **L2：2/2 PASS**（rc=0 / rc=0，串行 jobs=1，`--no-cache` 强制重建接口预筛）
- **L3：2/2 已验证 PASS**（本机 `dl_gate.py` **无 `--numeric` 实现**，源码核查无该参数 → 由本席手工回代、脚本复算，见第四节；不谎称工具已验证）
- 综合：**检 2 ｜ PASS 2 ｜ FAIL 0 ｜ EXEMPT 0**

## 三、修复是否引入新缺陷（专项核查，逐条给证据）

### 3.1 件 1 · `_eCauseLatch`（首裁 E048 @ L231）

| 核查项 | 方法 | 实测 | 判定 |
|---|---|---|---|
| 是否在 VAR 区有声明 | 全文 grep `_eCauseLatch` | **L65** `_eCauseLatch : E_DL_BofTiltCause := ...eBofTiltNone;` 位于 `VAR`（L62–L79）段内 | OK |
| 所有引用是否都在声明作用域内 | 引用行号枚举 | 引用 8 处：L119 / L123 / L128 / L134 / L199 / L223（写）、L231（读判据）、L243（出口回放）—— 全部在 `FUNCTION_BLOCK`(L36)–`END_FUNCTION_BLOCK`(L249) 体内，VAR 段声明对全 FB 体有效 | OK |
| 是否残留裸名 `eCauseLatch` | 正则 `[^_]eCauseLatch` | **0 命中**（唯一命中均为 `_eCauseLatch`） | OK |
| 出口 `eCause` 是否因这一改少赋值 | 出口段人工读 | L242–L246 `IF _bFaultLatch THEN eCause := _eCauseLatch; ELSE eCause := _eCause;` —— **双支全覆盖，无漏支**；`_eCause` 另有 9 处写点（L117/121/126/143/152/155/158/197/208），且声明处带 `:= eBofTiltNone` 初值 | OK，未少赋值 |
| 9 个 VAR_OUTPUT 是否全赋值 | L1 `OUT_NO_ASSIGN` + 人工 | L1 报 0 条；fPosCmd(L230/235)、fVelCmd(L229/234)、bHiLimited(L239)、bLoLimited(L240)、bStallFault(L231/236)、eState(L241)、eCause(L243/245)、bError(L247)、bValid(L232/237) 全赋值 | OK |
| 「先算意图 → 最后统一过闸」 | 人工读 | 意图计算段 0–7 → 段 8 出口非有限闸 → 段 9 唯一出口段（L227–L248），顺序保持 | OK |
| 故障分支是否改写实值出口 | 人工读 | L228–L232 故障支：`fVelCmd := 0.0`、`fPosCmd := _fCmd`（按文件头 L12 声明的「冻结不伪造」策略）、`bValid := FALSE` | OK（策略已在文件头显式声明） |
| RETURN 与块尾赋值并存 | grep `\bRETURN\b` | **0 命中** | OK |

> **本席不改业务代码**：本轮对件 1 未做任何写入（仅读取 + 派生副本），修复动作全部归属 S6。

### 3.2 件 2 · `_fSumU` 求上移 + 显式初值（首裁 MINOR）

| 核查项 | 方法 | 实测 | 判定 |
|---|---|---|---|
| `_fSumU` 是否只有 1 个写点 | grep `_fSumU` | 4 处命中：L66 声明（含 `:= 0.0` 初值，非体写点）、L187 注释、**L188 唯一体写点** `_fSumU := _afU[1]+_afU[2]+_afU[3];`、L190 读点 | OK，体写点唯一 |
| 写点是否在出口闸读点之前 | 行号 | 写 L188 < 读 L190（同一 `_bOutFin` 表达式内），**同拍值参与闸判** | OK（首裁缺陷已消除） |
| 求和上移是否跨过任何 `_afU` 写入 | 枚举全部 `_afU[...] :=` 写点 | 写点：L118 / L127 / L129 / L131 / L151 / L160 / L170（段 5），L176（段 6）——**最大写点行号 176 < 188**，求和之后到读点（L190）之间**无任何 `_afU` 写入** | OK，**算法语义未变**（求和仍是「本拍全部写完后的终值」） |
| 语义变更的可证伪证据 | 投毒样本 N7（把求和移回闸后） | L1 PASS、L2 PASS —— 说明工具都不判「闸序」，唯一能识别该回归的是本席的人工读序；因此本条结论**由人工证据支撑，非工具背书** | 已披露证据强度 |
| `VAR_OUTPUT` 名称/类型/顺序未变（7 引脚） | 声明区逐行核对 + 行数增量反证 | L47–L55 依次：`afPwrKw : ARRAY[1..3] OF LREAL` → `fPwrTotalKw : LREAL` → `bOvertemp : BOOL` → `eState : E_DL_GalvPotPhase` → `eCause : E_DL_GalvPotCause` → `bError : BOOL` → `bValid : BOOL`，**7 个**；总行数 223→224 的增量**恰好等于**新增 L187 一行注释，未见第二处编辑痕迹；L2 rc=0 ⇒ 7 个出口类型全部被 RuSTy 解析接受 | OK（注：该件未入 git、无首裁副本，故为**间接比对**，非字节全等，已如实标注） |
| 7 个输出是否全赋值 | L1 `OUT_NO_ASSIGN` + 人工 | L1 报 0；afPwrKw(L202–209 逐元素)、fPwrTotalKw(L203/210)、bOvertemp(L204/213)、eState(L216)、eCause(L218/220)、bError(L222)、bValid(L205/214) 全赋值 | OK |
| 「先算意图 → 最后统一过闸」 | 人工读 | 段 0–7 算意图 → **段 8 闸（含 L188 求和）** → 段 9 唯一最终出口（L200–L223） | OK |
| 故障分支是否改写实值出口 | 人工读 | L201–L205 故障支：三区 `afPwrKw[i] := 0.0`、`fPwrTotalKw := 0.0`、`bOvertemp := FALSE`、`bValid := FALSE`（常量安全侧，符合文件头 L13） | OK |
| RETURN 与块尾赋值并存 | grep `\bRETURN\b` | **0 命中** | OK |
| 新增 `:= 0.0` 初值是否与「每拍必写」冲突 | 控制流 | 体写点 L188 在**所有**分支之外无条件执行（段 8 顶层语句）→ 初值仅保护「本拍之前的读」，不改变稳态值 | OK |

## 四、L3 数值回代（本机无 `--numeric`，人工执行 + 脚本复算）

**工具事实披露（不可掩盖）**：`C:\Library\_tools\dl_gate.py` 源码无 `--numeric` 参数（`ap.add_argument` 全集：`--all/--changed-only/--hours/--file/--round/--strict-decl/--selftest/--json-out/--fix-structural/--apply`）。首裁 R102 已记录同一缺口。**本席不以 L1/L2 冒充 L3**，故手工回代并给出可复现算式。

| 件 | 算例来源 | 回代结果 | 量纲 | 量级 | 判定 |
|---|---|---|---|---|---|
| 件 1 | 文件头 L8–L10：125°→限 120°，fVelMax=2 °/s，fDt=0.1 s，起 100° | 限幅目标 120.0；步长上限 0.2°/拍；拍数 100；耗时 10.0 s；末拍 `_fVel = _fDiff/fDtSec ≤ 2.0 °/s`；L164 唯一除号分母 `fDtSec` 已被段 2 `(fDtSec > fEps)` 正域闸 | ° / (°/s) | 与注释「100 拍 = 10 s」逐项吻合 | **PASS** |
| 件 2 | 文件头 L7–L10：SP 460/458/462，PV 455/458/460，Kp=12，Ki=0.5，dt=0.5，fPwrMaxKw=1000 | e = [5, 0, 2] K → u = [60.0, 0.0, 24.0] % → `_fSumU` = **84.0**（本拍值）→ fPwrKw = [600, 0, 240] kW → fPwrTotalKw = 840 kW（容量 3×1000=3000 kW，未超）→ maxPv 460 < 480，不触发联锁；本拍积分增量 [1.25, 0, 0.5] % | % / kW / K | 与注释「60 / 0 / 24 % → 600 / 0 / 240 kW」**完全一致** | **PASS** |

> 件 2 代码内**无真实除法**（仅注释与单位里的 `/`），因此其 L3 意义是「系数链量纲/量级回代」，已做；件 1 含 1 处真实除法，分母闸已核。

## 五、负向对照（闸自身有效性，7 样本）

样本目录：`_Staging_Raw/2026-12-01/_negctl_R102/`（全部为副本，**未触碰 DL_* 源文件**）；脚本 `_negctl_r102.py`。

| 样本 | 期望 | L1 | L2 | 结论 |
|---|---|---|---|---|
| N1 缺 END_IF（删件 1 L124） | BLOCK | **BLOCK · SYN_CROSS_END L248（IF L116 交叉）** | **FAIL · E006** Missing expected KeywordEndIf | 命中（双层） |
| N2 缺 END_VAR（删件 2 L72） | BLOCK | **BLOCK · SYN_STRAY_END L222 / SYN_UNCLOSED L34** | - | 命中 |
| N3 未声明符号（`_eCauseLatchGhost`） | BLOCK | **BLOCK · F_DECL_MISSING L106** | - | 命中 |
| N4 **E048 原缺陷回归**（L231 去下划线） | FAIL | PASS（**漏检**） | **FAIL · E048 Could not resolve reference to eCauseLatch** | 命中（L2 兜住）；证明本修复必要且可被回归捕获 |
| N5 单 token 污染（`_fSumU := _afU[1]+_afU[2]+;`） | FAIL | PASS（**漏检**） | **FAIL · E007** expected expression but found ; | 命中（L2 兜住） |
| N6 缺 END_METHOD（METHOD 直落 END_FUNCTION_BLOCK，合成件） | BLOCK | **BLOCK · SYN_CROSS_END L10（METHOD L5）** | - | 命中 |
| N7 **闸序回退**（求和移回出口闸之后，复现首裁 MINOR） | 期望被抓 | PASS | **PASS（无工具可判）** | **未命中——已知工具空洞，只能由 S4 人工判序**（已在 3.2 披露） |

- **必需 5 类命中率：L1 4/5（END_METHOD ✔ / 未声明 ✔ / END_IF ✔ / END_VAR ✔ / 单 token ✘）；L1+L2 联合 5/5。**
- 附带一例：删件 1 L101（`_bFin` 表达式的续行）→ L1 PASS、L2 未单独测，再次确认 **L1 无表达式级校验**，属工具既有缺口（首裁已记录）。
- N7 是本轮新披露的缺口：**语义顺序类缺陷（闸读上拍值）L1/L2 均不判**，本轮件 2 的 MINOR 只能靠本席人工读序确认——这也是首裁能发现它的原因，工具从未发现。

## 六、系统性发现

1. **同一错误码 ≥3 件？无。** 本轮仅 2 件，且错误码分别为 E048（已消除）与无码 MINOR，均不成族。
2. **（阻塞级，工具侧）L1 F 检「裸名漏判」缺口仍在**：`dl_gate.py` L290 只对 `v.startswith("_")` / `"rt"` 前缀做 `F_DECL_MISSING` 硬判，对「声明 `_x` / 体内写 `x`」这种**本库 E048 事故的真实形态**完全不判。本轮 N4 复现：L1 PASS、L2 E048。⇒ **L1 不可单独作为放行依据，E048 族必须靠 L2 兜底**；建议 T4/S6 在 dl_gate 增判据：对每个已声明 `_X`，若体内出现裸名 `X` 且 `X` 未声明 → BLOCK。
3. **（阻塞级，工具侧）`--numeric` L3 工具链仍缺**：persona 与首裁均假定 `dl_gate.py --numeric` 存在，实测不存在。L3 目前 100% 依赖人工回代，不可审计、不可批量。建议按 S4 名下优先级落地。
4. **（新披露）闸序/数据流顺序类缺陷无工具覆盖**（N7 双 PASS 为证）。建议在 dl_gate 增「出口闸读点前必须存在该量本拍写点」的简易数据流判据（识别 `_b*Fin` 表达式里出现的 `_f*`/`_af*` 是否在其前已有无条件写点）。
5. 两件共同范式「先算意图 → 最后统一过闸 → 故障支改写实值出口」**均保持完好**，无 RETURN、无块尾双出口隐患。

## 七、复现命令（每个数字均可重跑）

```bash
cd /c/Library
# L1
python _tools/dl_gate.py --file C:/Library/DL_Motion/FB_DL_BofLadleTiltAxisLimit.st --round R102-REJUDGE
python _tools/dl_gate.py --file C:/Library/DL_Algo/FB_DL_GalvZincPotTempCtrl.st  --round R102-REJUDGE
# L2（串行 + 无缓存，唯一可出正式结论的口径）
python _tools/l2_check.py C:/Library/DL_Motion/FB_DL_BofLadleTiltAxisLimit.st \
       C:/Library/DL_Algo/FB_DL_GalvZincPotTempCtrl.st --no-cache --jobs 1 \
       --out C:/Library/_Staging_Raw/2026-12-01/_l2_r102.json
# 负向对照
python _Staging_Raw/2026-12-01/_negctl_r102.py
python _tools/l2_check.py _Staging_Raw/2026-12-01/_negctl_R102/N1_missing_END_IF.st \
       .../N4_e048_relapse.st .../N5_token_poison.st .../N7_sum_after_gate.st --no-cache --jobs 1
```

- 证据文件：`_l1_r102_a.json`、`_l1_r102_b.json`、`_l2_r102.json`（rc=0/0）、`_l2_negctl_R102.json`、`_negctl_R102/_l1_*.json`。
- L2 结果明细：`FB_DL_BofLadleTiltAxisLimit.st rc=0 dep_rounds=0`；`FB_DL_GalvZincPotTempCtrl.st rc=0 dep_rounds=0`；`unverified=0`。
- 耗时（实测）：L1 2 件 ≈ 0.7 s；L2 2 件 `--no-cache` 串行 ≈ 15 s（每件重建 22 个接口预筛）；负向对照 7 样本（L1 全量 + L2 4 件）≈ 45 s。

## 八、给下游的结论

- **S0 可入库（2/2）**：`FB_DL_BofLadleTiltAxisLimit.st`、`FB_DL_GalvZincPotTempCtrl.st` —— L1/L2/L3 分层全 PASS，本席签 PASS。**S0 不得覆判。**
- **S6 本轮无事**（两件修复均判合格，无回退）。**S6 后续必办（工具侧）**：① dl_gate F 检补「裸名未声明」；② 落地 `--numeric`；③ 增「出口闸读点前须有本拍写点」判序判据。
- **挂账（不阻断入库，已记录）**：件 2 `VAR_OUTPUT` 因未入 git、无首裁副本，7 引脚未做字节级比对，仅有行数增量 + L2 rc=0 + 逐行核对三项间接证据。
- 复裁口径再次确认：**缓存命中的 PASS 不算验证**；本轮 L2 全部 `--no-cache`，`unverified=0`，无桩替代。
