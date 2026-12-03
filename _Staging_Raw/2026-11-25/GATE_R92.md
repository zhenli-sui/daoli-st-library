# GATE_R92 —— 编译验证席 L2 裁决报告

**轮次**: R92 | **日期**: 2026-11-25 | **席位**: 编译验证席（一票否决权）
**引擎**: RuSTy `plc.exe` 1.0.8 `--check`（全语义分析，不生成目标码）
**并发**: `jobs=1` 严格串行（无 `--jobs>1`，无并发编译）
**依赖桩**: 22 个 `_iface_stubs` 接口降级桩全部可用，排除 0

> 裁决口径：`l2_check` 返回 rc=0 且无 ERROR 级诊断 → PASS。

## 1. 逐件裁决表（40 行）

| 序号 | 文件名 | 裁决 | 错误码 | 关键行号 | 建议动作 |
|---:|---|---|---|---|---|
| | **DL_Motion（10 件）** | | | | |
| 1 | FC_DL_MecanumWheelInverseCalc.st | **PASS** | - | - | 可入库 |
| 2 | FC_DL_MecanumWheelForwardCalc.st | **PASS** | - | - | 可入库 |
| 3 | FC_DL_DiffDriveOdometryCalc.st | **PASS** | - | - | 可入库 |
| 4 | FC_DL_PurePursuitCurvatureCalc.st | **PASS** | - | - | 可入库 |
| 5 | FC_DL_StanleySteerAngleCalc.st | **PASS** | - | - | 可入库 |
| 6 | FC_DL_AckermannSteerPairCalc.st | **PASS** | - | - | 可入库 |
| 7 | FC_DL_WheelSlipRatioCalc.st | **PASS** | - | - | 可入库 |
| 8 | FC_DL_AgvSpeedLimitProfileCalc.st | **PASS** | - | - | 可入库 |
| 9 | FC_DL_AgvChargeDockAlignCalc.st | **PASS** | - | - | 可入库 |
| 10 | FB_DL_AgvPathTrackSeq.st | **PASS** | - | - | 可入库 |
| | **DL_Process（20 件）** | | | | |
| 11 | FC_DL_PotlineBathRatioCalc.st | **PASS** | - | - | 可入库 |
| 12 | FC_DL_PotlineAluminaFeedRateCalc.st | **PASS** | - | - | 可入库 |
| 13 | FC_DL_PotlineAnodeEffectEnergyCalc.st | **PASS** | - | - | 可入库 |
| 14 | FC_DL_PotlineCellVoltageBudgetCalc.st | **PASS** | - | - | 可入库 |
| 15 | FC_DL_PotlineCurrentEfficiencyCalc.st | **PASS** | - | - | 可入库 |
| 16 | FC_DL_PotlineBathTempDeviationCalc.st | **PASS** | - | - | 可入库 |
| 17 | FC_DL_PotlineMetalLevelCalc.st | **PASS** | - | - | 可入库 |
| 18 | FC_DL_PotlineBusbarShuntCalc.st | **PASS** | - | - | 可入库 |
| 19 | FC_DL_PotlineCrustBreakerEnergyCalc.st | **PASS** | - | - | 可入库 |
| 20 | FB_DL_PotlineAnodeChangeSeq.st | **PASS** | - | - | 可入库 |
| 21 | FC_DL_MashStepInfusionCalc.st | **PASS** | - | - | 可入库 |
| 22 | FC_DL_WortAerationRateCalc.st | **PASS** | - | - | 可入库 |
| 23 | FC_DL_WortBoilEvaporationCalc.st | **PASS** | - | - | 可入库 |
| 24 | FC_DL_FermentAttenuationCalc.st | **PASS** | - | - | 可入库 |
| 25 | FC_DL_YeastPitchRateCalc.st | **PASS** | - | - | 可入库 |
| 26 | FC_DL_DiacetylRestWindowCalc.st | **PASS** | - | - | 可入库 |
| 27 | FC_DL_KegFillingCounterPressureCalc.st | **PASS** | - | - | 可入库 |
| 28 | FC_DL_CipCausticStrengthCalc.st | **PASS** | - | - | 可入库 |
| 29 | FC_DL_BeerCoolingLoadCalc.st | **PASS** | - | - | 可入库 |
| 30 | FB_DL_BrewFermentTempRampSeq.st | **PASS** | - | - | 可入库 |
| | **DL_Device（10 件）** | | | | |
| 31 | FC_DL_BushingTempZoneCalc.st | **PASS** | - | - | 可入库 |
| 32 | FC_DL_BushingDwellFlowCalc.st | **PASS** | - | - | 可入库 |
| 33 | FC_DL_FiberDiameterFromDrawRateCalc.st | **PASS** | - | - | 可入库 |
| 34 | FC_DL_WinderTraversePitchCalc.st | **PASS** | - | - | 可入库 |
| 35 | FC_DL_SizeApplicatorPickupCalc.st | **PASS** | - | - | 可入库 |
| 36 | FC_DL_StrandTensionAtWinderCalc.st | **PASS** | - | - | 可入库 |
| 37 | FC_DL_BushingPowerBalanceCalc.st | **PASS** | - | - | 可入库 |
| 38 | FC_DL_FiberCoolingAirflowCalc.st | **PASS** | - | - | 可入库 |
| 39 | FC_DL_CakeMoistureDryCalc.st | **PASS** | - | - | 可入库 |
| 40 | FB_DL_BushingDrawStartSeq.st | **PASS** | - | - | 可入库 |

