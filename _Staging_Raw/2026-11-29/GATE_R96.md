# GATE R96 — 道莅工业代码库工厂 · S4 编译闸裁决报告

- **轮次**：R96
- **裁决人**：S4 编译闸门官（dlf-gatekeeper，一票否决权）
- **裁决对象**：`_Staging_Raw/2026-11-29/r96_targets.json` 列出的 40 件（DL_Motion 10 / DL_Algo 10 / DL_Base 10 / DL_Device 10）
- **裁决时间**：2026-11-29
- **编译器**：RuSTy `plc.exe` **1.0.8**（build d1f14ee, 2026-11-06）
- **L2 口径**：**串行 jobs=1 + `--no-cache` 强制重建**（禁止并发，禁止缓存命中冒充 PASS）
- **纪律声明**：本席**未修改任何 .st 业务代码**；修复一律回派 S6。

---

## 一、总裁决

| 项 | 结果 |
|---|---|
| 检出件数 | **40** |
| L1 文本机检 | **40 / 40 PASS** |
| L2 真编译 | **40 / 40 PASS**（未验证 0 ｜ 豁免 0） |
| L3 出口闸（R19~R22）+ R23 量纲 | **38 PASS / 2 FAIL** |
| **综合判定** | **PASS 38 ｜ FAIL 2 ｜ EXEMPT 0 ｜ 未验证 0** |
| L2 通过率 | **100.0%**（40/40） |
| 综合放行率 | **95.0%**（38/40） |
| L2 总耗时 | **15.8 s**（含 22 次接口预筛重建） |
| 均件耗时 | **0.40 s / 件** |
| 负向对照命中 | **10 / 11**（90.9%）；其中「可编译判定类」**10 / 10 = 100%** |
| 系统性发现 | 4 项（见第五节） |

> **结论：本批不得整批入库。** 38 件放行入库；**#18 / #37 两件阻断**，回派 S6；
> 另有 9 件带出口闸记账项，须 S6 本轮补齐（不阻断编译，阻断功能安全放行）。

---

## 二、逐件裁决表

| 序号 | 组件名 | L1 | L2 | 错误码 | 判定 | 建议动作 |
|---:|---|---|---|---|---|---|
| 1 | FC_DL_ImpedancePosCorrCalc | PASS | PASS | — | **PASS** | 入库 |
| 2 | FC_DL_ImpedanceParamCalc | PASS | PASS | MINOR: `fDampOut` 通路无边值双判（Inf 靠 L88 夹取比较兜底） | **PASS** | 入库 + S6 记录账 |
| 3 | FC_DL_AdmittanceFilterStep | PASS | PASS | — | **PASS** | 入库 |
| 4 | FC_DL_ContactDetectHystCalc | PASS | PASS | — | **PASS** | 入库（滞环方向判定见 §4.2） |
| 5 | FC_DL_ContactStiffnessEstCalc | PASS | PASS | — | **PASS** | 入库 |
| 6 | FC_DL_ComplianceRampProfileCalc | PASS | PASS | R19① `fInPosBand` 漏双判 (L25/L60) | **PASS** | 入库 + S6 本轮补判 |
| 7 | FC_DL_ComplianceOffsetLimitCalc | PASS | PASS | — | **PASS** | 入库 |
| 8 | FC_DL_ImpedanceReversalGuardCalc | PASS | PASS | R19① `fRevThr` 漏双判 (L23/L63) | **PASS** | 入库 + **S6 本轮必补**（见 §4.3） |
| 9 | FC_DL_AssemblyTiltFromTorqueCalc | PASS | PASS | — | **PASS** | 入库 |
| 10 | FB_DL_ComplianceInsertSeq | PASS | PASS | R19③ `_nAttempt` 撤使能未清 (L182-190)；R19⑤ 撤使能后 tonPhase.Q 可置故障 (L192-199) | **PASS** | 入库 + S6 记账 |
| 11 | FC_DL_MsaRepeatabilityCalc | PASS | PASS | — | **PASS** | 入库 |
| 12 | FC_DL_MsaReproducibilityCalc | PASS | PASS | — | **PASS** | 入库 |
| 13 | FC_DL_MsaGrrRatioCalc | PASS | PASS | — | **PASS** | 入库（签名核验见 §4.3） |
| 14 | FC_DL_MsaPartVariationCalc | PASS | PASS | — | **PASS** | 入库 |
| 15 | FC_DL_MsaTotalVariationCalc | PASS | PASS | — | **PASS** | 入库 |
| 16 | FC_DL_MsaNdcCalc | PASS | PASS | — | **PASS** | 入库 |
| 17 | FC_DL_MsaBiasCalc | PASS | PASS | — | **PASS** | 入库 |
| 18 | FC_DL_MsaLinearityCalc | PASS | PASS | **R19-NF-EXIT** 出口结果未双判 (L92-96) | **FAIL** | **交 S6**（见 §3-F1） |
| 19 | FC_DL_MsaStabilityChk | PASS | PASS | — | **PASS** | 入库 |
| 20 | FB_DL_MsaGrrStudySeq | PASS | PASS | R19③ 三层号撤使能未清 (L174-181)；R19⑤ tonPhase.Q 可置故障；`_nPlan` INT 溢出无饱和闸 (L161-163) | **PASS** | 入库 + S6 记账 |
| 21 | FC_DL_OneHotEncodeWord | PASS | PASS | — | **PASS** | 入库（行数 50，超派单上限，仅备注） |
| 22 | FC_DL_OneHotDecodeWord | PASS | PASS | — | **PASS** | 入库 |
| 23 | FC_DL_OneHotMultiChk | PASS | PASS | — | **PASS** | 入库 |
| 24 | FC_DL_BinaryToThermometerWord | PASS | PASS | — | **PASS** | 入库 |
| 25 | FC_DL_ThermometerToBinaryWord | PASS | PASS | — | **PASS** | 入库 |
| 26 | FC_DL_ThermometerMonoChk | PASS | PASS | — | **PASS** | 入库 |
| 27 | FC_DL_OneHotStairPairCalc | PASS | PASS | — | **PASS** | 入库 |
| 28 | FC_DL_OneHotStepShift | PASS | PASS | — | **PASS** | 入库 |
| 29 | FC_DL_BitDensityCalc | PASS | PASS | — | **PASS** | 入库 |
| 30 | FB_DL_OneHotSelectorSeq | PASS | PASS | R19③ `_nIdx` 撤使能未清 (L167-174)；方向-区间不一致可 livelock (L126) | **PASS** | 入库 + S6 记账 |
| 31 | FC_DL_SsiFrameParityCalc | PASS | PASS | — | **PASS** | 入库 |
| 32 | FC_DL_SsiFrameAssemble | PASS | PASS | R23 头部手算例值错（`0x1234` 当 12 位字段） | **PASS** | 入库 + S6 改注释 |
| 33 | FC_DL_SsiPosFieldExtract | PASS | PASS | — | **PASS** | 入库 |
| 34 | FC_DL_SsiBitLenValidChk | PASS | PASS | — | **PASS** | 入库 |
| 35 | FC_DL_SsiPosJumpChk | PASS | PASS | — | **PASS** | 入库 |
| 36 | FC_DL_BissCrc6Calc | PASS | PASS | — | **PASS** | 入库 |
| 37 | FC_DL_BissFrameTimeCalc | PASS | PASS | **R19-NF-EXIT** `_fUs`/`_fTUs` 未双判 (L70-71, L93-94) | **FAIL** | **交 S6**（见 §3-F2） |
| 38 | FC_DL_SsiTurnSplitCalc | PASS | PASS | — | **PASS** | 入库 |
| 39 | FC_DL_BissAckBitChk | PASS | PASS | MINOR: `N_BITS_MAX` 死常量（L31 声明，L48 用字面量 32） | **PASS** | 入库 + S6 清死码 |
| 40 | FB_DL_SsiReadSeq | PASS | PASS | — | **PASS** | 入库（出口闸为 4 个 FB 中最完备） |

**L1 分层**：40/40 PASS（BLOCK 0 ｜ MAJOR 0）
**L2 分层**：40/40 PASS ｜ 未验证（桩替代）0 ｜ 豁免 0
**L3 分层**：38/40 PASS（出口闸 + 量纲回代）

---

## 三、FAIL 明细（派 S6，不经 S3）

### F1 · FC_DL_MsaLinearityCalc — `R19-NF-EXIT`

| 项 | 内容 |
|---|---|
| 文件 | `C:\Library\DL_Algo\FC_DL_MsaLinearityCalc.st` |
| 行号 | **L92-96**（计算与出口）；关联 L63-70（元素只查有限性） |
| 错误码 | `R19-NF-EXIT`（非有限值可达 REAL 实值出口） |
| L1 / L2 | 均 PASS —— **编译闸无法捕获，属出口闸缺陷** |

**缺陷链**（可复现）：
1. L63-70 对 `afRef[nI]` / `afBias[nI]` 只做「是否有限」双判，**不查量级**；
2. L83 `_fSxx := _fSxx + _fDx * _fDx` —— 当 `|afRef[k]| > 1.84e19` 时 `_fDx*_fDx` 溢出为 `Inf`；
3. L87 `IF _fSxx <= 0.0` —— `Inf <= 0` 为 FALSE，**闸放行**；
4. L92 `_fSlope := _fSxy / _fSxx` —— 若同时 `_fSxy = Inf`，则 **`Inf/Inf = NaN`**；
5. L93 `fIntercept := _fMeanY - _fSlope*_fMeanX` = **NaN**；L94 `fPctLin := 100.0*ABS(NaN)` = **NaN**；
6. L96 `FC_DL_MsaLinearityCalc := _fSlope` = **NaN** —— **NaN 直达 REAL 实值出口，全程无拦截**。

