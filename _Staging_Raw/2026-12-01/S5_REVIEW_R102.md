# S5 质量审校 · R102（40 件）

- 审校人：S5 质量审校官（独立于规划席/S6，未参与本轮任何规划与改码）
- 输入：`_r102_files.txt`（40 件，四族各 10 件），名称库 `_names_r102.txt`（2245 行），指纹库 `_dedup_fingerprints.json`（156 键 / 1549 件 / sig_groups 可查）
- 只读：**未修改任何 .st 文件**（本轮仅新建 `_s5_r102.py`、`_s5_r102_parsed.json` 与本报告）
- 汇总：**审校 40 ｜ PASS 25 ｜ MINOR 11 ｜ MAJOR 8（6 件）｜ BLOCK 0 ｜ 拒收 0**

---

## 一、三道去重（全量 40 件，全部做）

### 1.1 名称查重 —— 命中 0
规范化（去 `FB_DL_/FC_DL_/FB_/FC_/I_/ST_/E_`，小写）后对 2245 名全库比对：**40/40 无同名、无同义邻件名**（`Bof*/Galv*/Gasif*/Grain*` 四族词根在库内均首次出现）。批量内也无重名。

### 1.2 签名指纹 —— 命中 1 组（判有效变体，不拒收）
提取每件 VAR_INPUT/VAR_OUTPUT 类型序列；**先剔除全 REAL 桶**（历史假阳性来源），再剔除 `{BOOL,REAL}`、`{BOOL,LREAL,UINT}` 这类"使能位+数值域"软桶（15 件落此桶，一致判为软指纹不可单独判重）。

有序类型序列硬碰撞仅 1 组：

| 指纹 | 件 A | 件 B | 处置 |
|---|---|---|---|
| `586e4ae39210`（9 入 7 出，BOOL/LREAL/UINT 全同序） | `FC_DL_BofOffGasHeatCalc`（转炉烟气显热回收） | `FC_DL_GasifCarbonConvCalc`（气化碳转化率） | **有效变体，放行**：同构签名但物理对象、量纲（kJ/t vs %）、域闸与算例全不同，不构成重复 |

对库指纹（1549 件 sig_groups）**无命中**。

### 1.3 语义查重 —— 拒收 0，存疑放行 20 件
四族各 5 个 FB 采用同一套"TON 自复位 + CASE 单出口段 + 双 ENUM"骨架，同构度极高，但**行业对象、成因码集合、联锁清单、算例量纲**均不同（如 `BofBlow` 判碳/温终点、`GrainVent` 判通风窗口续行）。按「同族不同阶 + 新增行业约束」判**有效变体**，不拒收。

> **存疑放行清单（供 S0 复议）**：20 个状态机骨架同构，若总监认为"骨架同构 = 语义重复"，则需整体重判——本席不据此拒收，理由是每个件的成因码与联锁集不可互换。

**拒收清单：无（0 件）。**

---

## 二、12 项定向扫查

投入：C3~C5 全做 4 件（no10/20/30/40）+ 抽样 9 件（覆盖四族，共 13 件 = 32.5% ≥ 30% 且 ≥ 8 件）：`FC_DL_BofOxygenFlowCalc`(1)、`FC_DL_BofFluxChargeCalc`(2)、`FC_DL_GalvPickleAcidCalc`(11)、`FC_DL_GalvCoatingMassCalc`(13)、`FC_DL_GasifOxygenCoalRatioCalc`(22)、`FC_DL_GasifSyngasH2CoCalc`(23)、`FC_DL_GrainAirflowPerTonCalc`(31)、`FC_DL_GrainEquilMoistureCalc`(32)、`FB_DL_GrainFumigationInterlock`(36)。

