# QA_REVIEW_R88 — 道莅万级工业代码库工厂 · 审校去重席独立审校

**轮次** R88 ｜ **日期** 2026-11-25 ｜ **审校人** 审校去重席（daoli-qa-dedup）｜ **范围** 40/40 件（非抽样：4 件复杂 FB 逐行全查 + 36 件 FC 全关键段查）
**依据** `r88_targets.json`、`INDEX_REGISTRY.json`（1764 条）、磁盘 1804 个 `.st`、`candidate_queue.jsonl`（223 条）｜**前置** 编译验证席 40/40 PASS（仅 L2 语义层，不代表可用）

## ① 三道去重结果

| 道 | 方法 | 信号数 | 判重命中 | 结论 |
|---|---|---|---|---|
| 1 名称 | 精确 + 归一化词序换位 + 相似度≥0.84（对 registry/磁盘/队列 1983 条池，剔除自身） | 4 | 0 | 4 条全部经原件比对排除；其中 1 条升级为道 3 命中 |
| 2 签名指纹 | VAR_INPUT/VAR_OUTPUT（类型序列+数量）分组，同组逐对读语义 | 6 组 29 件 | 0 | `REAL×3/×4/×5/×6` 组全部为类型巧合，**R85/R87 假阳性未复现** |
| 3 语义同义 | 一句话功能 + 主标签族 + 给定 7 件近邻逐一原件对照 | 8 | **1** | 见下（证据强） |

**道 1 明细（4 条信号，3 条排除）**
- `FC_DL_GearContactRatioCalc` ~ `FC_DL_GearRatioCalc`(0.844)：**排除**。前者 L58 `εα=(SQRT(fRad1)+SQRT(fRad2)−a·SINα)/fDenom`（无因次重合度）；后者 L47 `fRatio := fSpeedIn / fSpeedOut` + L52 `fLoadInertia/(i*i)`（减速比+折算惯量）。公式、输出、输入域全不同。
- `FC_DL_H2PurgeIntervalCalc` ~ `FC_DL_LubeIntervalCalc`(0.851)：**排除**。前者 L49 `fImpVolL/fDenom`（杂质累积体积÷置换能力）；后者 L83 `rIntRaw := rBaseH / rProdUse`（基准间隔÷载荷温度粉尘三因子乘积）。
- `FC_DL_H2LeakRateCalc` ~ `FC_DL_PneuLeakRateCalc`(0.857)：**存疑放行**（见 ⑥，证据弱）。
- `FC_DL_WaferThermalBudgetCalc` ~ `FB_DL_WaferThermalBudgetAccum`(0.877)：**升级为道 3 命中**。

**道 3 命中 1 件（判重，证据强）— `FC_DL_WaferThermalBudgetCalc` vs `FB_DL_WaferThermalBudgetAccum`（在册 DL_Process）**
同族（semiconductor thermal-budget）+ 同输出语义（参考温度下的等效停留时间）+ 名称仅差 Calc/Accum。原文对照：

```
FB_DL_WaferThermalBudgetAccum L130: fWeightNow := EXP(fEaOverK * (1.0 / fTRefK - 1.0 / fTK));   // Arrhenius 权重
FB_DL_WaferThermalBudgetAccum L133: fBudgetEqS := fBudgetEqS + fDeltaS;                          // 预算累加
FB_DL_WaferThermalBudgetAccum L46 : fEaOverK : LREAL := 8000.0;                                  // 活化能除气体常数
FC_DL_WaferThermalBudgetCalc  L48: fEquiv1000Cs := fBudgetDegCs / fRefDenom;                     // 线性归一
FC_DL_WaferThermalBudgetCalc  L42: fBudgetDegCmin := fTempC * fDurMin;                           // T·Δt 线性
FC_DL_WaferThermalBudgetCalc  L12: fRefTempC : REAL := 1000.0;                                   // 参考温度
```
判据：在册件用 Arrhenius 权重（正确物理），本件用 `T·Δt/T_ref` 线性式。默认 900 °C vs 1000 °C 时 Arrhenius 权重 0.585、线性式 0.900 —— 本件属**在册件的降级变体且定量偏低 1.5 倍**，说不出新增工程价值。**建议拒收（或改造为 Arrhenius 口径并改名 `FC_DL_GearSegmentThermalBudgetCalc` 以区分层级）**。