同批其余 37 个含 REAL 出口的件均在出口前做了结果双判（如 #13 L58-59、#2 L77、#5 L96、#19 L77），**本件为口径不一致的孤立缺口**。

**最小修复建议**（S6，行为零变更以外补闸）：
```st
(* 追加于 L91 END_IF 之后、L92 之前或 L94 之后 *)
IF (_fSlope <> _fSlope) OR ((_fSlope - _fSlope) <> 0.0)
   OR (fIntercept <> fIntercept) OR ((fIntercept - fIntercept) <> 0.0)
   OR (fPctLin <> fPctLin) OR ((fPctLin - fPctLin) <> 0.0) THEN
    fIntercept := 0.0;      // 安全值
    fPctLin    := 0.0;
    _fSlope    := 0.0;
    eErr := 16#0002_1201;   // 复用非有限入参码
    bBad := TRUE; bOk := FALSE;
    FC_DL_MsaLinearityCalc := 0.0;
    RETURN;
END_IF
```

---

### F2 · FC_DL_BissFrameTimeCalc — `R19-NF-EXIT`

| 项 | 内容 |
|---|---|
| 文件 | `C:\Library\DL_Device\FC_DL_BissFrameTimeCalc.st` |
| 行号 | **L70-71**（计算）、**L72-77**（双判范围不全）、**L93-94**（出口） |
| 错误码 | `R19-NF-EXIT` |
| L1 / L2 | 均 PASS —— 编译闸无法捕获 |

**缺陷链**（**已数值实证**，阈值 `fClockHz < nBitLen·1e6 / REAL_MAX = 1.175e-31`）：
1. L55-56 对 `fClockHz` 做双判（NaN/Inf），L62 只闸 `fClockHz <= 0.0` —— **无下限量级闸**；
2. L67 `_fSec := INT_TO_REAL(nBitLen) / fClockHz`：取 `nBitLen=40`、**`fClockHz=1e-32`** → `_fSec = 4e33`（**有限**，`REAL` 上限 `3.4028e38`）；
3. L72 `(_fSec - _fSec) <> 0.0` → `4e33 - 4e33 = 0.0` → **闸放行**（`_fSec` 确为有限值，双判无法识别"有限但过大"）；
4. L68 `_fUs := _fSec * 1e6` = `4e39` → **溢出为 `Inf`**；L70 `_fTUs := _fUs * 1.5` = **`Inf`**；
5. L72-77 的双判只覆盖 `_fSec` 与 `_fTMs`，**未覆盖 `_fUs` / `_fTUs`**；
6. L93 `fFrameUs := _fUs` → **Inf 直达 REAL 实值出口**；L94 `fTimeUs := _fTUs` → **Inf**。

**复现实验（单精度模拟，已跑）**：

| `fClockHz` | `_fSec` | `_fUs` | `_fTUs` | L72 闸 | 出口非有限 |
|---|---|---|---|---|---|
| 1e-28 | 4e29 | 4e35 | 6e35 | 放行 | 否 |
| 1e-30 | 4e31 | 4e37 | 6e37 | 放行 | 否 |
| **1e-31** | 4e32 | **inf** | **inf** | 放行 | **是 ★** |
| **1e-32** | 4e33 | **inf** | **inf** | 放行 | **是 ★** |
| 1e-35 | 4e36 | **inf** | **inf** | 放行 | **是 ★** |

> 注：`1e-30` 不触发（`_fUs=4e37` 仍在 REAL 内），**临界点为 ~1.17e-31**；
> 这是本席初稿取值的偏差，经数值实证后已更正为 `1e-32`。

（`_fMs`/`_fTMs` 路径反而安全：L79/L84 的 `> K_MS_MAX` 对 `Inf` 恒 TRUE，会饱和到 `2.0e9`。缺口只在 µs 两个出口。）

**最小修复建议**（S6）：
```st
(* 将 L72 的 IF 条件扩展为覆盖全部四项中间量 *)
IF (_fSec <> _fSec) OR ((_fSec - _fSec) <> 0.0)
   OR (_fMs <> _fMs) OR ((_fMs - _fMs) <> 0.0)
   OR (_fUs <> _fUs) OR ((_fUs - _fUs) <> 0.0)
   OR (_fTMs <> _fTMs) OR ((_fTMs - _fTMs) <> 0.0)
   OR (_fTUs <> _fTUs) OR ((_fTUs - _fTUs) <> 0.0) THEN
```

---

## 四、分项裁决证据

### 4.1 L1 文本机检（40/40 PASS）

| 检查项 | 结果 | 证据 |
|---|---|---|
| R14 `PROPERTY`/`END_PROPERTY` | **0 命中** | 40 件全文扫描 0 处（4 个 FB 均声明「R14 零属性封装」） |
| E007 `FOR..DOWNTO` | **0 命中** | 全库 0 处；#20 以「镜像升序 `nPartIdx = nPartCnt+1-_nPart`」规避（L217） |
| E037 `LOWER_BOUND`/`UPPER_BOUND` | **0 命中** | 定长数组一律用编译期常量夹界（#14 `N_TAB_LO/HI` L27-28；#18/#19 `N_ARR_LO/HI`） |
| `SHL`/`SHR`/`ROL`/`ROR` 首参字面量 | **0 命中** | 60 处移位调用首参**全部为变量**（`wTmp`/`wMask`/`dwBit`/`uCrc`/`wBase`/`dwUp`…） |
| R2 `%I`/`%Q`/`%M` 物理地址 | **0 命中** | — |
| R1 `GVL`/`VAR_EXTERNAL` | **0 命中** | — |
| R11 `VAR` 声明分号结尾 | 合规 | 声明解析 0 处 `DECL_FORM` |
| `IF/FOR/CASE/VAR` 开闭配平 | **0 异常** | 独立复核（不经 dl_gate 构造栈）40/40 配平 |
| `(*` 与 `*)` 配平 + 全角括号 | **0 异常** | 全角 `（）` 0 命中；注释开闭数逐件相等 |
| R6 `CASE` 带 `ELSE` 兜底 | **4/4 合规** | #10 L175、#20 L167、#30 L153、#40 L158 均有 `ELSE` |
| R7 `TON`/`R_TRIG` 条件调用 | **0 违规** | 4 个 FB 的定时器/沿检测均在段 1 **顶层无条件**刷新（#10 L69-73、#20 L74-80、#30 L69-71、#40 L71-75） |
| **4 个新枚举全库唯一** | **4/4 唯一** | `E_DL_ComplInsertPhase`→`FB_DL_ComplianceInsertSeq.st` ｜ `E_DL_MsaGrrStudyPhase`→`FB_DL_MsaGrrStudySeq.st` ｜ `E_DL_OneHotSelPhase`→`FB_DL_OneHotSelectorSeq.st` ｜ `E_DL_SsiReadPhase`→`FB_DL_SsiReadSeq.st`，各自**全库 DEF=1** |
| 版本头 ASCII `VERSION:` | **0/40**（系统性 MINOR） | 40 件全部写作中文「版本：v1.0.0」，机检正则 `VERSION\s*[:：]` 不识别 → 见 §5-③ |
| 名称撞在册件 | **0/40** | registry 2081 件中无同名 |
| 码段撞在册件 | **0/40** | 1473 个在册码段区间精确比对，40 件全部为**全新码段** |

### 4.2 ★ 争议判定：第 4 号件滞环方向（S3 自报偏差 → **判定为误报，不成立**）

- **派单原文**：「`thrOn≤thrOff` 组态闸（判据用未夹原始力）」
- **S3 实现**：L54 `IF NOT (fThrOn > fThrOff) THEN` → 报故障码 `0C02`
- **本席判定**：
  - **物理正确方向 = `thrOn > thrOff`**（置位阈值必须高于释放阈值）。
    **判定依据**：正向滞环的带宽 = `thrOn - thrOff`。若 `thrOn ≤ thrOff`，带宽 ≤ 0，
    接触状态会在单一力值上抖动（力在 `thrOff` 附近时反复置位/释放），滞环功能失效。
    实测量级：默认 `thrOn=5.0 N`、`thrOff=2.0 N`，带宽 3.0 N，行为正确（L75 用 `>= fThrOn` 置位、L85 用 `<= fThrOff` 释放）。
  - **派单的 `thrOn≤thrOff` 是「报故障条件」，不是「要求条件」**。
    `NOT (thrOn > thrOff)` **≡** `thrOn <= thrOff` —— **两者逻辑完全等价**。
  - **结论：S3 不存在偏差，无需修改。** 若按字面误读为「要求 thrOn≤thrOff」，则物理方向反转，属误判。
- **附注**：判据用未夹原始力 `fForce`（L75/L85），符合 R24，**正确**。

### 4.3 ★ 签名核验：#2 / #13 与规划稿出入（S3 自报）

| 件 | 现签名 | 派单要求 | 判定 |
|---|---|---|---|
| #13 `FC_DL_MsaGrrRatioCalc` | `(fEv,fAv,fPv,fTv) → REAL`；出 `fPctGrr,fPctPv` | 「合成 GRR=√(EV²+AV²)，出 %GRR/%PV，TV 为基准，TV≤0 闸」 | **满足**：四入参齐备、三出口齐备、TV>0 闸在 L45 |
| #2 `FC_DL_ImpedanceParamCalc` | `(fMass,fOmegaN,fZeta,fStiffMax,fDampMax) → BOOL`；出 `fStiffOut,fDampOut,fOmegaUse,bClamped` | 「由 m/ω/ζ 反算 k=m·ω²、c=2ζmω，超限钳位并置 bClamped」 | **满足**：公式 L70-71 正确、钳位 L83-92、bClamped 齐备 |

- **「签名不撞在册件」核验**：registry 2081 件中 **无同名**（`FC_DL_MsaGrrRatioCalc` / `FC_DL_ImpedanceParamCalc` 均未在册），
  且 RuSTy `E004 Ambiguous callable symbol` 为 **0 次**（L2 实测）。
