# QA_REVIEW_R90 — 审校去重席（全量 40 件，非抽样）

轮次：R90 / 2026-11-25 ｜ 范围：`C:\Library\DL_Process\` 40 件（r90_targets.json 全量，5068 行）
口径：L2 编译闸 40/40 PASS 已由编译验证席确认，本轮**不做编译检查**，只做逻辑/语义 12 项扫查 + 三道去重。

## 一、缺陷表

| 文件名 | 项号 | 分级 | 行号 | 证据（源码原文） | 建议修法 |
|---|---|---|---|---|---|
| FC_DL_LehrAnnealingScheduleCalc | 3 / 7 | **BLOCK** | 96, 106 | `_fRateClamp := LIMIT(-DL_RATE_MAX, _fRateRaw, DL_RATE_MAX);` + `xInSchedule := xValid AND (fCoolRateCmin >= 0.0) AND (fCoolRateCmin <= DL_RATE_MAX);` | 速率先被钳到 ±15，再用 `<= DL_RATE_MAX(15)` 判定 → 上限判据**恒真不可达**，50 °C/min 超速降温被判「在曲线上」。判据必须取 `_fRateRaw`（未钳值），或把钳制域放宽到文件头声明的「两倍区间」±2×DL_RATE_MAX 后再判。 |
| FB_DL_CoaterGapTrimSeq | 2 | **BLOCK** | 258-259, 265 | `ELSIF NOT _bActive THEN` / `_fGapCmdLat := fGapUm;` → `fGapCmdUm := _fGapCmdLat;` | R19 同根因：`_bMeasOk/_bCfgBad` 只置标志，实值通路未闸断。Idle 相 `fGapUm=NaN` 时 `fGapCmdUm` 直接输出 NaN 到间隙执行指令（fDevPct 有 LIMIT 包裹，指令无）。修法：`_fGapCmdLat := LIMIT(DL_EPS, fGapUm, DL_BIG)` 并把出口改 `IF _bMeasOk THEN … ELSE 保持上一拍合法值 END_IF`。 |
| FB_DL_AirCompressorMasterSeq | 2 | **BLOCK** | 134-137, 276-277 | `_fTargetClamp := LIMIT(0.0, fTargetBar, DL_P_MAX);` / `_fHystClamp := LIMIT(0.0, fHystBar, DL_P_MAX);` → `fLoadBar := _fLoadPtBar;` `fUnloadBar := _fUnloadPtBar;` | 同一 R19 根因：`_bCfgBad` 已锁存进故障相，但两个 REAL 压力带出口未闸断。`LIMIT(MN, NaN, MX)` 多数实现返回 NaN → `fLoadBar/fUnloadBar` 输出 NaN 给压力开关组态。修法：非有限分支内 `fLoadBar := 0.0; fUnloadBar := 0.0;` 并 RETURN 语义前移。 |
| FC_DL_TinBathAtmosphereCalc | 3 | **MAJOR** | 101, 104-106 | `fH2Pct := LIMIT(0.0, _fPctRaw, DL_H2_MAX);`（xValid 内无 `_fPctRaw <= DL_H2_MAX`） | 文件头 L22 承诺「只做钳制与**无效标记**」，标记未实现。需求 15 % 时静默输出 10 %，xValid 仍 TRUE → 加氢不足、残氧上升且无任何报警。修法：xValid 增 `AND (_fPctRaw <= DL_H2_MAX)`，另出独立 `xH2Over` 位。 |
| FC_DL_RoRecoveryCalc | 12 | MINOR | 84 | `fBrineFlowM3h := MAX(DL_REC_LO_PCT, _fBrineRawM3h);` | 借回收率下限常量做浓水流量零点，量纲/语义跨用。加 `DL_FLOW_LO_M3H : REAL := 0.0` 专名常量（数值零变更）。 |
| FC_DL_AirCompSpecificPowerCalc | 3 | MINOR | 66, 93 | `xValid := (fShaftKW >= 0.0) AND (fFadM3min > DL_EPS);` | 轴功率=0 且 FAD>0（传感器失流）不判无效 → 比功率 0、`iEffClass := 0`「一级能效」假优等级。加 `fShaftKW > DL_EPS` 判据。 |
| FC_DL_AirNozzleConsumptionCalc | 5 | MINOR | 86, 98-101 | `_fPAbsPa := LIMIT(0.0, fSupplyBar + DL_P_ATM_BAR, DL_P_ABS_MAX) * DL_PA_PER_BAR;` | 壅塞（声速）模型无临界压比校验：`fSupplyBar=0`（压比 1.0，未壅塞）仍按临界流算，耗气量高估约一倍且 xValid=TRUE。加 `fSupplyBar / DL_P_ATM_BAR >= 0.9` 适用域判据。 |
| FC_DL_AirPipePressureDropCalc | 3 / 6 | MINOR | 92, 108-109 | `_fDClampMm := MAX(DL_D_MIN_MM, fPipeIDmm);` … `xValid := … (fPipeIDmm > DL_EPS)` | 内径 0.5 mm 被钳到 1.0 mm 参与运算，但 xValid 只判 `> DL_EPS` 不置无效——与全库「钳制 + 置无效」口径分裂，等于用假管径出流速/压降还报可信。改为越 `DL_D_MIN_MM` 即 xValid=FALSE。 |
| FC_DL_CoaterTensionZoneCalc | 4 / 12 | MINOR | 89 | `_fArcLenMm := DL_PI * _fDiaClampMm / DL_TWO;` | 文件头 L11/L16 的包角口径写作 `DL_WRAP_RAD × (辊径/2)`，但 `DL_WRAP_RAD` 全件未声明未使用，实现是硬编码 π 的 180° 弧长。包角换非 180° 时无组态口。补 `DL_WRAP_RAD : REAL := 3.14159265;` 并代入。 |
| FB_DL_RoPermeateQualityWatch | 8 / 12 | MINOR | 171, 179 | `xRising := ((fCondUsCm - _fCondPrev) > DL_TREND_EPS) AND xValid …` / `_fCondPrev := fCondUsCm;` | ① 首拍 `_fCondPrev=0.0` → 任何正常电导率都判「上升」（一次性误趋势）；② L179 用未闸的非有限 `fCondUsCm` 刷新快照，NaN 会进下一拍减法。修法：加 `_bFirstScan` 掩码，L179 改 `IF xValid THEN _fCondPrev := fCondUsCm; END_IF`。 |
| FB_DL_RoMembraneFlushSeq | 12 | MINOR | 95, 109, 235-236 | `_iPhaseChg := _iPhaseChg + 1;`（全件无任何读取点） | 声明→清零→自增→**从不输出**，且自增前已清零故恒为 0/1，无观测价值。删变量，或接成 `iPhaseChg : INT` 输出。 |
| FB_DL_LehrZoneTempSeq | 7 / 10 | MINOR | 131, 174-175 | `IF _bOverTemp AND _bBusy AND (NOT _bFault) THEN` / eLztDone 相注释「超温由段 5 全局拦截，此处不重复赋值」 | `_bBusy` 只含 Ramp/Hold，Done 相 `_bBusy=FALSE` → **Done 相超温不会置故障**，与相内注释矛盾。安全侧仍有段 7 回退钳制兜住，故不升格。修法：删 `_bBusy` 门控或把 Done 并入 `_bBusy`。 |

### 12 项扫查逐项结论（全 40 件）
1. 除零：**未命中**。全部 30 处 `/` 分母均有 `ABS(x)>DL_EPS` 或常量/钳制后为正（含 `fZoneSpanM`、`_fWidthRefMm`、`_fDrossClamp`、`_fArcLenMm` 四处易漏点已逐个核对）。
2. 非有限值：**命中 2 件 BLOCK**（CoaterGapTrimSeq、AirCompressorMasterSeq），均为「只置标志未闸断实值通路」；其余 38 件 32 件采用 `NOT(x>-DL_BIG AND x<DL_BIG)` + `RETURN` 前置闸，6 件 FB 采用 `_bCfgBad` 聚合，通路已断。
3. 物理域饱和：**命中 2 件**（TinBath 未标记 MAJOR；AirCompSpecificPower 假优 MINOR）+ Lehr 钳制反噬 BLOCK。
4. 量纲一致：**未命中**。`a+b/1000`（FreeAirDelivery L98 `fAtmBar/(DL_P_STD_MBAR/1000.0)`）经优先级复核为合法 mbar→bar 换算，**未误判**。
5. 符号方向：**未命中**。NDP、压降 P1−P2、偏差「实测−目标」、残留「带入−排出」、ΔT「进口−出口」、孔隙率 1−ρc/ρt 六处方向均与工艺语义一致。
6. 归一化口径：**未命中**（R88 同型已排除）。`fSolidPct/100`、`fPurgePct/100`、`fUsePct/100`、`fSolventPct/100`、`fEfficiencyPct/100` 五处均先归一后参与乘除；效率件用「除以效率」而非乘。
7. 状态机兜底：**命中 1 件 MINOR**（LehrZoneTempSeq Done 相）；5 个 FB 的 CASE ELSE 均非空且 3 行内置 `_uFault/_bFault/_eState`。
8. 相迁移后置段（R23）：**未命中**。CoaterGapTrimSeq L249-254 的迭代预算「Idle→Measure 清零 / CalcDev→Jog 自增」正是 R85 事故的正确写法；5 个 FB 的 `_eStatePrev` 均在周期末更新。
9. 超时保护：**未命中**。每执行相均有独立 TON + 越限兜底，5 个 FB 均有 `tonSeq/tonTotal` 总超时，故障相均有 `(NOT xStart) AND …` 可达出口。
10. 输出总闸：**命中 2 件 BLOCK**（实值指令/压力带未随故障闸断）。4 个阀门/命令类输出（xFlushValve/xBrineValve/xCmd1-3/xRun1-2）均已 `AND (NOT _bFault)`，异常安全成立。
11. TON/R_TRIG 刷新（R7）：**未命中**。6 个 FB 共 20 个定时器 + 5 个 R_TRIG 全部位于段顶无条件调用，无一处置于 IF/CASE 内。
12. 死代码/未用/自赋值：**命中 2 件 MINOR**（`_iPhaseChg` 算而未输出、`DL_WRAP_RAD` 文档引用未实现）。

## 二、三道去重结论

- **道 1 名称**：40 新名 vs 在册 1,842 名（`INDEX_REGISTRY.json → components[].name`）。精确命中 **0**，去前缀/大小写/下划线归一化后命中 **0**。**判重 0 件。**
- **道 2 签名指纹**：`sha1(排序后 VAR_INPUT 类型序列 + VAR_OUTPUT 类型序列 + 状态机相数)` vs 在册 436 个指纹桶。**命中 28 件**，全部为**已知假阳性**：命中项均落在纯 `REAL × n` 输入序列桶（`08ad2cbfba6d` 3 入参 REAL、`05ca74f799b9` 4 入参 REAL、`9c8ffc9fd7b5` 5 入参 REAL 等），逐个看语义后**无一同义**。**判重 0 件。**
- **道 3 语义同义**：重点近邻比对结果 —
  - `FC_DL_AirDewPointCalc` vs 在册 `DL_Algo\FC_DL_DewPointCalc`（`fTempC,fRhPct→露点`）：输入域与物理问题不同（干球+相对湿度 vs 压力露点+工作压力折算常压），**非同义**。
  - `FC_DL_AirCompLoadUnloadHystCalc` vs 在册 `DL_Device\FB_DL_AirCompressorLoadUnload`（阈值是**输入**）：本件是**反算**阈值并给可行性/缓冲容积判据，输入输出方向相反，**互补非重复**。
  - `FC_DL_AirNozzleConsumptionCalc` vs `FC_DL_PneuAirConsumeCalc`（气缸）：器件不同，**非同义**。
  - **存疑 2 件（不判重，提请总监复议）**：
    1. `FC_DL_AirLeakRateCalc` ↔ `DL_Device\FC_DL_PneuLeakRateCalc`：核心式同为 `V·ΔP/P_atm/t` 压降法。差异：本件是「全厂停机泄漏率（m3/min + 占平均需求 %，可量化节能收益）」，邻件是「单件气密保压试验（泄漏量 + 压降%）」。按「同一物理量、不同工况口径」暂判有效变体，但算法同源度最高。
    2. `FC_DL_RoFluxCalc` ↔ `FC_DL_MembraneFluxCalc`：主式同为 `Q/A → LMH`。新增工程价值为 25 °C 基准温度校正通量（TCF），属「跨水温可比」的新口径，**放行**。
  - 其余 34 件在册无同族近邻，**判重 0 件。**

**三道合计判重：0 件。建议拒收：0 件。**

## 三、汇总

| 指标 | 值 |
|---|---|
| 受审件数 | 40（全量） |
| PASS | 28 |
| BLOCK（3 件 / 3 条） | FC_DL_LehrAnnealingScheduleCalc、FB_DL_CoaterGapTrimSeq、FB_DL_AirCompressorMasterSeq |
| MAJOR | 1（FC_DL_TinBathAtmosphereCalc） |
| MINOR | 8 |
| 缺陷条目合计 | 12（涉 12 件，其余 28 件 PASS） |
| 判重 / 建议拒收 | 0 / 0 |
| 就地修 | 0（3 条 BLOCK 均非「行为零变更」范畴，不满足 R333 例外，全部挂 R91 首优先级） |

### 挂账清单（按 R91 优先级）
1. **[S1]** FC_DL_LehrAnnealingScheduleCalc L96/L106 —— 退火超速判据恒真，安全侧，先修。
2. **[S1]** FB_DL_CoaterGapTrimSeq L259/L265 —— 间隙指令 NaN 直穿执行层。
3. **[S1]** FB_DL_AirCompressorMasterSeq L134-137/L276-277 —— 压力带 NaN 直穿组态层。
4. **[S2]** FC_DL_TinBathAtmosphereCalc L101/L104-106 —— 补 H2 越限判据（补文档承诺的无效标记）。
5. **[S3]** 8 条 MINOR 合并一批修（含全库 `钳制即置无效` 口径统一）。

### 同族系统性缺陷判定
R19「只置标志未闸断实值通路」本轮 **3 件同型**（2 BLOCK + 1 已由输出侧 `AND (NOT _bFault)` 侥幸兜住），达到 ≥3 件门槛，**建议报总监触发扩面复审**：对在册 471 件 DL_Process 中全部含 REAL 输出 + `_bCfgBad/_bMeasOk` 标志的 FB 做一次「实值出口是否被闸断」专项机检（建议 `dl_gate.py` 新增锚点：凡 `VAR_OUTPUT` 含 REAL 且主体存在 `_b…Bad`/`_b…Ok` 标志的 FB，强制要求该 REAL 出口在同分支内有字面量赋值或 `LIMIT` 包裹）。

## 四、我对「可能判错」的自我怀疑清单（请主控逐条复核）

1. **FB_DL_AirCompressorMasterSeq 的 BLOCK 依赖 `LIMIT` 对 NaN 的实现语义**。IEC 61131-3 未规定 `LIMIT(MN, NaN, MX)`，若目标平台实现为「返回 MN」则 NaN 不穿透，本条应降为 MINOR（仍存在「故障相输出未显式归零」的口径问题）。我按 `MAX(IN,MN)` 语义（NaN 传播）判 BLOCK，**置信度中**。
2. **FB_DL_CoaterGapTrimSeq 的触发条件较窄**：需 `fGapUm` 为 NaN **且** 状态处于非激活相（Idle/Done）。若上游测厚仪在 Idle 相固定输出 0.0 而非 NaN，则实际不可触发，应降为 MAJOR。**置信度中高**。
3. **FC_DL_LehrAnnealingScheduleCalc 判 BLOCK 而非 MAJOR**：依据是文件头把 15 °C/min 声明为「硬约束」且后果为「炸裂」，且判据恒真属防御不可达（12 项第 7 条同族）。若主控认为下游另有独立退火曲线联锁，可降 MAJOR。
4. **FC_DL_AirNozzleConsumptionCalc 的 MINOR 可能偏轻**：0 bar 表压下按壅塞流计算，耗气量高估近一倍，若该件用于泄漏/耗气 KPI 考核则影响决策；若仅作选型估算则 MINOR 合适。我未看过下游用法，**判轻了可能**。
5. **存疑放行的 `FC_DL_AirLeakRateCalc` 可能应判重**：与 `FC_DL_PneuLeakRateCalc` 同式。我以「全厂泄漏率 vs 单件气密试验」的口径差异放行，若总监按「算法同源即重」口径，则应拒收。**这是我的判重口径最不确定的一件，请优先裁。**
6. **FC_DL_AirPipePressureDropCalc 的 MINOR 可能是我误读**：`DL_D_MIN_MM=1.0` 的下限钳制可能是有意的「最小可用管径」保护而非疏漏；若属设计意图，则只应指出文档未声明该钳制会置无效，不应算缺陷。
7. **未做的事**：本轮未核 L2 编译细节（按要求）、未核 40 件的错误码是否与 LB_ERROR_CODES 注册表一一对应、未核 ENUM 名跨件唯一性——这三项若属审校范围我遗漏了，请指派 R91 补。