## 2. 总计

| 项 | 值 |
|---|---|
| PASS | **40** |
| FAIL | **0** |
| EXEMPT | **0**（本轮无豁免件） |
| 通过率 | **100.0%** |
| `dep_rounds` | 40 件全部 = 0（无未解析类型/引用，件内自洽） |
| 总耗时 | 13 s（缓存命中） |
| 单件均值 | 0.33 s/件 |

## 3. 跨文件 ENUM 符号表检查（本席专属维度）

扫描范围：`C:\Library\DL_*\*.st` 共 **1962** 件；`TYPE..END_TYPE` 中 `E_DL_*` 定义名 **1185** 个。

### 3.1 本轮新增 4 枚举 —— 结论：全库唯一，零新增冲突

| 枚举 | 定义文件 | 成员数 | 全库定义处 | 判定 |
|---|---|---:|---:|---|
| `E_DL_AgvTrackState` | DL_Motion/FB_DL_AgvPathTrackSeq.st | 6 | 1 | **全库唯一** |
| `E_DL_AnodeChangePhase` | DL_Process/FB_DL_PotlineAnodeChangeSeq.st | 10 | 1 | **全库唯一** |
| `E_DL_DrawStartPhase` | DL_Device/FB_DL_BushingDrawStartSeq.st | 8 | 1 | **全库唯一** |
| `E_DL_FermentRampPhase` | DL_Process/FB_DL_BrewFermentTempRampSeq.st | 7 | 1 | **全库唯一** |

成员清单：
- `E_DL_AgvTrackState` (6): IDLE,ALIGN,TRACK,AVOID,DOCK,FAULT
- `E_DL_AnodeChangePhase` (10): IDLE,APPROACH,UNCLAMP,LIFT,WITHDRAW,NEWANODE,CLAMP,COVER,VERIFY,FAULT
- `E_DL_DrawStartPhase` (8): IDLE,HEAT,DRIP,ATTACH,RAMP,STEADY,BREAK,FAULT
- `E_DL_FermentRampPhase` (7): IDLE,PITCH,MAIN,REST,COOL,HOLD,FAULT

- 新增枚举成员共 **25** 个，与全库其它枚举成员**同名碰撞 0 处**。
- 该 4 枚举成员为全大写风格（`IDLE/FAULT` 等），与库内 `eIdle` 驼峰风格不同，但实测无任何枚举成员与之重名。
- **编译级佐证**：4 个新枚举件同批 `plc.exe --check` → **exit=0，零 error**。

### 3.2 本轮 40 件内定义的全部 `E_DL_*` 与全库 1185 名比对

本轮 40 件仅定义 4 个 `E_DL_*`（即上表 4 个），全部为**全库首见**，重名 0。
其余 36 件不定义任何 `E_DL_*`，亦不引用已知冲突名（**引用已知冲突枚举 0 次**）。

### 3.3 全库历史冲突核对：实测 **11 处**（与挂账数一致）