- **结论：签名出入不构成缺陷，允许入库。**

### 4.4 出口闸 R19~R22 五项逐项统计

| 项 | 检查内容 | 不合格件数 | 明细 |
|---|---|---:|---|
| **①** | 每个 REAL/LREAL 入参 `(x<>x) OR ((x-x)<>0.0)` 双判 + 故障时实值出口改写为安全值 | **4** | **入参漏判**：#6 `fInPosBand`(L25/L60) ｜ #8 `fRevThr`(L23/L63)<br>**出口结果漏判**：#18(L92-96) ｜ #37 `_fUs/_fTUs`(L70-71/L93-94) |
| **②** | 判据与出口同源于原始入参（不得先 LIMIT 再判超限→判据恒真） | **0** | 40/40 均先判后夹。范例：#7 用 `fOffsetIn` 判(L74/L78)后才夹取；#13 `fTv>0` 闸(L45)先于除法(L56)；#32 越宽检查(L69)先于拼帧 |
| **③** | 锁存/快照量在停车/复位/撤使能时清零 | **3（部分）** | #10 `_nAttempt` 撤使能未清(L182-190) ｜ #20 `_nPart/_nAppr/_nTrial` 撤使能未清(L174-181) ｜ #30 `_nIdx` 撤使能未清(L167-174)<br>（三者**复位沿均已清零**，仅「撤使能」路径不全） |
| **④** | 所有保持量有安全侧显式初值 | **0** | 4 个 FB 的保持量全部显式初始化：#10 L49-57 ｜ #20 L52-64 ｜ #30 L46-55 ｜ #40 L47-59。<br>范例：#9 `bOverTilt := TRUE`（L48）取**封锁侧**默认，最保守 |
| **⑤** | 后段无条件赋值覆盖前段使能/故障门 | **2** | #10：段 7 撤使能(L182)把相置 Idle 后，段 8 仍以**残留 `tonPhase.Q`**(L192) 置 `_bFault`，走 CASE 的 `ELSE` 报 `1315 相外超时` —— **使能门未能阻断后段故障置位**<br>#20：同型，段 6(L174) 后段 7 的 `tonPhase.Q`(L188) 报 `1414 相外超时` |

> **合计去重：出口闸记账不合格 9 件**（#6、#8、#10、#18、#20、#30、#37 为主体，其中 #10/#20 各中 2 项）。

### 4.5 R23 量纲回代（12 组，4 族各 ≥2 件）

| 件 | 输入 | 源码公式复算 | 头部标注 | 判定 |
|---|---|---|---|---|
| #1 Motion | F=10, v=2, c=0.5, k=40 | `(10-0.5*2)/40 = 0.225 mm` | 0.225 | 一致 |
| #3 Motion | F=50, dt=0.002, m=5, c=300 | `(2500*0+50)/2800*1000 = 17.857 mm/s` | 17.86 | 一致 |
| #12 Algo | X̄d=0.3, K2=0.5231, EV=0.4431, n=r=3 | `√(0.024627-0.021815)=0.05302 mm` | 0.05302 | 一致 |
| #16 Algo | PV=0.322, GRR=0.4463 | `⌊1.41*0.322/0.4463⌋ = ⌊1.0173⌋ = 1` | 1 | 一致 |
| #24 Base | nIdx=3, w=8, 低位起 | `0x000F`（4 个连续 1） | 16#000F | 一致 |
| #24 Base | nIdx=3, w=8, 高位起 | `0xF000`（镜像） | 16#F000 | 一致 |
| #28 Base | 0x0008(位3), w=8, up | `1<<4 = 0x0010` | 16#0010 | 一致 |
| #36 Device | frame=1, uBits=1 | `CRC=0x03` | 16#03 | 一致 |
| #36 Device | frame=0, uBits=8 | `CRC=0x00` | 16#00 | 一致 |
| #37 Device | 1 MHz, 40 bit | `40 µs`；预算 ×1.5 = `60 µs` | 40 / 60 | 一致 |
| #32 Device | 单圈 0x1234 / 12 位 | **实返 0 + bOverflow**（0x1234 需 13 位） | 「掩蔽后 16#0234，拼帧 16#5234」 | **★头部例值错** |
| #32 Device | 单圈 **0x0234** / 12 位, 多圈 0x05 / 5 位 | `0x05<<12 \| 0x0234 = 0x5234` | 期望 16#5234 | 一致（改用正确例值后） |

- **量级合理性**：全部落在物理量纲自洽区间（mm / N/mm / mm/s / µs / 位图），**无 1000 倍级量纲错位**，
  唯一口径疑点 `K_RAD_TO_DEG = 57.29577951`（#9 L35）方向**正确**（度/弧度，>1 且实为 180/π），**未触 R525**。
- **#32 定位**：`0x1234` 的 bit12 已置位，作 12 位字段必越宽；**代码 L69 判溢出并返回 0 是正确行为**，
  错在注释手算例选了越界值。建议 S6 把头部例改为 `udSingle=16#0234`（MINOR，不阻断）。

---

## 五、负向对照（闸有效性自证）

**构造 11 个已知缺陷样本**（置于 `_Staging_Raw/2026-11-29/_negctl|_neg2`，**未触碰任何业务件**），
全部走真实 L2（`--no-cache`）：

| # | 投毒手法 | 期望 | L1 | L2 实测错误码 | 命中 |
|---|---|---|---:|---|---:|
| N1 | 缺 `END_FUNCTION_BLOCK` | E007 | BLOCK | `E007 Unexpected token: expected KeywordEndFunction` | ✅ |
| N2 | 缺 `END_VAR` | E007 | BLOCK | `E007 ... expected KeywordEndVar but found 'VAR_OUTPUT'` | ✅ |
| N3 | 缺 `END_IF` | E006 | BLOCK | `E006 Missing expected Token [KeywordEndIf, KeywordElseIf, KeywordElse]` | ✅ |
| N4 | REAL 作数组下标（数组未声明） | E059 | 放行 | `E048 Could not resolve reference to arfT` | ✅（码不同） |
| **N10** | **REAL 作数组下标（数组已声明）** | **E059** | 放行 | **`E059 Invalid type LREAL for array access`** | ✅ **精确** |
| N5 | 字面量 `0.0/0.0` 直穿出口 | 除零 | 放行 | `E123 Division by Zero` | ✅ |
| N6 | 重复声明同名变量 | E004 | 放行 | `E004 udMultiField: Duplicate symbol` | ✅ |
| N7 | 缺 `END_METHOD` | E007 | BLOCK | `E007 ... expected expression but found METHOD` | ✅ |
| N8 | 未声明符号 `_bGhost` | E048 | BLOCK | `E048 Could not resolve reference to _bGhost` | ✅ |
| N9 | 单 token 污染 `FUNCTION`→`FUNTION` | E007 | BLOCK | `E007 ... expected StartKeyword but found FUNTION` | ✅ |
| **N11** | **运行期 NaN 直穿出口（`fOut := fIn`，语法全合法）** | — | 放行 | **`PASS`（未捕获）** | ❌ **闸固有盲区** |

**命中率**：
- **可编译判定类：10 / 10 = 100%** —— 闸对结构性/语义性缺陷**零漏判**，且 N10 精确报出 `E059`。
- **含安全语义类：10 / 11 = 90.9%** —— N11 为**编译器能力边界**（运行期 NaN 属数据流语义，非静态可判），
  **不是闸失效**。此结果**正是本席坚持逐件人工过 R19 出口闸的理由**：编译 PASS **不等于**安全，
  NaN 直穿只能由 R19 拦截。**任何以「L2 全绿」替代出口闸的做法均被本席否决。**

**L1 vs L2 分工实测**：N4/N5/N6 三项 L1 放行、L2 全部命中 —— 证明「L1 通过」绝不等于「L2 通过」。

---

## 六、系统性发现（同码 ≥3 件或全批共性）

### ① 40/40 缺 ASCII `VERSION:` 头（MINOR，不阻断）
- **现象**：全部 40 件写作中文「版本：v1.0.0」，`dl_gate.VER_HEADER` 正则 `VERSION\s*[:：]` 字面匹配 ASCII `VERSION`，故 40/40 报 MINOR。
- **影响**：不阻断（MINOR 级）；但「版本头与 registry version 一致性核对」因此**全批失效**（`VER_MISMATCH` 从未触发）。
- **建议**：S0 定口径 —— 要么 S6 统一改 40 件头为 `VERSION: 1.0.0`，要么改闸正则接受 `版本[:：]\s*v?`。**建议后者**（批量改头易引入 mtime 抖动，污染 L2 缓存指纹）。

### ② 4 个 FB 的「撤使能后定时器残留」同型缺陷（2 件，MAJOR）
- #10、#20 均在「撤使能闸」之后仍有 `IF tonPhase.Q THEN _bFault := TRUE`。
  `tonPhase.IN` 在**段 1**（使能门之前）就按旧相计算，撤使能同拍 `Q` 可能已为真 →
  报出 `1315 / 1414「相外超时」`，**把正常撤使能误报为故障并锁存**。
- **修法建议**：把两处超时判据改为 `IF tonPhase.Q AND bEnable THEN`，或把段 8/段 7 整体移到使能门之前。

### ③ `dl_gate.py` 三项覆盖缺口（工具链，非业务）
| 缺口 | 后果 | 本轮处置 |
|---|---|---|
| **无 `--numeric` 选项**（人格文件提及，源码 0 处实现） | R23 数值回代无法自动化 | 本席**逐件手算 + Python 数值复算**完成（§4.5），并在报告中公开此工具缺口 |
| `--selftest` 仅 5 个正例（人格文件要求 10 正例） | 回归集正例不足，改判据时易过拟合 | 本轮 selftest **PASS（10 反例 + 5 正例全过）**；建议补齐 5 个正例 |
| 不检查 E037 / `SHL` 字面量 / R7 条件调用 / 全角括号 | 该 4 项无闸覆盖 | 本席补专项脚本扫描，**40/40 干净**（§4.1）；建议并入 `dl_gate.py` |