| 件号 | 项 | 结论 | 行号证据 |
|---|---|---|---|
| 10 | 1 组态闸结构早退 | OK（段 4 置锁 → 段 9 迁故障相 → 段 11 出口改写常量，非"只置标志"） | 187-195 / 374-376 / 389-397 |
| 10 | 2 除子全闸 | OK（仅 1 处除，分母 `fO2FlowSp` 段 3 已闸 + 段 5 重判） | 180 / 200-202 |
| 10 | 3 非有限输入闸 | **MAJOR-4**：只覆盖 12 个 LREAL，接口实有 15 个；漏 `fHmMinT`/`fHmMinTempC`/`fO2PressMinKpa`。`fHmMinTempC=NaN` → `fHmTempC < fHmMinTempC` 恒假 → 铁水温度联锁静默失效 | 段 2 在 162-177；漏项声明 89/90/91；失效判据 233 |
| 10 | 4 单位/量纲 | OK（`DL_BBC_S2H=0.000277778` h/s，累计 36000 Nm³/h × 0.1 s = 1.0 Nm³/拍，回代一致） | 135 / 205-206 |
| 10 | 5 相迁移闸位 | OK（相内不跨相累计；`_nReblow` 仅 Reblow 相自增） | 313 / 316 |
| 10 | 6 同拍竞态 | OK（复位沿段 6 在 CASE 前，撤使能段 8 在 CASE 后，次序固定） | 210-216 / 366-371 |
| 10 | 7 锁存解除可达 | **MAJOR-5**：进 SubProbe 的前提是 `bProbeDone`(273)，进相后同拍即以同一 `bProbeDone` 判决(283)，`tonProbe.Q`(304) 与 `eBofBlowProbeFail`(17) **不可达**；测温取样相退化为单拍过场（推进与超时同源） | 273 / 283-308 |
| 10 | 8 推进/超时同源 | 同上（MAJOR-5）；另有 Reblow 以陈旧 `bProbeDone` 电平(carbon 到量即走，无新沿) | 312-314 |
| 10 | 9 TON/R_TRIG 无条件刷新 | OK（6 TON + R_TRIG 全在 CASE 外，IN 含 NOT .Q） | 149-156 |
| 10 | 10 输出全覆盖 | OK（13 个出口双支全覆盖 + 段末单点映射） | 389-417 |
| 10 | 11 信息码误置 bError | OK（`bError := _bFaultLatch`，信息码不入 bError） | 417 |
| 10 | 12 复位清单完整 | OK（清锁存/清相位/清 `_nReblow`/清 `_fO2Acc`） | 211-215 / 368-370 |
| 10 | 附：出口闸三集合并集 | **不足**：段 10 只判 `_fO2Acc`/`_fFlowDevPct`，`_fFlowAdd` 未入闸（虽经 `_fO2Acc` 间接） | 379-381 |
| 20 | 1/2/3/6/9/10/12 | OK（同骨架；六 TON 自复位 107-114；单出口段 253-273） | 107-114 / 252-273 |
| 20 | 11 信息码 | **MINOR-9**：`eGalvRinRinse`(200)/`eGalvRinDrain`(209) 两相未赋 `_eCause` → 出口 `eCause` 滞留 `eGalvRinHeating` | 200-216 / 280 |
| 20 | 附：口径自洽 | **MINOR-10**：头注释称"12 项故障码（10..21）"，ENUM 实为 11 项（10..20） | L5 vs 36-46 |
| 20 | 附：累计常量 | **MINOR-13**：段序累计硬编码 `T#100MS`，未引任务周期常量（同族其余件均有 `DL_*_DT`） | 249 |
| 30 | 1/2/9/10/11/12 | OK（`_bDom` 137-138；六 TON 自复位 119-124；单出口段 283-301；复位含 `_bFirst` 重初始化 174） | 同列 |
| 30 | 4 单位/量纲+判据 | **MAJOR-2**：`_fRateNow` 为**单拍瞬时速率**，无驻留/滤波；头注释 L8 声称"持续 tRateChk"，但无该入参、无该逻辑。0.1 s 周期 + 0.1 ℃ 分辨率下速率在 0 与 3600 ℃/h 间量化跳变 → 升温相首拍即误判 `eGasifHeatRateLow` | 142 / 219；对照 L8 |
| 30 | 4 附：算例自洽 | **MAJOR-3**：`tRamp` 默认 7200 s=2 h，而头算例 150→900 ℃ @30 ℃/h 需 25 h → 必然 `eGasifHeatRampTo`（12.5× 时间量级不符） | 73 vs L7-8；224 |
| 30 | 11 信息码 | **MINOR-11**：`Ready`(230)/`Feed`(236) 复用 `eGasifHeatRamping`，`Cut`(245) 无信息码 → 4 相共用 1 码 | 230 / 236 / 245 |
| 30 | 5/8 相迁移 | `Ready` 为单拍过场（入相条件 217 与出相条件 231 同式，恒真） → 无驻留，MINOR 记（不阻断） | 217-233 |
| 40 | 1/2/3/6/9/10/12 | OK（无浮点入参故不需非有限闸；`_bCfgOk` 100-106；五 TON 自复位 92-96；复位清 `_nStep/_nResume` 119-120） | 同列 |
| 40 | 5 相迁移/续行 | **MAJOR-6**：窗口恢复续行只回相位、**不恢复已历时**；五个 TON 因 `IN 含 NOT .Q` 自复位，Elapsed 归零 → 主通风重计 1800 s，与头注释 L9"不重头"相反 | 92-96 vs 175-185；头 L8-9 |
| 40 | 8 推进/超时同源 | **MAJOR-7**：`bFanFb` 反锁丢失只在 `Pre` 相判(139)，`Main`(1800 s)/`Cool` 相不判 → 主通风相风机反馈丢失静默 | 139 vs 146-171 |
| 40 | 10 输出值域 | **MAJOR-8**：`_nStep` 相内不自增，`nStepNo` 只可能取 0/1/4/8/10/12；"12 步（3/4/2/3）"与 `nStepNo 1..12` 声明不成立（出口值域不实） | 127-171；头 L4、出口声明 63 |
| 1 | 2/3/10/11/12 | OK（三闸：`_bNaN`/`_bInf`/`_bDom`；域外实值出口改写 0.0；单裁决段） | 域闸行 62-66 / 69-78 |
| 2 | 2 除子 | OK（`fLimeCaoPct` 正域闸，单处除） | 76 及域闸段 |
| 11 | 4 量纲（g/L 陷阱） | OK（`_fFeGen*1000/_fHead`：kg/h→g/h ÷g/L = L/h，回代 4166.7 L/h 与算例一致） | 78-79 |
| 13 | 4 量纲 | **MAJOR-1**：见第三节回代（g→kg 常数 1000 倍错） | 43 / 70 |
| 22 | 2/3/4 | OK（纯度分母合成单体后判零；`_fPurDen` 归一化回代=1.0） | 62-70 |
| 23 | 1/2/3 | OK（FOR 1..8 逐项判 NaN/负值；`_fTotal` 正域 + ≤200 % 防重复计量；`afCompPct[1]>fEps` 才除） | 49-72 |
| 31 | 2/3/4 | OK（质量、自由空间两处除前判零；回代一致） | 65-75 |
| 32 | 3/4/10 | OK（夹取后判据同源；`bClamped` 信息位，不置 bError） | 夹取段 + 裁决段 |
| 36 | 10/11 | OK（`bTagLatched` 为 VAR_OUTPUT（L49-L52 块内），**非**内部锁存量漏下划线；出口全赋值） | 44-52 / 143 |