| # | 枚举 | 定义处 A（成员数） | 定义处 B（成员数） | 性质 |
|---:|---|---|---|---|
| 1 | `E_DL_BfgCause` | DL_Device/FB_DL_BoilerFlueCondenseGuard.st (3) | DL_Device/FB_DL_BurnerFlameGuard.st (7) | 异义 |
| 2 | `E_DL_CssState` | DL_Process/FB_DL_CentrifugeSpinSeq.st (6) | DL_Process/FB_DL_ChillerStagingSeq.st (3) | 异义 |
| 3 | `E_DL_CswCause` | DL_Algo/FB_DL_ControlOutputSlewWatch.st (3) | DL_Device/FB_DL_ConveyorSlipWatch.st (4) | 异义 |
| 4 | `E_DL_CswState` | DL_Algo/FB_DL_ControlOutputSlewWatch.st (3) | DL_Device/FB_DL_ConveyorSlipWatch.st (3) | 异义 |
| 5 | `E_DL_DamperState` | DL_Device/FB_DL_AhuDamperStuckDiag.st (5) | DL_Device/FB_DL_FreshAirStepperDamper.st (5) | 异义 |
| 6 | `E_DL_EscState` | DL_Algo/FB_DL_ExtremumSeekCtrl.st (3) | DL_Device/FB_DL_EscChuckCurrentMonitor.st (5) | 异义 |
| 7 | `E_DL_GantryState` | DL_Motion/FB_DL_GantrySyncAxis.st (6) | DL_Motion/FB_DL_StepperXyzGantry.st (5) | 异义 |
| 8 | `E_DL_PurgeState` | DL_Process/FB_DL_ChillerDoorPurgeSeq.st (5) | DL_Process/FB_DL_InertPurgeSeq.st (8) | 异义 |
| 9 | `E_DL_TempUnit` | DL_MathData/FC_DL_TempUnitConvert.st (3) | DL_Process/FB_DL_ChamberTempUnitBank.st (3) | 同义 |
| 10 | `E_DL_TransferState` | DL_Algo/FB_DL_BumplessTransfer.st (5) | DL_Process/FB_DL_BatchTransferSeq.st (10) | 异义 |
| 11 | `E_DL_UnitMode` | DL_Process/FB_DL_PackMlStateMachine.st (16) | DL_Process/FB_DL_PackMlUnitMode.st (5) | 异义 |

- 11 名重复，涉及 **20** 个文件（其中 `FB_DL_ControlOutputSlewWatch.st`、`FB_DL_ConveyorSlipWatch.st` 各承担 2 个重名）；其中 **10 处同名异义**、**1 处同名同义**（`E_DL_TempUnit`，成员完全一致但仍是重复定义）。
- **编译级佐证**：`FB_DL_BoilerFlueCondenseGuard.st` + `FB_DL_BurnerFlameGuard.st` 同批编译 → `E004 E_DL_BfgCause: Ambiguous datatype`（双向）+ `E048` 级联，**exit=1**。证明该维度真实有效，非纸面检查。
- 上述 11 处均为**历史挂账**，本轮 40 件**未新增、未引用**，不构成本轮阻断项；但整库合并编译仍会因它们失败，须单独排期改名。

## 4. 负向对照（证明闸有效）

| # | 投毒类型 | 副本 | 实测错误码 | 行号 | 诊断摘要 | 结果 |
|---:|---|---|---|---|---|---|
| 1 | 缺 END_FUNCTION | `p1_no_end_function.st` | **E007** | 59:1 | Unexpected token: expected KeywordEndFunction but found '' | **命中** |
| 2 | 引用未声明变量 | `p2_undeclared_var.st` | **E048** | 45:1 | Could not resolve reference to fPhantom | **命中** |
| 3 | IF 无 END_IF | `p3_if_no_end_if.st` | **E006+E007** | 58:1 | Missing expected Token [KeywordEndIf...] / expected KeywordEndIf but found 'END_FUNCTION' | **命中** |
| 4 | 真实件投毒(已声明变量改名) | `p4_real_typo.st` | **E048** | 46:14 | Could not resolve reference to fBaseTempp | **命中** |
| 5 | 缺 END_VAR | `p5_no_end_var.st` | **E007** | 15:1 / 14:0 | Unexpected token: expected KeywordEndVar but found 'VAR_OUTPUT' | **命中** |

**负向对照 5/5 命中**（5 个投毒副本全部被闸抓到，且 `p4` 为真实件投毒）。

码位勘误（以实测为准，不照抄记忆）：
- 缺 `END_FUNCTION` 实测报 **E007**（`expected KeywordEndFunction`），非 E006。
- 缺 `END_METHOD` 记忆中的 E006 未在本轮复现对象中出现；本报告一律采用实测码。
- 未知类型/未声明引用实测 **E048**（`Could not resolve reference`）。
- 缺 `END_IF` / `END_VAR` 报 **E006+E007** / **E007**（语法级）。