### ④ 定长数组族（#14/#18/#19/#20/#32/#33/#38）夹界口径已统一，但**结果量级未设闸**（2 件越界，见 F1/F2）
- 该族对「索引越界」防护完备（编译期常量 + 先夹后用 + 循环封顶 32），**E037/E059 零风险**；
- 但对「**中间量溢出为 Inf/NaN**」只有 #13/#19/#5/#2 做了结果双判，**#18/#37 漏做**。
- **建议**：在库规范中固化「含 `*`/`/`/`SQRT` 的出口必经一次结果双判」，并加入 `dl_gate.py` 静态锚点（可检 `SQRT(` / `* _` 后 3 行内有无 `<> x` 模式）。

---

## 七、给各席的派单

| 接收方 | 内容 |
|---|---|
| **S6**（修复） | **必修（阻断）**：F1 `FC_DL_MsaLinearityCalc` L92-96 ｜ F2 `FC_DL_BissFrameTimeCalc` L70-71/L93-94<br>**本轮记账（不阻断，须同轮补）**：#6 `fInPosBand` ｜ #8 `fRevThr`（**优先，保护功能失效安全方向错误**）｜ #10 `_nAttempt` + 段 8 加 `bEnable` ｜ #20 三层号 + 段 7 加 `bEnable` + `_nPlan` 饱和 ｜ #30 `_nIdx` + 方向-区间一致性闸 ｜ #32 头部例值 ｜ #39 清死常量 ｜ #2 `fDampOut` 补双判 |
| **S6 复裁** | 修复后**必须回本席复裁**，且须 `--no-cache` + `touch` 重建 mtime（**缓存命中 PASS 不得作为修复验证依据**） |
| **S0**（执行） | 按本表执行：**38 件入库**；**#18 / #37 隔离**，不得写入 registry / JSONL；不得覆判 |
| **S3** | #4 滞环方向**判定为误报，实现正确**，无需返工；#2/#13 签名出入**不构成缺陷** |

---

## 八、可复现命令

```bash
# L1 全量（含自检回归）
python C:/Library/_tools/dl_gate.py --selftest
python -c "import sys;sys.path.insert(0,'C:/Library/_tools');import dl_gate,json,os;reg=dl_gate.load_registry_index();[print(dl_gate.gate_file(os.path.join('C:/Library',x['category'],x['name']+'.st'),reg)['verdict']) for x in json.load(open('C:/Library/_Staging_Raw/2026-11-29/r96_targets.json',encoding='utf-8'))]"

# L2 串行真编译（严禁 --jobs>1）
python C:/Library/_tools/l2_check.py --no-cache --out C:/Library/_Staging_Raw/2026-11-29/_l2_r96.json \
  DL_Motion/*.st DL_Algo/*.st DL_Base/*.st DL_Device/*.st   # 实际按 r96_targets.json 逐件传入

# 负向对照
python C:/Library/_tools/l2_check.py --no-cache --batch-dir C:/Library/_Staging_Raw/2026-11-29/_negctl
python C:/Library/_tools/l2_check.py --no-cache --batch-dir C:/Library/_Staging_Raw/2026-11-29/_neg2
```

**副产物**：`_l1_r96.json`（L1 逐件）｜ `_l1_gap.json`（闸缺口专项）｜ `_l2_r96.json`（L2 逐件）｜ `_negctl/`、`_neg2/`（负向样本）

---

*本报告由 S4 编译闸门官出具。L1/L2/L3 全部真跑，无一项以文本机检冒充编译结论；未修改任何业务代码。*

---

# 九、返修复裁（S4 第二轮 · 最终裁决）

- **复裁时间**：2026-11-29（首裁之后；本节为**追加**，首裁全文保留于上）
- **复裁范围**：`r96_targets.json` 全 **40 件**（不抽检、不白名单）
- **触发原因**：首裁 38 PASS / 2 FAIL（#18/#37）；S5 另报 5 件 MAJOR；S6 已改 **7 件 / 7 处**
- **L2 口径**：`python C:\Library\_tools\l2_check.py --no-cache <40 files>`，**串行 jobs=1**，接口预筛**缓存重建**（日志实测「缓存 重建」），**无一条缓存命中被计入 PASS**
- **复裁纪律**：本席**未修改任何 .st**；两处 FAIL 只报不修，最小修法已给出行号级补丁

## 9.1 复裁分层统计（必须分层，禁止只给总通过率）

| 层 | 结果 | 说明 |
|---|---|---|
| **L1** 文本机检 | **40 / 40 PASS** | BLOCK 0 ｜ MAJOR 0 ｜ MINOR 40（VER_HEADER 系统性）｜ WARN 23 |
| **L2** 真编译（串行 no-cache） | **40 / 40 PASS** | 未验证（桩替代）**0** ｜ 豁免 0 ｜ 依赖补轮 0 |
| **L3** 出口闸 + R19 三集合 + 量纲 | **38 / 40 PASS** | FAIL 2：#6 `R19-NF-IN` ｜ #30 `R146-LIVELOCK` |
| **综合** | **PASS 38 ｜ FAIL 2 ｜ EXEMPT 0 ｜ 未验证 0** | 可入库 **38 件** |

### 与首裁的差异（逐条交代，不含糊）

| 件 | 首裁 | 复裁 | 差异原因 |
|---|---|---|---|
| #18 FC_DL_MsaLinearityCalc | FAIL `R19-NF-EXIT` | **PASS** | S6 已加中间量闸 L88-98 + 出口复检 L109-118，数值实证无回归 |
| #37 FC_DL_BissFrameTimeCalc | FAIL `R19-NF-EXIT` | **PASS** | S6 已加频域闸 L65-70 + 五中间量闸 L77-81，11 类投毒全拒 |
| #8 FC_DL_ImpedanceReversalGuardCalc | PASS+记账 | **PASS**（记账闭合） | fRevThr 已入闸，正常组态数值实证不误跳 |
| #10 FB_DL_ComplianceInsertSeq | PASS+记账×2 | **PASS**（记账闭合） | _nAttempt 清零 + 超时判据串 bEnable |
| #20 FB_DL_MsaGrrStudySeq | PASS+记账×3 | **PASS**（2 项闭合／1 项遗留） | 三层号+双看门狗已修；`_nPlan` 饱和仍未做（MINOR 记账） |
| #24 FC_DL_BinaryToThermometerWord | PASS | **PASS**（+口径 MINOR 待裁） | nIdx+1 回绕已修；但「0→全0」口径不成立，需 S0 裁定 |
| #30 FB_DL_OneHotSelectorSeq | PASS+记账（livelock） | **FAIL `R146-LIVELOCK`** | **记账到期未兑现**：S6 声称修 lifelock，穷举实测交叉区间+回绕 12/20 组仍静默卡死 |
| #6 FC_DL_ComplianceRampProfileCalc | PASS+记账（fInPosBand） | **FAIL `R19-NF-IN`** | **记账到期未兑现**；且 R19 升级为三集合后，入参漏判不再允许挂账 |

> **本席声明**：复裁把 #6/#30 从「PASS+记账」改判 FAIL，不是我改了尺子，而是 ① 首裁已签发「本轮记账、须同轮补」的承诺，S6 本轮**未执行**；② R19 口径本轮升级为「入参 ∪ 中间量 ∪ 出口」三集合，#6 正是该口径下的典型缺口；③ #30 的 livelock 在合法组态下可静默发生（不报码），属功能失效，不能以「不阻断编译」结案。

## 9.2 七件返修件逐件核验（修对了没 + 有无引入新缺陷）