**专项：`*Latch`/`*Prev`/`*Acc` 漏 `_` 前缀陷阱** —— 全 40 件正则全扫，4 处"裸名"命中（`nProbeCnt`@`FB_DL_BofSubLanceProbeSeq:197`、`nReblowCnt`/`fO2AccNm3`@`FB_DL_BofBlowCycleSeq:409-410`、`nCycleCnt`@`FB_DL_GasifLockHopperSeq:234`、`nRunCnt`@`FB_DL_GrainVentFanBankCtrl:193`、`bTagLatched`@`FB_DL_GrainFumigationInterlock:143`）**经声明区核对全部为 VAR_OUTPUT**，**本轮 0 例 E048 复发**。

**专项：4 个新 ENUM（实为 40 个，每 FB 2 个）跨文件重名** —— 全库 2443 个 .st 的 TYPE 名扫描：1361 个 TYPE 定义中 **38 组重名**，**全部为历史遗留**（`_all_types.st` 聚合噪声 22 组 + `E_DL_BFGCAUSE`/`E_DL_CSSSTATE`/`E_DL_PURGESTATE`/`E_DL_TEMPUNIT`/`E_DL_UNITMODE` 等真实重名 16 组）；**本轮 40 件新增 ENUM 无一组跨文件重名**。建议 S0 单列清理 38 组（非本轮缺陷）。

---

## 三、代数值回代（9 件，四族覆盖；每族 ≥2）