## 5. 耗时

| 项 | 值 |
|---|---|
| 串行总耗时 | **13 s** |
| 单件均值 | **0.33 s/件** |
| 缓存状态 | 命中（22 接口桩指纹未变，省去 21 次预筛试编译） |
| 冷缓存预估 | 约 2.2 s/件（单件首次实测 1.0~1.2 s，接口预筛重建另计） |

## 6. 复现命令

```bat
REM 逐件裁决（串行 jobs=1）
python C:\Library\_tools\l2_check.py --out C:\Library\_Staging_Raw\2026-11-25\_l2_r92.json ^
  C:\Library\DL_Motion\FC_DL_MecanumWheelInverseCalc.st ... (40 件)
REM 全量诊断探针
python C:\_tmp_r92\probe.py C:\_tmp_r92\p1_no_end_function.st ...
REM 跨文件枚举扫描（enum_full.py 复现 11 处重名）
python C:\_tmp_r92\enum_full.py
python C:\_tmp_r92\enum_scan.py ; python C:\_tmp_r92\enum_reconcile.py
```

## 7. 裁决

**verdict = PASS**，无阻断项（`blocking: []`）。

### 遗留风险（不构成本轮阻断，但须知会）

1. 本席 L2 引擎为 **RuSTy `--check`**（完整语义分析，但不生成 C 目标码），**非 MatIEC `iec2c`**。MatIEC 侧仍须由 CI（`.github/workflows/iec-compile.yml`）作为第二道独立门禁，本报告不代其结论。
2. 单件 L2 **看不见**跨文件同名 TYPE；全库 11 处历史枚举重名未清，整库合并编译必失败——与本轮 40 件无关，建议列为独立整改项。
3. 本轮 `dl_gate.py`（L1 静态门）未作为裁决依据执行；如需 L1 结论须另跑。
4. 自愈工具（`stub_fix` / `iface_stub_gen` / `reorder_methods` / `fix_end_method`）本轮**未使用**，无需重跑。
5. 未修改任何 `.st` 源文件；投毒副本置于 `C:\_tmp_r92\`，未触碰原库；未写 `INDEX_REGISTRY.json`。

---

## 8. 返修复裁（R92-R1，编译验证席，2026-11-25 13:41）

范围：主控按审校席 BLOCK/MAJOR 建议改动的 7 件，**逐件独立重裁**（`l2_check.py` jobs=1 串行，禁止并发以防 E004 假阳性）。未修改任何 `.st`。

### 8.1 逐件裁决

| # | 文件 | L1 | L2 | defect_confirmed | fix_ok | 证据（实测值 / 算式） |
|---|---|---|---|---|---|---|
| 1 | `DL_Process/FC_DL_CipCausticStrengthCalc.st` | PASS | **PASS** | yes | **yes** | gap=(2.0−1.5)×100=50；addVol=50/(28−2.0)=**1.923077 L**（旧码 0.019231 L，恰 100×偏小）；复核浓度 (150+28×1.923077)/101.923=**2.000000 %**；互补工况 2.5→2.0/1000 L 得 water=250 L，复核 2500/1250=**2.000 %**，两工况互斥 |
| 2 | `DL_Process/FC_DL_YeastPitchRateCalc.st` | PASS | **PASS** | yes | **部分** | volMl=200×1e5=**2e7 mL**；cells=10×12×2e7=**2.4e9 百万**=2.4e15 cells；mass=2.4e9×1e6/1e9/1000=**2400 kg**（旧码 2.4 kg，恰 1000×偏小）→ 量纲已修、算术自洽，但量级仍 10× 偏大（见 8.4） |
| 3 | `DL_Process/FC_DL_PotlineBathRatioCalc.st` | PASS | **PASS** | yes | **yes** | 纯冰晶石 60/40：CR=1.4289/0.47636=**2.9996**；过剩=40−(60×1.99965)/3=**+0.0048 %**（≈0，仅摩尔质量舍入；旧码 /2 得 **−19.99 %**）；缺省 45/40/5：CR=**2.2497**（落 1.5~3.5）、过剩 **+10.00 %**，与工业浴 10~11 % 相符 |
| 4 | `DL_Device/FB_DL_BushingDrawStartSeq.st` | PASS | **PASS** | yes | **yes** | DRIP/ATTACH/RAMP/BREAK 四相均含 `ELSIF NOT xEnable → IDLE`（L127/139/152/175）；每相 IF=1、END_IF=1、ELSIF=3~4，链完整；撤使能分支置于合法事件前（安全优先），原有转移全保留；6 个 TON+R_TRIG 全在 L66-73（CASE L103 之前）无条件刷新；掉使能后段 6 ELSE 支 `_fSpeed:=0`，无残速 |
| 5 | `DL_Motion/FB_DL_AgvPathTrackSeq.st` | PASS | **PASS** | yes | **yes** | ALIGN(L119-123)/DOCK(L165-169) 两处均改为 `IF fDist>0.0 … ELSE _fSpTar:=0.0`；fDist≤0 时速度目标 0，无倒车指令；出口复核 `fSpeedCmd<0 → 0` 兜底；ALIGN/DOCK 各 3×IF–END_IF 配平；3 TON+R_TRIG 全在 CASE(L99) 之前（L62-66） |
| 6 | `DL_Process/FC_DL_WortAerationRateCalc.st` | PASS | **PASS** | yes | **部分** | 缺省 1.2 Nm³/h：1.2×1.429×0.21×0.35=0.126038 kg/h=126.04 g/h ÷20000 L/h=**6.3019 mg/L**，`bValid=TRUE`（≤20 界内，原 20.0 Nm³/h 时 105 mg/L 拒收已解除）；但**非注释所称"约 9 mg/L"**，低于常用 8~10 工艺窗 |
| 7 | `DL_Process/FB_DL_PotlineAnodeChangeSeq.st` | PASS | **PASS** | yes | **部分** | `tonNewAnode`(L62/T#90S,L88) `tonCover`(L63/T#120S,L89) 已声明且在 CASE(L125) **之前**无条件刷新；NEWANODE 3 分支、COVER 4 分支+ELSE，链完整；超时→FAULT 位置正确（在合法事件之后、执行器置位之前），原有转移未破 → 机制成立；**但码位归因撞码**（见 8.3-F4） |

L1/L2 说明：`dl_gate.py --file`（默认口径）7/7 PASS；加 `--strict-decl` 时 7/7 报 `F_DECL_MAYBE`（POU 名 / 同文件 `TYPE E_DL_*` 名），系该开关对"POU 名与本地 TYPE 不入 VAR 符号表"的已知模式性假阳性（全库普遍），非本 7 件缺陷。

### 8.2 件 2 量级结论（明确判定）

- **仍有系数疑点 = yes**。按代码链路 `mass = rate×plato×(hL×1e5)×1e6/1e9/1000` 复算，缺省组态（200 hL / 12 °P / rate=10）得 **2400 kg ≈ 12 kg/hL**；200 hL 麦汁的正常接种量为几十至几百 kg（行业 0.5~1.0 L 泥/hL ≈ 180~240 kg）。
- 归因已从"体积换算"前移：mL 换算正确，多出的 **10×** 来自缺省 `fPitchRate := 10.0`（百万/mL/°P）。行业取 0.75~1.0；按 1.0 复算 = **240.0 kg**、按 0.75 = **180.0 kg**，落正常区间。
- 建议（不改业务码，仅提口径）：`fPitchRate` 缺省 10.0 → 1.0；并在头注释 L4-7 删除"以体积[L]直乘（非 mL 换算）"旧口径（该句与现实现相反，是本次 BLOCK 的成因）。

### 8.3 本轮新增缺陷（返修引入 / 同族遗漏，均不阻断编译）

- **F4 [MAJOR·归因唯一]** 件 7 撞码：`9324` 同时用于 NEWANODE 就位超时(L195) 与 VERIFY 新极未导通(L238)；`9326` 同时用于 COVER 相超时(L223) 与非法相位兜底(L251)。头注释码表(L9-10) 仍写"9323 相超时(30/10/20/30/10/60 s)｜9324 新极未导通｜9326 ELSE 兜底"，**未同步**。最小修法：两处相超时统一归 `9323`（码表补 90/120 s），9324/9326 语义还原。
- **F5 [MAJOR·安全侧]** 件 7 仅 APPROACH 有撤使能出口；UNCLAMP/LIFT/WITHDRAW/NEWANODE/CLAMP/COVER/VERIFY 七相缺 `ELSIF NOT xEnable → IDLE`，与头注释"xEnable=FALSE 冻结在 IDLE"不符，且与件 4 本轮被判 MAJOR 的缺陷同族（COVER 缺时铺料执行器可持续 ON）。建议同轮各补一行。
- **F6 [MINOR·注释口径]** 三件头注释残留旧口径，易诱发回退：件 1 L4-5 仍写"碱量=浓度·液量/100"（实现已不除 100）；件 2 L7"以体积[L]直乘（非 mL 换算）"；件 3 L5"过剩 AlF3 … /2"。
- **F7 [MINOR]** 件 6 注释"缺省 1.2 → 约 9 mg/L"与实测 6.30 mg/L 不符。若要落 8~10 窗，缺省取 **1.71**（→9.0）或 1.52（→8.0）。
- **F8 [MINOR·提示]** 件 5 AVOID 相无 `_bFault → FAULT` 分支（其余相均有）；出口映射已按 `_bFault` 硬零速零转并经 `uErrorId` 报码，安全侧不破，仅结构不一致。

### 8.4 公共接口 / 枚举复查

- 7 件改动**零新增 ENUM/TYPE**：`E_DL_DrawStartPhase`→`FB_DL_BushingDrawStartSeq.st`、`E_DL_AgvTrackState`→`FB_DL_AgvPathTrackSeq.st`、`E_DL_AnodeChangePhase`→`FB_DL_PotlineAnodeChangeSeq.st`，均单一定义、无同名冲突；三者**未**进入 `_iface_stubs/_all_types.st`，无公共类型面变更。
- `python _tools\iface_stub_gen.py --verify` → 全库 26 个类型块、21 个接口桩、**桩自校验 PASS 21 / FAIL 0**（PROPERTY 降级 134 条、METHOD 丢弃 72），**无需重建接口桩**（该命令会重写桩目录，内容与校验结果一致，未触碰 `.st` 业务码）。

### 8.5 总结论（返修复裁）

| 结论 | 件 |
|---|---|
| **可入库 5 件** | 1 `FC_DL_CipCausticStrengthCalc`、3 `FC_DL_PotlineBathRatioCalc`、4 `FB_DL_BushingDrawStartSeq`、5 `FB_DL_AgvPathTrackSeq`、6 `FC_DL_WortAerationRateCalc`（均含 MINOR 注释挂账） |
| **仍需修 2 件** | 2 `FC_DL_YeastPitchRateCalc`（F6 + 缺省接种率 10× 偏大）、7 `FB_DL_PotlineAnodeChangeSeq`（F4 撞码 + F5 撤使能缺失） |

原 3 条 BLOCK **全部解除**（件 1 / 2 / 3 的 100×、1000×、CR 基准错均已用算式证伪）；件 4/5 的 MAJOR **修复成立**；件 6/7 的 MAJOR **机制成立但残留归因/口径问题**（部件 6 可入库、件 7 建议补 F4+F5 后入库）。

### 8.6 复现命令（全部串行，jobs=1）

```bat
python C:\Library\_tools\l2_check.py C:/Library/DL_Process/FC_DL_CipCausticStrengthCalc.st
python C:\Library\_tools\l2_check.py C:/Library/DL_Process/FC_DL_YeastPitchRateCalc.st
python C:\Library\_tools\l2_check.py C:/Library/DL_Process/FC_DL_PotlineBathRatioCalc.st
python C:\Library\_tools\l2_check.py C:/Library/DL_Process/FC_DL_WortAerationRateCalc.st
python C:\Library\_tools\l2_check.py C:/Library/DL_Device/FB_DL_BushingDrawStartSeq.st
python C:\Library\_tools\l2_check.py C:/Library/DL_Motion/FB_DL_AgvPathTrackSeq.st
python C:\Library\_tools\l2_check.py C:/Library/DL_Process/FB_DL_PotlineAnodeChangeSeq.st
python C:\Library\_tools\dl_gate.py --file <同上>          REM 逐件 L1
python C:\Library\_tools\iface_stub_gen.py --verify
```

注：`l2_check.py` 以**位置参数**接收路径；用 Windows 反斜杠并在批处理里拼接时须整体加引号，否则 RuSTy 读到畸形路径会误报 `error: }`（本席首轮批跑曾因此产生 7 个假 FAIL，复核后全部重跑为 PASS——报告中此 7 个 PASS 为**逐件单独调用**所得，可复现）。