| # | 件 | 修对了没 | 是否引入新缺陷（逐条实测） | 判定 |
|---|---|---|---|---|
| 18 | FC_DL_MsaLinearityCalc | **是**。中间量闸 L88-98 覆盖 `_fSxx/_fSxy/_fMeanX/_fMeanY`，出口复检 L109-118 覆盖 `_fSlope/fIntercept/fPctLin`，两处均把**返回值 + 两个实值出口**写 0.0 后 RETURN | **无**。正常量级无回归：SLOPE=2.0（x=1..5,y=2x+1）→ 2.0 ／ SLOPE=-2 → -2.0 ／ 头部例值 → 0.01（截距 float32 舍入 3e-8，与 0.0 等价）／ 1e-6 级 → 1e-6 ／ 1e19 级 → 1e-19，**全部 bOk=TRUE、零误判**。投毒：1.84e19 溢出、Inf、NaN、Sxx=0、3.4e38 偏倚 → 5/5 回 0.0+bBad，**NaN/Inf 零直穿**。三出口写 0.0 只发生在 RETURN 分支，正常路径不受影响 | **PASS** |
| 37 | FC_DL_BissFrameTimeCalc | **是**。频域闸 L65-70（1 kHz~1 GHz、位长 1..4096、ratio>0）+ 五中间量闸 L77-81（`_fSec/_fUs/_fMs/_fTUs/_fTMs` 全双判）| **无**。区间闸**完整包含** BiSS 合法域 100 kHz~10 MHz：100k→400µs／200k→200µs／500k→80µs／1M→40µs／2.5M→16µs／5M→8µs／10M→4µs，全 bOk=TRUE；1e-31、1e-32 这两个首裁认定的爆点现被区间闸在除法**之前**拦下（eErr=0E02）。四时间出口只在故障分支写 T#0MS，正常路径按实算赋值（1MHz 下 tFrame 合法截为 T#0MS，头部 L6-7 已声明亚毫秒走 fFrameUs）→ **不污染** | **PASS** |
| 8 | FC_DL_ImpedanceReversalGuardCalc | **是**。`fRevThr` 已从 L23 单点比较并入 L63-65 双判（含 NaN 自反 + Inf 差值 + `<=0`）| **无**。正常组态（thr=2.0, dt=0.001）四组实测：稳态 F5→5 不跳／翻转但幅值 1N<2N 不跳／真反冲 F8→5 bTrip=TRUE、计数+1／纯下降不跳 → **无误跳闸**。异常阈值（0.0／-1.0／NaN／Inf）一律 bTrip=TRUE 且 eErr=1102、bBad=TRUE，属**注释已声明的保守侧动作（fail-safe）**，非缺陷。`_fDf` 未直闸但经 `_fSlope` 闸(L87)后 RETURN，无泄漏 | **PASS** |
| 10 | FB_DL_ComplianceInsertSeq | **是**。`_nAttempt:=0` 已进撤使能段(L186)、`tonPhase.IN:=FALSE`(L188)、超时判据改为 `(tonPhase.Q) AND bEnable`(L194) | **无**。真值表 4/4：bEnable=TRUE 时新判据 ≡ 原判据（超时照常触发，**未被时序差永久屏蔽**）；bEnable=FALSE 时一律屏蔽（虚假超时已消除）。`tonPhase.IN:=FALSE` 为**调用后字段写**，RuSTy 编译通过，且下一拍段 1 由 `tonPhase(IN:=…)` 重算，**无状态残留**（与 `_bTimerEn` 已因相迁 Idle 变 FALSE 一致，属冗余防御、无副作用） | **PASS** |
| 20 | FB_DL_MsaGrrStudySeq | **是**。`_nPart/_nAppr/_nTrial` 撤使能清(L178-180)、双看门狗 IN 复位(L182-183)、两条超时判据串 bEnable(L190/L195) | **无**。同 #10 真值表：bEnable=TRUE 时两判据等价原式（漏采 1402 / 相超时 1411-1414 照常触发）。**遗留（非新引入）**：`_nPlan` 累乘无溢出饱和（L161-163）、`nPartIdx := nPartCnt+1-_nPart` 无溢出保护（L224）→ MINOR 记账 | **PASS** |
| 24 | FC_DL_BinaryToThermometerWord | **是**。满量程分支 `nIdx >= nWidth → nOn := nWidth`(L57-63)，彻底切断 `nIdx+1` 在 INT_MAX 的回绕通道 | **无**，但 **口径需 S0 裁定**。四边界实测：**nWidth=8**：nIdx=0→`16#0001`（1 个 1）／nIdx=7→`16#00FF`／nIdx=8→`16#00FF`+bSat／nIdx=32767→`16#00FF`+bSat（**不回绕、不空掩码**）；**nWidth=16**：nIdx=0→`16#0001`／15→`16#FFFF`／16→`16#FFFF`+bSat／32767→`16#FFFF`+bSat。→ 「满量程→全1」**满足**；**「0→全0」不满足**（实为 `16#0001`）。原因是本族口径为 **n → n+1 个 1**（L5-6 明示、L7 手算例同口径），且与 #25 解码口径（「连续 1 个数 − 1」，`16#0001`→0）**互逆自洽**，故判**非缺陷**；若 S0 裁定须用标准温度计码（n 个 1），则 #24 `nOn := nIdx + 1`→`nOn := nIdx` 并同步 #25/#26 与三处头部例值，属**跨 3 件口径变更**，不由本席擅改 | **PASS（口径待裁）** |
| 30 | FB_DL_OneHotSelectorSeq | **部分**。方向-区间一致性闸（L103-110）与 MOD 归一（L140-145）**只解决了一半** | **是（功能性未生效）**。① 合法降序 `7→0, bDirUp=FALSE`：回绕与饱和两模式**均正常推进**，饱和模式可达 `bDone`（7 步到 0 后置 bDone）→ **闸不误杀**；顺向组态 MOD 无副作用。② 但**交叉区间 + 回绕**（合法组态，L86-88 组态闸放行）**静默卡死**：nWidth=16 穷举相邻 40 组，**12 组步数=0、位号冻结在起点**（`7→0 升`、`7→3 升`、`10→7 升`、`3→7 降`、`7→15 降`…），仅当升序起点恰为 `nWidth-1`、降序起点恰为 `0` 才可推进；`0→15 降` 更退化为在 0↔15 间来回。根本原因：MOD 只把序号归一进 `[0,nWidth-1]`，**L146 边界判据仍是 `_nIdx > nEndBit` 的线性比较**，交叉区间首步 `start+1` 即「越界」→ 立即回绕到起点，永不前进，**且不置任何故障码**（静默失效） | **FAIL** |

## 9.2b 复裁逐件表（全 40 件 · L1 / L2 / L3 / 综合）

> L2 一律为本次 `--no-cache` 串行实跑结果；L3 = 出口闸 + R19 三集合 + R23 量纲；「关键 7」为首裁 2 FAIL + S5 报 MAJOR 的返修件。