| 件号 | 算例（头注释） | 手算值 | 代码路径值 | 偏差 | 判定 |
|---|---|---|---|---|---|
| 1 `FC_DL_BofOxygenFlowCalc` | 200 t、C 4.20→0.05 %、15 min、k=1.10 | 8300 kg → 9130 Nm³ → 36520 Nm³/h → 45.65 Nm³/t | 同（`*1000*Δc*0.01`、`*k`、`*60/min`、`/t`） | 0 | PASS |
| 10 `FB_DL_BofBlowCycleSeq` | 36000 Nm³/h × DT 0.1 s，吹炼 900 s | 1.0 Nm³/拍；全程 9000 Nm³ | 1.0 Nm³/拍（`*0.1*2.77778E-4`） | 0 | PASS |
| 13 `FC_DL_GalvCoatingMassCalc` | 54×40/(120×0.30)=60 g/m²；总锌 | **1036.8 kg/h**（60 g/m²×2×1.2 m×120 m/min=17280 g/min） | **1.0368 kg/h** | **1000×** | **MAJOR-1**（`DL_GCM_G2KG:=1.0E-6`，g→kg 应为 1.0E-3；L43+L70。头注释 L11 同步把错值写成"算例"，属系统性量纲错） |
| 15 `FC_DL_GalvZincDrossCalc` | Fe 50、T 460/ref 450、Al 0.20 %、kFe 2.0 | 因子 1.10/1.20 → dross 91.67+ash 2.4=94.07 kg/h | 铝因子 `1+0.20*0.01*1.0=1.002` → 109.78+2.4=112.18 kg/h | 1.19× | **MINOR-12**（`%`→比值二次折算：算例把 0.20 % 当比值给，代码又 ×0.01） |
| 11 `FC_DL_GalvPickleAcidCalc` | 50000 kg/h、8 g/kg、31 %、1.15 kg/L、余量 30 g/L | 400 kg/h → 1122.0 L/h；排酸 4166.7 L/h | 同（`*0.001`、`/(0.31*0.01*1.15)`、`*1000/30`） | 0 | PASS |
| 22 `FC_DL_GasifOxygenCoalRatioCalc` | 43896 kg/h、25 MJ/kg、99.5 %、100 % | 0.85 Nm³/kg → 37311.6 Nm³/h → 比 0.850 | 同（纯度归一因子=1.0） | 0 | PASS |
| 30 `FB_DL_GasifHeatupSeq` | 150 ℃ 恒温 120 s → 900 ℃ @30 ℃/h，tRamp 默认 2 h | 需 **25 h**；tRamp 内仅能升 60 ℃ | 2 h 到即 `eGasifHeatRampTo`（L223-226） | **12.5×** | **MAJOR-3**（另：瞬时速率判据 MAJOR-2） |
| 31 `FC_DL_GrainAirflowPerTonCalc` | 20×12×6×0.95 m³、750 kg/m³、30000 m³/h、40 % | 1368 m³ → 1026 t → 29.24 m³/(h·t)；自由空间 547.2 m³ → 54.8 次/h | 同 | 0 | PASS |
| 32 `FC_DL_GrainEquilMoistureCalc` | a0 4.0、a1 0.12、a2 −0.02、RH 70 %、T 20 ℃ | 12.0 %（湿基），未触夹取 | 12.0 %，`bSafeDiff` 按夹后值 | 0 | PASS |

---

## 四、缺陷分级清单