**7 件指定近邻逐一核实（均不重复）**：`FC_DL_PlatingThicknessChargeCalc`（法拉第镀层厚度 µm + Ah/dm²，与 `FC_DL_ElectrolyzerH2RateCalc` 的 Nm³/h 输出不同域）；`FC_DL_PaperBasisWeightCalc`（纸张定量，无交集）；`FB_DL_CoolingTowerApproachCalc`（冷却塔逼近度，本轮 40 件无对应件）；`FC_DL_CpkIndex`（SPC）；`FB_DL_TurretToolSelect`（刀位环远近换刀，与滚刀轴向窜刀不同序）；`FB_DL_AxisBacklashComp`（运行时反向间隙注入，与齿侧间隙设计值计算不同层）；`FB_DL_ElectrolyteDosingSeq`（注液节拍链，与氮气吹扫/升压序不同序）。

## ② 12 项定向扫查表

| # | 扫查项 | 命中 | 文件名 | 行号证据 | 结论 |
|---|---|---|---|---|---|
| 1 | 除零闸 | 0 | — | 40/40 全覆盖：FC 全部 `/` 前有分母闸（如 `FC_DL_GearToothThicknessCalc` L48-51、`FC_DL_GearContactRatioCalc` L54-58）；FB `FB_DL_SputterTargetBurnInSeq` L202 除数常量化+闸 | PASS |
| 2 | 非有限闸 | **1** | `FB_DL_ElectrolyzerStackPurgeSeq` | L74 声明，L163-171 闸区**缺该项**，L232/L262 直用 | **BLOCK**（见 ③-2） |
| 3 | CASE ELSE 兜底 | 0 | 4 件 FB | `FB_DL_GearHobAxialShiftSeq` L265-266 + L286-287；`FB_DL_HoneHeadExpansionSeq` L280-281 + L296（但 L296 反向覆盖，见 ③-1） | PASS（除 ③-1） |
| 4 | **跨相共用定时器** | **0** | 4 件 FB | 逐相点算：FB1 L199-205 七实例各一相；FB2 L226-232 七实例各一相；FB3 L210-216 七实例各一相；FB4 L228-235 八实例按相/段号分属 | **PASS（R84/R85 事故类本轮未复现）** |
| 5 | 迁移后置死代码/快照 | 0 | 4 件 FB | FB1 L317 每拍推进 `_fPosPrevMm`、L168-171 仅空闲/完成/故障重算目标位；FB4 L244 启动拍重置 `_nArcPrev/_uDownStage`；FB2 L201 非涨开相 `_fPressCmd` 归零 | PASS |
| 6 | 定时器/R_TRIG 无条件刷新 | 0 | 4 件 FB | FB1 L197-205、FB2 L225-232、FB3 L209-216、FB4 L227-235 全在 CASE 之外 | PASS |
| 7 | 输出互锁同拍冲突 | **1** | `FB_DL_HoneHeadExpansionSeq` | L288-290 置位 vs L296 ELSE 同拍复位 | **BLOCK**（见 ③-1） |
| 8 | H2 硬互锁（O2+eReady 双约束） | 0 | `FB_DL_ElectrolyzerStackPurgeSeq` | L279-280 `_bH2Permit := (eReady) AND _bO2Ok AND ...`；L291 唯一置位点；L297-299 出口第二次断言 | **PASS（双闸成立）** |
| 9 | bAbort 两段化 / bReset | **4** | 4 件 FB | 中止两段化 FB1 L182-185/L211-223、FB2 L212-215/L238-247、FB4 L213-217 均达标；**复位沿当拍失效**见 ④-M1 | 4 件 MAJOR |
| 10 | 量纲自证（×10/÷1000/÷3600/×0.001） | **2** | `FC_DL_GearSpanMeasurementCalc`、`FC_DL_SputterDepositionRateCalc` | L50；L45-50 | BLOCK + MAJOR（见 ③-3、④-M7） |
| 11 | 饱和与限幅 | 0 | — | FB2 L193-198 [0,60] bar、FB4 L191-198 [0,设定] kW、`FC_DL_ElectrolyzerEfficiencyHHVCalc` L56-58、`FC_DL_SputterTargetUtilCalc` L58-60 | PASS |
| 12 | 未用/未初始化变量、ENUM 值冲突 | 0 | — | 40 件声明名零未引用；4 件 ENUM 成员值均唯一（FB1 0/10/20/30/40/50/60/99 等） | PASS |