| # | 组件名 | 类 | L1 | L2 | L3 | 综合 | 错误码 | 一句话定性 | 建议动作 |
|---:|---|---|---|---|---|---|---|---|---|
| 1 | FC_DL_ImpedancePosCorrCalc | Motion | PASS | PASS | PASS | **PASS** | — | 三集合：REAL 入参 4/4 直闸；中间量 _fNum/_fK 经 _fCorr 闸(L70)间接覆盖；出口单点裁定。无泄漏路径 | 入库 |
| 2 | FC_DL_ImpedanceParamCalc | Motion | PASS | PASS | PASS | **PASS** | MINOR 记账 R19-INDIRECT | 入参 5/5 直闸；_fC 无直接双判但 Inf 被 L90 clamp 兜底，NaN 需 0*Inf（fMass>0 已闸）不可达 | 入库 + S6 补 _fC 双判 |
| 3 | FC_DL_AdmittanceFilterStep | Motion | PASS | PASS | PASS | **PASS** | MINOR 记账 R19-INDIRECT | 入参 6/6 直闸；_fVelSi 闸(L95)→_fVel 即使 Inf 也被 L102-110 clamp 兜底 | 入库 + S6 补 _fVel 双判 |
| 4 | FC_DL_ContactDetectHystCalc | Motion | PASS | PASS | PASS | **PASS** | — | 无中间量、无实值出口；滞环方向 thrOn>thrOff 物理正确（首裁 §4.2 结论维持） | 入库 |
| 5 | FC_DL_ContactStiffnessEstCalc | Motion | PASS | PASS | PASS | **PASS** | MINOR 记账 R19-INDIRECT | 入参 8 项中 fStiffMin/fStiffMax 未直闸，但 NaN 被 NOT(fMax>fMin) 覆盖、fMax=Inf 无害；_fK 直闸(L96) | 入库 + S6 补两阈值双判 |
| 6 | FC_DL_ComplianceRampProfileCalc | Motion | PASS | PASS | **FAIL** | **FAIL** | **R19-NF-IN** | ★fInPosBand 既不在 L48-55 非有限闸内，L60 只判 <0.0；取 +Inf 时 L100 判据恒真→bInPos 恒为 TRUE（误报到位，非安全侧） | **交 S6** |
| 7 | FC_DL_ComplianceOffsetLimitCalc | Motion | PASS | PASS | PASS | **PASS** | — | 入参 4/4 直闸；_fOffset/_fVel 经包络/限速 clamp 有界；先判后夹（R24） | 入库 |
| 8 | FC_DL_ImpedanceReversalGuardCalc ★关键7 | Motion | PASS | PASS | PASS | **PASS** | — | ✅修复验证：fRevThr 已纳入 L63-65 双判；正常组态 fRevThr=2.0/dt=0.001 数值实证不误跳（4 组全 bTrip=FALSE）；异常阈值按保守侧跳闸（fail-safe，已注释）；_fDf 经 _fSlope 闸(L87) | 入库 |
| 9 | FC_DL_AssemblyTiltFromTorqueCalc | Motion | PASS | PASS | PASS | **PASS** | — | 入参 4/4 直闸；_fRadX/_fRadY 经 _fDegX/_fDegY 闸(L75-76)；三实值出口（fTiltX/fTiltY/fTiltMag）全分支有安全值 | 入库 |
| 10 | FB_DL_ComplianceInsertSeq ★关键7 | Motion | PASS | PASS | PASS | **PASS** | — | ✅修复验证：_nAttempt 撤使能清零(L186)、tonPhase.IN:=FALSE(L188)、超时判据串 bEnable(L194)。正常运行 bEnable=TRUE 时判据等价于 tonPhase.Q，超时照常触发（真值表 4/4 验）；R19 入参 6/6 + 出口 _fForceCmd(L219) 全闸 | 入库 + S6 记 MINOR：fPosAct-fDepthTarget 差可能溢 Inf（仅致判据漏，有看门狗兜底） |
| 11 | FC_DL_MsaRepeatabilityCalc | Algo | PASS | PASS | PASS | **PASS** | — | 三集合逐名直闸，无泄漏 | 入库 |
| 12 | FC_DL_MsaReproducibilityCalc | Algo | PASS | PASS | PASS | **PASS** | MINOR 记账 R19-INDIRECT | 入参 3/3 直闸；_fRad 直闸(L54)→_fAv=SQRT(有限非负) 数学有界；出口单点 | 入库 |
| 13 | FC_DL_MsaGrrRatioCalc | Algo | PASS | PASS | PASS | **PASS** | — | 三集合逐名直闸；TV>0 闸先于除法 | 入库 |
| 14 | FC_DL_MsaPartVariationCalc | Algo | PASS | PASS | PASS | **PASS** | — | 入参 fMeanRange 直闸；afK3Tab 元素经 _fK3 闸(L63)覆盖（机检假阴性已人工澄清） | 入库 |
| 15 | FC_DL_MsaTotalVariationCalc | Algo | PASS | PASS | PASS | **PASS** | — | 三集合逐名直闸 | 入库 |
| 16 | FC_DL_MsaNdcCalc | Algo | PASS | PASS | PASS | **PASS** | — | 入参 3/3 直闸；_fV 闸(L49) 后 fNdcRaw:=_fV，出口无泄漏（机检假阴性已澄清） | 入库 |
| 17 | FC_DL_MsaBiasCalc | Algo | PASS | PASS | PASS | **PASS** | MINOR 记账 R19-INDIRECT | 入参 5/5 直闸；_fSe 经 fTStat 闸(L61-63)；出口 fPctBias/fTStat 回安全值 | 入库 |
| 18 | FC_DL_MsaLinearityCalc ★关键7 | Algo | PASS | PASS | PASS | **PASS** | — | ✅修复验证（首裁 F1 已闭合）：L88-98 中间量闸（_fSxx/_fSxy/_fMeanX/_fMeanY）+ L109-118 出口复检（_fSlope/fIntercept/fPctLin），两处都把返回值与两实值出口写 0.0。数值实证：SLOPE=2/-2/0.01/1e-6 全部算对（无回归误判），1.84e19 溢出投毒 5 类全部回 0+bBad，NaN/Inf 零直穿 | 入库 |
| 19 | FC_DL_MsaStabilityChk | Algo | PASS | PASS | PASS | **PASS** | — | 入参 afMean 元素在循环内闸(L67)（机检假阴性已澄清）；_fDrift 闸(L77) | 入库 |
| 20 | FB_DL_MsaGrrStudySeq ★关键7 | Algo | PASS | PASS | PASS | **PASS** | MINOR 记账（遗留） | ✅修复验证：三层号 _nPart/_nAppr/_nTrial 撤使能清(L178-180)、两看门狗 IN 复位(L182-183)、两超时判据串 bEnable(L190/L195)；正常 bEnable=TRUE 时两判据等价原式，漏采/相超时照常触发。**遗留**：_nPlan 与 nPartCnt+1-_nPart 无溢出饱和（S6 本轮未做） | 入库 + S6 补 _nPlan 饱和 |
| 21 | FC_DL_OneHotEncodeWord | Base | PASS | PASS | PASS | **PASS** | — | 无 REAL/LREAL，R19 N/A；位域闸齐全 | 入库 |
| 22 | FC_DL_OneHotDecodeWord | Base | PASS | PASS | PASS | **PASS** | — | 无 REAL/LREAL，R19 N/A；零热/多热双出口显式报错 | 入库 |
| 23 | FC_DL_OneHotMultiChk | Base | PASS | PASS | PASS | **PASS** | — | 无 REAL/LREAL，R19 N/A | 入库 |
| 24 | FC_DL_BinaryToThermometerWord ★关键7 | Base | PASS | PASS | PASS | **PASS** | MINOR 口径待裁 | ✅修复验证：INT_MAX 不再走 nIdx+1 回绕（L57-63 满量程直取 nWidth）。四边界实测 nWidth=8：nIdx=0→16#0001 ／ 7→16#00FF ／ 8→16#00FF+bSat ／ INT_MAX→16#00FF+bSat；nWidth=16 时 nIdx=15→16#FFFF。**「0→全0」不成立**：本族口径为 n→n+1 个 1（L5-6 明示），与 #25 解码（连续 1 个数−1）互逆自洽，非缺陷但需 S0 裁定 | 入库 + S0 确认温度计码口径 |
| 25 | FC_DL_ThermometerToBinaryWord | Base | PASS | PASS | PASS | **PASS** | — | 无 REAL/LREAL，R19 N/A；与 #24 互逆自洽（0x0001→0） | 入库 |
| 26 | FC_DL_ThermometerMonoChk | Base | PASS | PASS | PASS | **PASS** | — | 无 REAL/LREAL，R19 N/A | 入库 |
| 27 | FC_DL_OneHotStairPairCalc | Base | PASS | PASS | PASS | **PASS** | — | 无 REAL/LREAL，R19 N/A；零热/多热闸齐全 | 入库 |
| 28 | FC_DL_OneHotStepShift | Base | PASS | PASS | PASS | **PASS** | — | 无 REAL/LREAL，R19 N/A；SHL 首参为变量 | 入库 |
| 29 | FC_DL_BitDensityCalc | Base | PASS | PASS | PASS | **PASS** | — | 宽度 1..16 闸保证 _fDen>=1 无除零；_fDen2 闸(L58) 含值域 [0,1] | 入库 |
| 30 | FB_DL_OneHotSelectorSeq ★关键7 | Base | PASS | PASS | **FAIL** | **FAIL** | **R146-LIVELOCK** | ★方向-区间闸**不误杀**合法降序（7→0/bDirUp=FALSE 回绕与饱和两模式均可推进、饱和可达 bDone）；MOD 归一在**顺向**组态无副作用；但**交叉区间+回绕**组态静默卡死：nWidth=16 穷举 40 组中 12 组步数=0、位号冻结在起点（升序需起点恰为 nWidth-1、降序需起点恰为 0 才可推进），且不置任何故障码。根因：L146 边界判据仍用 _nIdx > nEndBit 的线性比较，环形区间首步 start+1 即越界→立即回绕。**S6 本轮修复未生效（非新引入）** | **交 S6** |
| 31 | FC_DL_SsiFrameParityCalc | Device | PASS | PASS | PASS | **PASS** | — | 无 REAL/LREAL，R19 N/A | 入库 |
| 32 | FC_DL_SsiFrameAssemble | Device | PASS | PASS | PASS | **PASS** | — | 无 REAL/LREAL；首裁 §4.5 头部例值错（MINOR，非阻断）仍未改 | 入库 + S6 改注释 |
| 33 | FC_DL_SsiPosFieldExtract | Device | PASS | PASS | PASS | **PASS** | — | 无 REAL/LREAL；移位量结构性 <32 | 入库 |
| 34 | FC_DL_SsiBitLenValidChk | Device | PASS | PASS | PASS | **PASS** | — | 无 REAL/LREAL | 入库 |
| 35 | FC_DL_SsiPosJumpChk | Device | PASS | PASS | PASS | **PASS** | — | 无 REAL/LREAL；差值先归一再比阈 | 入库 |
| 36 | FC_DL_BissCrc6Calc | Device | PASS | PASS | PASS | **PASS** | — | 无 REAL/LREAL；多项式常量为变量 | 入库 |
| 37 | FC_DL_BissFrameTimeCalc ★关键7 | Device | PASS | PASS | PASS | **PASS** | — | ✅修复验证（首裁 F2 已闭合）：频域闸 L65-70 与五中间量闸 L77-81。数值实证：合法 BiSS 时钟 100k/200k/500k/1M/2.5M/5M/10M 全部 bOk=TRUE 且 µs 值正确（1MHz/40bit→40/60µs，与头部一致），区间闸 [1e3,1e9] 完整包含 100k~10M；投毒 0/999/1.0001e9/1e-32/1e-31/位长0/4097/ratio=0/ratio=3e38/Inf/NaN 全 11 类均拒且零非有限直穿。四时间出口只在故障分支写 T#0MS，正常路径按实算赋值，无污染 | 入库 |
| 38 | FC_DL_SsiTurnSplitCalc | Device | PASS | PASS | PASS | **PASS** | — | 无 REAL/LREAL | 入库 |
| 39 | FC_DL_BissAckBitChk | Device | PASS | PASS | PASS | **PASS** | — | 无 REAL/LREAL；首裁 MINOR 死常量 N_BITS_MAX 仍在 | 入库 + S6 清死码 |
| 40 | FB_DL_SsiReadSeq | Device | PASS | PASS | PASS | **PASS** | — | 无 REAL/LREAL；出口闸最完备（4 个 FB 之首） | 入库 |

**分层小计**：L1 40/40 ｜ L2 40/40 ｜ L3 38/40 ｜ 综合 PASS 38 / FAIL 2 / EXEMPT 0 / 未验证 0

## 9.3 仍 FAIL 明细（派 S6，不经 S3）

### F3 · FC_DL_ComplianceRampProfileCalc — `R19-NF-IN`（入参非有限闸缺失）

| 项 | 内容 |
|---|---|
| 文件 | `C:\Library\DL_Motion\FC_DL_ComplianceRampProfileCalc.st` |
| 行号 | 声明 **L25** ／ 非有限闸 **L48-55（缺 fInPosBand）** ／ 组态闸 **L60（仅 `< 0.0`）** ／ 使用点 **L100** |
| 错误码 | `R19-NF-IN`（REAL 入参未做 NaN 自反 + Inf 差值双判） |
| L1/L2 | 均 PASS —— 编译闸不可能捕获（语义级） |
| 危害方向 | **非安全侧**：`fInPosBand = +Inf` 时 `ABS(fTarget - _fOut) <= +Inf` **恒真** → `bInPos` 恒为 TRUE，上层据到位标志可提前进入下一动作（误报到位） |
| 现状 | 首裁已列「本轮记账、须同轮补」，S6 本轮**未改**（mtime 仍为 00:30:43） |

**最小修法**（把 fInPosBand 并入既有 L48-55 双判，3 行）：
```st
(* 在 L54 之后、L55 的 THEN 之前追加两项条件 *)
   OR (fInPosBand <> fInPosBand) OR ((fInPosBand - fInPosBand) <> 0.0) THEN
(* 说明：L47 已是 IF 起始，L55 为 THEN，故只在 OR 序列末尾追加一行即可；
   故障分支沿用现有 L56-58 的 eErr:=16#0004_0E01 / bBad:=TRUE / RETURN，出口已是 0.0 安全值 *)
```

### F4 · FB_DL_OneHotSelectorSeq — `R146-LIVELOCK`（交叉区间回绕静默卡死）