### MAJOR（须修，派 S6）
| # | 件:行号 | 项 | 现象 | 修法 |
|---|---|---|---|---|
| MAJOR-1 | `FC_DL_GalvCoatingMassCalc.st:43`(+70) | 4 | `DL_GCM_G2KG := 1.0E-6` "g/m2→kg"，正确 1.0E-3 → `fZincKgH` 小 **1000 倍**；头注释 L11 的"算例"同错，故机检/回代都难抓 | 常数改 `1.0E-3`，同步改头注释算例为 1036.8 kg/h |
| MAJOR-2 | `FB_DL_GasifHeatupSeq.st:142,219` | 4/7 | 升温速率用**单拍瞬时差**判 `<fRateMinCph` 即锁存故障，无驻留窗；头注释 L8 声称"持续 tRateChk"但无入参无逻辑 → 量化噪声/单拍平台即误跳 | 增 `tRateChk` 入参 + 低速率驻留 TON（或改滑动窗速率），CASE 外无条件刷新 |
| MAJOR-3 | `FB_DL_GasifHeatupSeq.st:73` vs L7-8 | 4 | `tRamp=7200 s` 与头算例（25 h）差 12.5×，默认参数下算例必然升温超时，件不可运行 | 校正默认 `tRamp` 或校正算例速率，二者取一并注明依据 |
| MAJOR-4 | `FB_DL_BofBlowCycleSeq.st:162-177` vs 89-91 | 3 | 非有限闸只覆盖 12 个 LREAL，接口实有 15 个；漏 `fHmMinT`/`fHmMinTempC`/`fO2PressMinKpa`。`fHmMinTempC=NaN` 时 L233 恒假 → 铁水温度联锁**静默失效** | 段 2 补齐 3 个入参（NaN 自反 + Inf 差值自减双判） |
| MAJOR-5 | `FB_DL_BofBlowCycleSeq.st:273` + `283-308` | 7/8 | 进 `SubProbe` 以 `bProbeDone` 为前提，进相后同拍以同一电平判决 → `tonProbe.Q`(304) 与 `eBofBlowProbeFail`(17) 不可达，测温取样相退化为单拍过场 | Blow→SubProbe 改由"碳到量"触发（不要求 bProbeDone），SubProbe 内以 `bProbeDone` 上升沿推进 |
| MAJOR-6 | `FB_DL_GrainVentCycleSeq.st:92-96` vs `175-185` | 5/8 | 窗口恢复续行只回相位、不恢复已历时；TON 自复位使 Elapsed 归零 → 主通风重复计 1800 s，与 L9"不重头"承诺相反 | 增各相已历时保持量（TIME），续行时以剩余时长装载 PT |
| MAJOR-7 | `FB_DL_GrainVentCycleSeq.st:139` vs `146-171` | 8 | `bFanFb` 反馈丢失仅 Pre 相判，Main(1800 s)/Cool 相不判 → 主通风相风机丢失静默 | Main/Cool 相补 `ELSIF NOT bFanFb THEN → Hold`（或独立成因码） |
| MAJOR-8 | `FB_DL_GrainVentCycleSeq.st:127-171` | 10 | `_nStep` 相内不自增，`nStepNo` 只取 0/1/4/8/10/12；"12 步(3/4/2/3)"与 `1..12` 出口声明不成立 | 相内 100 ms 节拍自增步号，或改声明为 4 步（二选一，禁止留假值域） |

### MINOR（记录，不阻断）
| # | 件:行号 | 现象 |
|---|---|---|
| MINOR-9 | `FB_DL_GalvPickleRinseSeq:200,209` | Rinse/Drain 相未赋 `_eCause`，出口滞留 `eGalvRinHeating` |
| MINOR-10 | `FB_DL_GalvPickleRinseSeq:5` vs `36-46` | 头称 12 项故障码 10..21，实为 11 项 10..20 |
| MINOR-11 | `FB_DL_GasifHeatupSeq:230,236,245` | Ready/Feed 复用 `eGasifHeatRamping`，Cut 相无信息码，4 相共 1 码（违 R190 独立码位口径） |
| MINOR-12 | `FC_DL_GalvZincDrossCalc`（铝因子行 + 头 L13） | `fAlPct` 声明 %，算例按比值 0.20 给，代码再 ×0.01 → 铝因子 1.002（非 1.20），dross 偏 1.19× |
| MINOR-13 | `FB_DL_GalvPickleRinseSeq:249` | 段序累计硬编码 `T#100MS`，未引任务周期常量 |
| MINOR-14 | `FB_DL_BofBlowCycleSeq:5` vs `33-64` | 头称 19 项故障码，实为 20 项（含 Illegal=29） |
| MINOR-15 | `FB_DL_BofBlowCycleSeq:379-381` | 出口集非有限闸只判 2 个中间量，`_fFlowAdd` 未入闸（经 `_fO2Acc` 间接覆盖，口径不完整） |
| MINOR-16 | `FB_DL_GasifHeatupSeq:217-233` | `Ready` 入相条件(217)与出相条件(231)同式恒真 → 单拍过场相，无驻留 |
| MINOR-17 | 全族 FB | 上升沿/时长累计均以标称 `DT=0.1 s` 硬编码（`DL_*_DT`），实任务周期变更即偏 |
| MINOR-18 | `FB_DL_GasifHeatupSeq:142` | 速率 = ΔT×3600/0.1：0.1 ℃ 量化 → 速率只能取 0 或 3600 ℃/h，判据不可用（MAJOR-2 的量化根因） |
| MINOR-19 | `FC_DL_GasifSyngasH2CoCalc:56-70` | 组分 `ARRAY[1..8]` 硬编码，若上层给 9 组分静默截断（无长度入参） |