**已修 2 处复核（均正确）**：`FC_DL_ElectrolyzerStackThermalCalc` L52 `fHeatW := fCells*fCurrentA*(fCellV - fThermoneutralV)` —— Q 符号正确（U_cell>U_tn 产热为正），L56 `IF fHeatW >= 1.0E-9` 使非产热时冷却流量保持 0，L57-60 量纲 W/(W/(kg/s))→kg/s→L/min 自洽；`FC_DL_H2PurgeIntervalCalc` L45 `fDenom := (fPurgeEffPct*0.01)*fH2FlowLpm` 效率归一化正确，L49 L÷(L/min)=min 自洽（但另有口径缺口，见 ④-M6）。

## ③ BLOCK 清单（3 条，均附源码原文）

**B1 `FB_DL_HoneHeadExpansionSeq` — `xExpandCmd` 恒为 FALSE，涨开命令永不输出（功能级失效）**
```
 288: IF (_eState = E_DL_HoneExpState.eExpand) OR (_eState = E_DL_HoneExpState.eDwell) THEN
 289:     xExpandCmd := TRUE;                     // 涨开相与保压相：油石外张
 291: CASE _eState OF
 292:     E_DL_HoneExpState.eRetract:
 296:     ELSE xExpandCmd := FALSE; xRetractCmd := FALSE; // 其余相（空闲/接近/故障）两命令全断
```
判定式：`eExpand/eDwell` 非该 CASE 显式分支，落入 ELSE，L296 无条件将 L289 的 TRUE 覆盖为 FALSE ⇒ 任何相位下 `xExpandCmd` 恒 FALSE。同时证伪头部 L28-29「七态 CASE 每态显式」的契约。珩磨头不涨开，本件主功能归零。**必须改**。

**B2 `FB_DL_ElectrolyzerStackPurgeSeq` — 泄漏率入口无非有限闸，NaN 令检漏恒判合格进而放行 H2（安全侧）**
```
  74:     fLeakDropBarPerMin  : LREAL;  // 实测压力下降速率 [bar/min]
 163: IF NOT (fO2Pct > -1.0E30 AND fO2Pct < 1.0E30) THEN _bSigBad := TRUE; END_IF
 164: IF NOT (fStackPressBar > -1.0E30 AND fStackPressBar < 1.0E30) THEN _bSigBad := TRUE; END_IF
 169: IF (fStackVolM3 <= DL_EPS) OR (fTargetPressBar <= DL_EPS) OR (fLeakLimitBarPerMin <= DL_EPS) THEN _bCfgBad := TRUE; END_IF
 232:             IF fLeakDropBarPerMin > fLeakLimitBarPerMin THEN
 262:         ELSIF tonReadyHold.Q AND (fLeakDropBarPerMin > fLeakLimitBarPerMin) THEN
```
判定式：L163-171 逐只闸了 `fO2Pct/fStackPressBar/fN2FlowNm3h/fStackVolM3/fTargetPressBar`，**唯一漏 `fLeakDropBarPerMin`**（L75 的 `fLeakLimitBarPerMin` 亦仅做 `<= DL_EPS`，NaN 比较为 FALSE 同样过闸）。IEC 61131-3 中 `NaN > x` 恒 FALSE ⇒ L232 判「无泄漏」→ 正常进 ePurge→eVerifyO2→ePressurize→eReady，L279 `_bH2Permit` 成立 → 开氢阀。即**氢侧投运许可被一个 NaN 静默绕过**。**必须改**。