| 项 | 内容 |
|---|---|
| 文件 | `C:\Library\DL_Base\FB_DL_OneHotSelectorSeq.st` |
| 行号 | 环形标志 **L103-110** ／ MOD 归一 **L140-145** ／ **根因：边界判据 L146** |
| 错误码 | `R146-LIVELOCK`（保护/功能不可判或原地打转，且不置故障） |
| L1/L2 | 均 PASS —— 纯运行时行为，编译不可见 |
| 复现组态 | `nStartBit=7, nEndBit=3, nWidth=16, bWrap=TRUE, bDirUp=TRUE` → 轨迹恒定 `7,7,7,…`，`nStepCnt=0`，`wOneHot` 冻结在 bit7，`bAtBound` 每拍脉冲，`bFault=FALSE`、`uCode` 无故障码 |
| 穷举结论 | nWidth=16 相邻组态 40 组中 **12 组卡死**，全部命中「交叉区间（方向与起止序相反）+ 回绕」；顺向区间与饱和模式**均正常** |
| 与首裁关系 | 首裁已判为记账项「方向-区间不一致可 livelock」；S6 本轮加的 `_bRing`/MOD **未解决**该组态（不是新引入，是**修复未生效**） |

**根因**：MOD 只把序号落回 `[0, nWidth-1]`，但 L146 仍用线性比较判边界。交叉区间升序时 `start+1 > nEndBit` 立刻成立 → `_nIdx := nStartBit` 立即回绕 → 永不推进。**必须在环形模式下改为「到达终点后继」才回绕**。

**最小修法**（只加 1 个临时变量 + 1 个判据，不动其余逻辑；`VAR` 段加 `nStop : INT; _bBound : BOOL;`）：
```st
(* 替换 L146 的 IF 头，其余 CASE 分支体保持原样 *)
IF _bRing THEN
    IF bDirUp THEN
        nStop := nEndBit + N_STEP_ONE;              // 终点后继 / successor of end bit
        IF nStop > (nWidth - 1) THEN
            nStop := N_BIT_MIN;                     // 环回 0 / ring back to zero
        END_IF;
    ELSE
        nStop := nEndBit - N_STEP_ONE;
        IF nStop < N_BIT_MIN THEN
            nStop := nWidth - 1;                    // 环回 nWidth-1 / ring back to top
        END_IF;
    END_IF;
    _bBound := (_nIdx = nStop);                     // 走完整环才回绕 / wrap only after full ring
ELSE
    _bBound := ((bDirUp) AND (_nIdx > nEndBit)) OR ((NOT bDirUp) AND (_nIdx < nEndBit));
END_IF;
IF _bBound THEN
(* 以下沿用原 L147-158 的 bWrap 二选一分支不变 *)
```
> 预期：`7→3 升` 轨迹变 `7,8,…,15,0,1,2,3,7,…`；`0→15 降` 变 `0,15,14,…,1,0,…`（不再只跑 0↔15）；顺向组态与饱和模式行为**零变更**。

## 9.4 R19 三集合覆盖率统计（本轮口径升级后的核心指标）

> 口径：对每件把 **①REAL/LREAL 入参 ②本拍 REAL/LREAL 中间量 ③REAL/LREAL 出口（含函数返回值）** 三集合**逐个列名**，确认每一名都受非有限闸覆盖，或能证明其下游通道已被闸、无泄漏路径。**只闸入参的判不完整**（S6 自述这是本轮 5/7 件的共同根因）。

| 统计项 | 结果 |
|---|---|
| 全批件数 | 40 |
| 含 REAL/LREAL（R19 适用） | **21 件**：#1 #2 #3 #4 #5 #6 #7 #8 #9 #10 #11 #12 #13 #14 #15 #16 #17 #18 #19 #29 #37 |
| R19 N/A（无 REAL/LREAL） | 19 件 |
| **三集合无泄漏（判定做全）** | **20 / 21 件** ← **唯一不达标：#6（入参 fInPosBand 缺闸）** |
| 其中「三集合逐名直闸」 | 4 / 21 件（#4 #11 #13 #15） |
| 其中「结构间接覆盖」（下游闸／clamp／数学有界，无泄漏） | 16 / 21 件 |

**逐件三集合底稿（仅列不满足「逐名直闸」的量及其兜底机制）**

| 件 | 入参缺闸 | 中间量未直闸 → 兜底 | 出口未直闸 → 兜底 | 结论 |
|---|---|---|---|---|
| #1 ImpedancePosCorrCalc | — | `_fNum/_fK` → `_fCorr` 闸 L70 | — | 无泄漏 |
| #2 ImpedanceParamCalc | — | `_fC` → L90 clamp（Inf→fDampMax；NaN 需 0*Inf，fMass>0 已闸不可达） | — | 无泄漏（记账） |
| #3 AdmittanceFilterStep | — | `_fA/_fDen` → `_fDen<=0` 闸 L88；`_fVelPrevSi` → `_fVelSi` 闸 L95 | `_fVel` → L102-110 clamp | 无泄漏（记账） |
| #4 ContactDetectHystCalc | — | 无中间量 | 无实值出口 | **全** |
| #5 ContactStiffnessEstCalc | `fStiffMin/fStiffMax`（NaN 被 `NOT(fMax>fMin)` 覆盖，`fMax=Inf` 无害） | `_fDf/_fDx/_fStiff` → `_fK` 闸 L96 + 值域闸 L103 | `fStiff` ← `_fStiff`（有界加权均值） | 无泄漏（记账） |
| **#6 ComplianceRampProfileCalc** | **`fInPosBand` ★缺** | `_fStepMax/_fDelta/_fOut` → `_fOut` 闸 L85 | — | **★泄漏（FAIL）** |
| #7 ComplianceOffsetLimitCalc | — | `_fOffset/_fVel` → 包络/限速 clamp 有界 | — | 无泄漏 |
| #8 ImpedanceReversalGuardCalc | — | `_fDf` → `_fSlope` 闸 L87 | `fSlope` ← `_fSlope` | 无泄漏 |
| #9 AssemblyTiltFromTorqueCalc | — | `_fRadX/_fRadY` → `_fDegX/_fDegY` 闸 L75-76 | `fTiltX/fTiltY` ← 上；`fTiltMag` 闸 L86 | 无泄漏 |
| #10 ComplianceInsertSeq | — | `K_FORCE_STEP` 为常量非闸对象 | `fForceCmd` ← `_fForceCmd` 闸 L219 | **全** |
| #11 MsaRepeatabilityCalc | — | — | — | **全** |
| #12 MsaReproducibilityCalc | — | `_fTerm` → `_fRad` 闸 L54；`_fAv=SQRT(有限非负)` 有界 | — | 无泄漏 |
| #13 MsaGrrRatioCalc | — | — | — | **全** |
| #14 MsaPartVariationCalc | `afK3Tab`（元素经 `_fK3` 闸 L63） | — | — | 无泄漏 |
| #15 MsaTotalVariationCalc | — | — | — | **全** |
| #16 MsaNdcCalc | — | — | `fNdcRaw` ← `_fV` 闸 L49 | 无泄漏 |
| #17 MsaBiasCalc | — | `_fSe` → `fTStat` 闸 L61-63 | — | 无泄漏 |
| #18 MsaLinearityCalc | `afRef/afBias`（元素逐个闸 L63-70） | `_fSumX/_fSumY/_fDx` → `_fMeanX/_fSxx/_fSxy` 闸 L88-91 | — | 无泄漏 |
| #19 MsaStabilityChk | `afMean`（元素在循环内闸 L67） | `_fDrift` 闸 L77 | — | 无泄漏 |
| #29 BitDensityCalc | — | `_fDen` → 宽度域闸 1..16 保证 ≥1 | `_fDen2` 闸 L58 | 无泄漏 |
| #37 BissFrameTimeCalc | — | `K_*` 为常量非闸对象 | `fFrameUs/fTimeUs` ← `_fUs/_fTUs` 闸 L77-81 | **全（本轮已补齐）** |

> **机检假阴性说明（透明披露）**：本席的三集合底稿先用脚本按 `(X<>X)` 文本模式粗筛，该模式**无法识别数组下标形式** `(afRef[nI] <> afRef[nI])` 与**经中间量闸的出口** `fSlope := _fSlope`，故脚本初稿会误报 #14/#18/#19（数组）与 #8/#10/#37（出口）为「未闸」。**上述表格已逐件读源码人工澄清**，脚本仅作底稿（`_r19_coverage_r96.py`），最终归类由本席人工复核认定。

## 9.5 出口闸与枚举唯一性复核

| 项 | 结果 |
|---|---|
| `OUT_NO_ASSIGN`（VAR_OUTPUT 从未赋值） | **0 件**（40/40 通过 `dl_gate` 出口交叉核对） |
| 故障分支是否把实值出口改写为安全值 | **40/40 合规**。7 件返修件全部在新增故障分支里显式写 0.0（#18 L94-96/L114-116 ｜ #37 L84-87 ｜ #8 L71 ｜ #10 L220 ｜ #37 四时间出口 L84-87） |
| 4 个新枚举全库唯一 | **4 / 4 DEF=1**（全库 2121 个 .st 逐文件统计）：`E_DL_ComplInsertPhase`→`FB_DL_ComplianceInsertSeq.st` ｜ `E_DL_MsaGrrStudyPhase`→`FB_DL_MsaGrrStudySeq.st` ｜ `E_DL_OneHotSelPhase`→`FB_DL_OneHotSelectorSeq.st` ｜ `E_DL_SsiReadPhase`→`FB_DL_SsiReadSeq.st` |
| R23 量纲回代（7 件返修件头部手算例） | **7/7 一致**：#18 →0.01/0.0/1.0%（float32 截距 3e-8 与 0 等价）｜#37 →40µs/60µs/T#0MS ｜#8 →slope −300、bTrip=TRUE、计数+1 ｜#24 →`16#000F`/`16#F000`/`16#00FF`+bSat；#10/#20/#30 头部无算例，改由状态机轨迹核验 |