### 需 S0 裁决
1. **S4 复裁覆盖缺口**：`S4_REJUDGE_R102.md` 只对 2 件（`FB_DL_BofLadleTiltAxisLimit`、`FB_DL_GalvZincPotTempCtrl`）给出逐条证据，"55/57 机检条判误报"对其余 38 件**无逐条证据**。是否允许整批按"误报"放行，须 S0 明示——本席**不予背书**。
2. **38 组 ENUM 全库重名**（含 `E_DL_BFGCAUSE`/`E_DL_TEMPUNIT`/`E_DL_UNITMODE` 等真实重名）为历史遗留，非本轮缺陷，需 S0 排期清理。
3. **20 个状态机骨架同构**是否算模板化重复（本席判有效变体、不拒收，留复议入口）。
4. `FB_DL_GasifHeatupSeq` 的 `tRamp` 默认值与算例冲突（MAJOR-3）：若工艺以算例为准，则属**参数默认值错误**（须 S6 改）；若以 2 h 为准，则头算例须重写——涉及工艺口径，须 S0 定。

---

## 五、对 S4 机检"误报"结论的复核

- S4 已签的 2 件（`FB_DL_BofLadleTiltAxisLimit`、`FB_DL_GalvZincPotTempCtrl`）本席复核**无异议**：E048 声明与引用作用域、`_fSumU` 写点在闸前、出口双支覆盖，行号可复现，其"误报/已修合格"结论成立。
- **S4 结论不足（判其错）**：S4 把 L4 层结论建立在"L1/L2 rc=0"上，而下列 4 类缺陷 rc=0 一定抓不到，S4 未做人工 L4：
  1. `FC_DL_GalvCoatingMassCalc` g→kg 常数错（1000×）——语法/编译全通过；
  2. `FB_DL_GasifHeatupSeq` 单拍速率判据 + `tRamp` 与算例冲突（12.5×）；
  3. `FB_DL_GrainVentCycleSeq` 续行不恢复历时、`bFanFb` 覆盖不对称、`nStepNo` 值域造假；
  4. `FB_DL_BofBlowCycleSeq` 非有限闸漏 3 入参、SubProbe 相退化。
  **凡 S4 以"机检误报"放过上述 4 件的条目，均判 S4 结论错误**（本席已给行号证据）。S4 的 `--numeric` 缺失也使其无法自查 MAJOR-1/MAJOR-3 这类"能编译、数值错"缺陷。

---

## 六、系统性漏洞与规则建议（供 S0 写入红线）

1. **"算例即断言"缺失**：MAJOR-1 与 MAJOR-3 的共同点是**头注释算例算错/不可达**，而机检与回代都引用了头注释作基准 → 错值自我印证。建议红线：头注释算例必须由 `--numeric` 独立复算，禁止用注释值充当期望值。
2. **单拍判据无驻留**：`FB_DL_GasifHeatupSeq` 的速率判据是"单拍即判"。建议红线：任何基于 `Δ值/拍` 的判据必须配驻留窗（TON）或滑动窗。
3. **状态机"步号"与"相位"双轨制**：`FB_DL_GrainVentCycleSeq` 声明 12 步而代码只有 4 相。建议红线：状态机若导出 `nStepNo`，必须有机检断言"全部可达取值集合 = 声明集合"。
4. **续行/保持语义必须声明计时处置**：窗口失效续行类件必须显式说明"TON 是否保持历量"。建议红线：出现 `Hold/Interrupt/Resume` 相的件强制检查 TON 的 `Elapsed` 是否被保存。
5. **非有限闸按接口清单机检**：MAJOR-4 属机检可抓（"LREAL 入参数 == 闸内引用数"），建议 `dl_gate.py` 增此锚点，避免人工漏项。

---

*本报告仅审校，未改任何 .st。MAJOR 8/6 件派 S6；S6 修后回 S5 复检（本席声明非同一人修复，复检有效）。*