**B3 `FC_DL_GearSpanMeasurementCalc` — `TRUNC(x+0.5)` 实为 `TRUNC(x)`，跨齿数系统少 1，默认参数下 Wk 低 39%**
```
  49: // 跨齿数估算：经典式为 k=TRUNC(z·α/180+0.5)，其中 +0.5 即四舍五入本身，故不再二次加 0.5
  50: fK := TRUNC(fTeeth * fPressureDeg / 180.0 + 0.5); // 无量纲取整得跨齿数，向零取整（R19 禁 TRUNC+1）
  55: fWkMm := fModuleMm * fCosAlpha * (3.14159265 * (fK - 0.5) + fTeeth * fInvAlpha);
```
判定式：默认 `m=3, z=20, α=20°` ⇒ `z·α/180 = 2.2222`，`TRUNC(2.7222) = 2`，而工程取值 `ROUND(2.7222) = 3`（机械设计手册 m3/z20/α20° 为 k=3、W=23.436 mm）。`+0.5` 在 `frac(x)∈(0,0.5)` 时对截断结果完全无效 ⇒ 等价 `TRUNC(x)`，不是四舍五入。z=6..119 中 **57/114 个齿数被少算 1**（含默认 z=20）。实测：本件返回 `Wk=14.125 mm`，应为 `22.981 mm`（对手册 23.436 偏低 39.7%）；L66 出口自检 `nSpanTeeth>=fTeeth` 拦不住 k=2 的情形，错值静默外泄。**必须改**（改 `fK := TRUNC(x + 0.5 + 0.5)` 或 `ROUND`）。

## ④ MAJOR 挂账（7 条，可入库下轮修）