## 9.6 负向对照（本轮新建 6 样本，闸有效性自证）

样本置于 `_Staging_Raw/2026-11-29/_neg3`（**未触碰任何业务件**），全部走真实 L2 `--no-cache`：

| # | 投毒手法 | 期望 | L1 | L2 实测 | 命中 |
|---|---|---|---|---|---|
| N1 | 缺 `END_METHOD` | E006/E007 | BLOCK `SYN_CROSS_END` L11 | `E006 Missing expected Token [KeywordEndMethod]` | ✅ |
| N2 | 未声明符号 `_bGhost` | E048 | BLOCK `F_DECL_MISSING` | `E048 Could not resolve reference to _bGhost` | ✅ |
| N3 | 缺 `END_IF` | E006 | BLOCK | `E006 Missing expected Token [KeywordEndIf, KeywordElseIf, KeywordElse]` | ✅ |
| N4 | 缺 `END_VAR` | E007 | BLOCK | `E007 Unexpected token: expected KeywordEndVar but found 'VAR_OUTPUT'` | ✅ |
| N5 | 单 token 污染 `FUNCTION_BLOCK`→`FUNTION_BLOCK` | E007 | BLOCK | `E007 Unexpected token: expected StartKeyword but found FUNTION_BLOCK` | ✅ |
| N6 | 运行期 NaN 直穿出口（语法全合法） | — | 放行 | `PASS`（未捕获） | ⭕ **已知盲区，符合预期** |

**命中率：5 / 5 = 100%**（可编译判定类）。N6 为编译器能力边界（运行期数据流语义不可静态判定），**这正是本席坚持逐件人工过 R19 三集合的理由**：L2 全绿 ≠ 安全。

## 9.7 系统性发现（本轮）

### ① 「记账」机制无闭环，导致 2 件带病入库（**流程性 MAJOR**）
- 首裁对 9 件签发「不阻断但须同轮补」的记账，S6 只做了 7 件里的 5 件半；**#6 完全未做、#30 做了但未生效**。
- 后果：若本席沿用首裁口径放行，这两件的缺陷将随「PASS」进入 registry，且此后无人再查。
- **建议 S0**：把记账项写入 `_Staging_Raw` 的机器可读待办（含件名+码+行号），返修轮**以该待办为唯一验收清单**，未清项自动落 FAIL，杜绝「口头记账」。

### ② R19 三集合口径下，16/21 件靠「间接覆盖」（**规范缺口，非阻断**）
- 仅 4 件做到逐名直闸；16 件依赖「下游闸 / clamp / 数学有界」保证无泄漏。本轮虽判无泄漏，但**可读性与可审计性差**：审阅者必须自己推「Inf 会不会传到下一个量」。
- **建议**：把「含 `*` `/` `SQRT` `MOD` 的实值出口必经一次结果双判」写进库规范，并给 `dl_gate.py` 加静态锚点（检出 `X := A * B;` 后 3 行内无 `(X<>X)` 即 WARN）。

### ③ `dl_gate.py --numeric` 至今**未实现**（工具缺口，连续两轮披露）
- 人格文件与本轮派单均引用 `dl_gate.py --numeric` 做 L3 数值回代，但源码 `grep -c numeric` = **0**，argparse 无此选项。
- 本轮 L3 由本席自建数值台 `_l3_numeric_r96.py` 完成（用 `struct` 把每次运算量化为 binary32，忠实复现「有限但过大 → Inf」），覆盖 #18/#37/#8/#24/#30 与 6 项交叉验证，**全部可复现**。
- **建议**：要么实现 `--numeric`（把本轮数值台并入），要么修正人格文件措辞，避免后续席次以「无工具」为由跳过 L3。

### ④ 边界值数值回代必须成为 S6 提交前的自检项（**方法学**）
- 本轮两处「看起来修好了」实为无效修复：#24 的 `nIdx+1` 回绕（修对了）／#30 的 MOD 归一（**修错了方向**，归一没有配边界判据改造）。若 S6 提交前跑一遍边界穷举（INT_MAX / 交叉区间 / 1e-31），可当场发现。
- **建议**：S6 交付模板加一栏「本件边界值实算表」，与本席 L3 台对齐。

## 9.8 最终可入库清单

**38 / 40 可入库**（`EXEMPT` 0，`未验证` 0）。

| 类别 | 件数 | 件名 |
|---|---:|---|
| **✅ 可入库** | **38** | FC_DL_ImpedancePosCorrCalc ｜ FC_DL_ImpedanceParamCalc ｜ FC_DL_AdmittanceFilterStep ｜ FC_DL_ContactDetectHystCalc ｜ FC_DL_ContactStiffnessEstCalc ｜ FC_DL_ComplianceOffsetLimitCalc ｜ FC_DL_ImpedanceReversalGuardCalc ｜ FC_DL_AssemblyTiltFromTorqueCalc ｜ FB_DL_ComplianceInsertSeq ｜ FC_DL_MsaRepeatabilityCalc ｜ FC_DL_MsaReproducibilityCalc ｜ FC_DL_MsaGrrRatioCalc ｜ FC_DL_MsaPartVariationCalc ｜ FC_DL_MsaTotalVariationCalc ｜ FC_DL_MsaNdcCalc ｜ FC_DL_MsaBiasCalc ｜ FC_DL_MsaLinearityCalc ｜ FC_DL_MsaStabilityChk ｜ FB_DL_MsaGrrStudySeq ｜ FC_DL_OneHotEncodeWord ｜ FC_DL_OneHotDecodeWord ｜ FC_DL_OneHotMultiChk ｜ FC_DL_BinaryToThermometerWord ｜ FC_DL_ThermometerToBinaryWord ｜ FC_DL_ThermometerMonoChk ｜ FC_DL_OneHotStairPairCalc ｜ FC_DL_OneHotStepShift ｜ FC_DL_BitDensityCalc ｜ FC_DL_SsiFrameParityCalc ｜ FC_DL_SsiFrameAssemble ｜ FC_DL_SsiPosFieldExtract ｜ FC_DL_SsiBitLenValidChk ｜ FC_DL_SsiPosJumpChk ｜ FC_DL_BissCrc6Calc ｜ FC_DL_BissFrameTimeCalc ｜ FC_DL_SsiTurnSplitCalc ｜ FC_DL_BissAckBitChk ｜ FB_DL_SsiReadSeq |
| **❌ 隔离，不得写入 registry / JSONL** | **2** | **FC_DL_ComplianceRampProfileCalc**（`R19-NF-IN`，L48-55/L60/L100）｜ **FB_DL_OneHotSelectorSeq**（`R146-LIVELOCK`，L103-110/L140-145/L146） |

## 9.9 复裁可复现命令（每个数字均可重跑）

```bash
# L1 全量（含判据回归）
python C:/Library/_tools/dl_gate.py --selftest          # → SELFTEST PASS（10 反例 + 5 正例）
python -c "import sys;sys.path.insert(0,'C:/Library/_tools');import dl_gate,json,os;reg=dl_gate.load_registry_index();T=json.load(open('C:/Library/_Staging_Raw/2026-11-29/r96_targets.json',encoding='utf-8'));[print(json.dumps(dl_gate.gate_file(os.path.join('C:/Library',x['category'],x['name']+'.st'),reg),ensure_ascii=False)) for x in T]" > _l1_r96_recheck.json

# L2 串行真编译（严禁 --jobs>1；--no-cache 强制重建接口预筛）
python C:/Library/_tools/l2_check.py --no-cache \
  --out C:/Library/_Staging_Raw/2026-11-29/_l2_r96_recheck.json \
  $(tr -d '\r' < C:/Library/_Staging_Raw/2026-11-29/_l2_cmd_recheck.txt)
#   实测输出：接口预筛 可用 22/排除 0 | 并行 1 进程 | 缓存 重建 → PASS=40 FAIL=0 TOTAL=40

# L3 数值回代（dl_gate.py 无 --numeric，本席自建台）
python C:/Library/_Staging_Raw/2026-11-29/_l3_numeric_r96.py
python C:/Library/_Staging_Raw/2026-11-29/_r19_coverage_r96.py   # 三集合机检底稿

# 负向对照（本轮 6 样本）
python C:/Library/_tools/l2_check.py --no-cache --batch-dir C:/Library/_Staging_Raw/2026-11-29/_neg3
```

**本轮副产物**：`_l1_r96_recheck.json` ｜ `_l2_r96_recheck.json` ｜ `_l2_cmd_recheck.txt` ｜ `_l3_numeric_r96.py` ｜ `_r19_coverage_r96.py` ｜ `_neg3/`（6 个投毒样本）

## 9.10 复裁过程中的工具调用事故（透明披露）

首次 L2 复裁出现 `39 FAIL / 错误码全空 / 总耗时 7s`（首裁 15.8s）。**未采信该结果**，先做诊断：
根因为**本席自身命令构造缺陷** —— 用 `open(...,'w')` 写出文件清单，Windows 换行转为 `CRLF`，`cat` 把尾随 `\r` 带入文件名，`plc.exe` 找不到文件而返回 rc=1 且无 stderr（第 40 行无尾随换行故唯一 PASS）。
修正为 `newline='\n'` + `tr -d '\r'` 后重跑得 **40/40 PASS**。
**教训**：闸门席的输出一旦异常（耗时骤降 + 错误码为空），必须先证明工具可用，再下结论 —— 否则会把工具故障误报成 39 件代码缺陷。该事故与业务代码无关，未污染任何判定。

---

*本节由 S4 编译闸门官复裁出具：L1/L2/L3 全部真跑，L2 串行 `--no-cache` 无一条缓存命中计入 PASS；未修改任何业务代码；两处 FAIL 只报不修。*