- **M1【系统性 4/4，须总监扩面复审】** 四件复杂 FB 同型：`_bCfgOk := NOT _bCfgBad` 在复位清锁存**之前**求值，故复位沿当拍 `eFault→eIdle` 迁移永不成立 —— 单次复位无效（需按两次），且第一次复位后锁存已清而相位仍在 eFault，出现 **`_eState=eFault` 但 `bError=FALSE`/`nErrCode=0` 的口径分裂窗口**（HMI 读作"无故障却不接受启动"）。证据：FB1 L164/L187-191/L264；FB2 L167/L216-219/L279；FB3 L172/L199-203/L270；FB4 L168/L218-222/L278。
- **M2** `FB_DL_ElectrolyzerStackPurgeSeq` L267-268：`eVent` 相唯一迁出条件为 `fStackPressBar <= 0.20 bar`，**该相无任何 TON**（VAR 声明 L115-121 无 vent 定时器，段 6 L210-216 无 vent 刷新）。排放阀卡闭则永久挂死，`bError` 恒 FALSE、无报警 —— 属 R-RailPowerSequence 类「推进与超时不同源」。建议加 `tonVent` + 3F0A。
- **M3** `FB_DL_HoneHeadExpansionSeq` L301：`xRetractCmd := (_uAbortStage = 2);` 只按段号驱动，与 `_bSafePressure` 解耦。进入段 B 后若压力回升（阀内漏/反馈漂移），仍持续退刀，违背头部 L26-27「禁止带压退刀」与 L301 行注。建议改为 `(_uAbortStage = 2) AND _bSafePressure`。
- **M4** `FB_DL_SputterTargetBurnInSeq` L271-273 + L318：中止（非打火）走完三段关断后落 `_bInfoDone := TRUE → eDone`，`nErrCode = 16#0005_3F91「预烧完成」`。**操作员中止被上报为正常完成**，污染批次追溯。建议新增中止专用信息码。
- **M5** `FB_DL_ElectrolyzerStackPurgeSeq` L213-214 + L169-171：`tonO2Max` 复用 `tPurgeMaxTime`（行注为"吹扫最长允许时间"），且组态闸未校验 `tHoldTime < tPurgeMaxTime`。当 `tHoldTime >= tPurgeMaxTime` 时 L249 `tonO2Max.Q` 必先触发，O2 合格也会报 3F05，正常工况必挂。建议加交叉闸。
- **M6** `FC_DL_H2PurgeIntervalCalc` L44-49：`fImpurityRatePct` 量纲为「%/**周期**」，`fDenom` 为「L/min」，商得 min ⇒ 缺「周期时长」换算，把"清除一个周期杂质所需时间"当成了"吹扫周期"。默认参数得 **0.0333 min（≈2 s）**，工程上不成立（效率归一化本身修对了，见 ②注）。
- **M7** `FC_DL_SputterDepositionRateCalc` L9 + L45-50：`fSputterYield` 标注无量纲 `[-]` 却承担「单位折算」，默认 `Y=2.5` 下 `r = 12.5/3060 = 0.00408 nm/min`，比自述工艺带 `[10,200]` 低约 **2450 倍**（落到 100 nm/min 需 Y≈61200）。属历史 FlowUnitConvert「系数取倒数 277 倍」同类风险，量纲自证不成立。

## ⑤ MINOR（4 条，文案/默认值）
1. 默认值出带（公式无误，仅开箱值落在报警侧）：`FC_DL_GrindSpecificEnergyCalc` 417 J/mm³（阈值 60）、`FC_DL_FuelCellStoichAirCalc` λ=0.39（下限 1.5）、`FC_DL_CvdFilmStressCalc` 2433 MPa（上限 300）。
2. `FB_DL_SputterTargetBurnInSeq` L164-165：`fPressTolPa` 未做非有限闸（NaN 时 `_bVacOk` 恒 FALSE → 3F13，失败方向安全，故仅 MINOR）。
3. `FC_DL_ElectrolyzerKohConcCalc` L53 抛物线经验式峰位在 50 wt%，与 KOH 工程电导峰（≈30 wt%）不符。
4. `FC_DL_WaferThermalBudgetCalc` 输出名 `fEquiv1000Cs` 硬编码 1000 °C，而参考温度 `fRefTempC` 为可配引脚，命名与口径脱钩。

## ⑥ 总体建议

- **可入库（36 件）**：全部 36 件 FC 除 B3 / 道3 命中 1 件外，其余 34 件 FC 12 项扫查零 BLOCK、零 MAJOR，除零闸/非有限闸/量纲链/出口自检齐备，质量显著高于 R59~R64 基线。
- **退回修（3 件 BLOCK）**：`FB_DL_HoneHeadExpansionSeq`（B1）、`FB_DL_ElectrolyzerStackPurgeSeq`（B2，另挂 M2/M5）、`FC_DL_GearSpanMeasurementCalc`（B3）。B1/B3 属单点改写，B2 加 2 行闸即可，建议 R89 首批返修。
- **建议拒收（1 件，证据强）**：`FC_DL_WaferThermalBudgetCalc`——与在册 `FB_DL_WaferThermalBudgetAccum` 语义同义且物理口径降级。
- **存疑放行（1 件，证据弱，提请复议）**：`FC_DL_H2LeakRateCalc` vs 在册 `FC_DL_PneuLeakRateCalc`。两者同为压降法泄漏率→标准状态流量：Pneu L66-69 `Δp·V/1.01325×(293.15/T_K)` → Nl/min + 压降%/min + 温度修正；H2 L46-48 `V·Δp/Δt ÷ 101325 ×1e6×60` → NmL/min。**放行理由**：H2 入参形态不同（直收压降 Δp 而非起/终压，无温度修正，适配氢系统常温在线检漏）、单位域不同（Pa·m³ 对 bar·L）、且内置 `xOverLimit` 报警判据；**但须说明新增价值仅"单位域+报警"，独特性弱**。请总监裁定是否合并为带 `eUnitSystem` 枚举的单件。
- **系统性缺陷上报（触发扩面复审）**：M1 为 4/4 复杂 FB 同型同源缺陷（复位沿求值次序），非孤立笔误。建议：① 对全库 `_bCfgOk := NOT _bCfgBad` 模式做一次性全量 grep 级复审（估计波及所有"派生合法位 + 复位清锁存"结构的 FB）；② 交编译验证席新增机检锚点「`_bCfgOk` 定义行必须晚于 `IF rtReset.Q` 清锁存段」。
- **最担心的一条**：B2。`fLeakDropBarPerMin` 是氢系统投运许可链上唯一未设非有限闸的实时量，而 NaN 在 IEC 比较语义下使「泄漏率超限」恒为 FALSE —— 即**上游一个坏点/断线/未初始化，会被系统读成"检漏合格"并直接放行氢气**。这不是精度问题，是"故障安全方向反了"（fail-open），且 100% 不会被编译门与现有出口自检发现。若不修，本轮 40 件全 PASS 的结论对氢安全链路是虚假保证。
