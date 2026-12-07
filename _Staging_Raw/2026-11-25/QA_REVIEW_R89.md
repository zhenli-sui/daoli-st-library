# QA_REVIEW R89（2026-11-25 · 第 2 轮 · 全量 40 件）

审校：审校去重席（独立于产品总监，不参与规划）｜L2 编译 40/40 PASS 已由编译验证席裁决，本报告只判语义/安全/契约。
抽样口径：**全量 40 件逐件 12 项扫查**（非 10~15% 抽样，本席主动加严）｜证据口径：`文件:行号 + 原文` 缺一不成立。

## 一、结论总计

| 分级 | 件数 | 说明 |
|---|---|---|
| PASS | 15 | 12 项零违规 |
| BLOCK | 6 | 全部带行号，逐条见 §三 |
| MAJOR | 6 | 涉及 6 件（其中 2 件与 BLOCK 同文件） |
| MINOR | 19 | 涉及 19 处（15 件独立 + 4 处附于 BLOCK/MAJOR 件） |
| 拒收建议 | 1 | 道3 命中，见 §四 |

**系统性告警（需总监扩面）**：**5 件同一根因**（4 件 BLOCK + 1 件 MAJOR，占 40 件 12.5%）——「非有限闸只写 `xValid/xFault`，未闸断实值通路」，NaN 从 REAL 入参直穿到 REAL 输出：CoilTaperTensionSeq / BoothExhaustDamperSeq / PaintRobotPathSeq / CamSlavePhaseOffsetSeq（BLOCK）、AnnealCoolRateCtrl（MAJOR，窗口 1 拍）。属模板级缺陷，非个案。

## 二、40 件逐件结论表

| # | 组件 | 结论 | 摘要（行号见 §三/§五） |
|---|---|---|---|
| 1 | FC_DL_CrusherThroughputCalc | PASS | 五入参全闸；除子 fGapMm/fPass/fKh 均有域闸 |
| 2 | FC_DL_ScreenEfficiencyCalc | **BLOCK** | 筛分效率式多乘 (F+U−1) → 常态饱和 100% |
| 3 | FC_DL_ThickenerSettlingAreaCalc | MINOR | xSizingOk 恒真（构造性） |
| 4 | FB_DL_CrusherGapAdjustSeq | PASS | 4 TON 段 0 无条件；解除式可达 |
| 5 | FB_DL_ScreenPanelWearMonitor | MINOR | 冻结拍报警强制收敛 FALSE |
| 6 | FC_DL_BallMillPowerDrawCalc | PASS | 幂律量纲自洽；空转不判非法 |
| 7 | FB_DL_ThickenerFlocDoseCtrl | **MAJOR** | 固体吨位代理取底流浓度，方向与注释相反 |
| 8 | FC_DL_UnderflowDensityCalc | MINOR | "复核值"入参未与反算值比对 |
| 9 | FB_DL_CrusherLubeInterlockSeq | PASS | 三重确认各独立 TON；放行相跌落即撤 |
| 10 | FC_DL_ForgeBilletHeatTimeCalc | PASS | 势比分母过正性闸 |
| 11 | FC_DL_AnnealSoakTimeCalc | MINOR | 域闸后钳位为不可达死代码 |
| 12 | FB_DL_FurnaceZoneHeatSeq | MINOR | 顺序判据不按相位门控；eAllReady 无故障迁相 |
| 13 | FC_DL_ForgeLoadTonCalc | PASS | N→kN→tf 换算链正确 |
| 14 | FB_DL_AnnealCoolRateCtrl | **MAJOR**+MINOR | NaN 写快照 → 下拍速率 NaN 且 xValid=TRUE |
| 15 | FC_DL_BilletTempUniformCalc | MINOR | 头注释"五入参"实为四 |
| 16 | FB_DL_ForgeDieLubeSeq | MINOR | 头注释有 101/102 码，无码出口 |
| 17 | FC_DL_QuenchDelayCalc | PASS | 速度域闸排除零除 |
| 18 | FB_DL_FurnaceDoorInterlockSeq | MINOR | CASE 内 102 覆盖段1 的 101 归因 |
| 19 | FC_DL_StripTensionRefCalc | PASS | mm→m→MN→kN 量纲自证成立 |
| 20 | FC_DL_SlitterKnifeClearanceCalc | PASS | 斜率 %/100MPa 与常量一致 |
| 21 | FB_DL_CoilCarIndexSeq | MINOR | SLOW_BAND 注释"5 倍公差"实为定值 5 mm |
| 22 | FB_DL_CoilTaperTensionSeq | **BLOCK** | eTaper 未受 _bCalcOk 门控 → NaN/-INF 锁入输出 |
| 23 | FC_DL_StripLengthAccumCalc | **MAJOR** | 冻结早退不清脉冲快照 → 恢复时长度暴跳 |
| 24 | FB_DL_ShearBladeGapSeq | PASS | 确认相要求"仍松开"，防误夹 |
| 25 | FC_DL_CoilWeightEstCalc | PASS | 零/负值一律剔除 |
| 26 | FB_DL_UncoilerMandrelSeq | PASS | 胀径差值容差比较 |
| 27 | FC_DL_StripCrownCalc | MINOR | fRefCrownPct 死入参 |
| 28 | FC_DL_PaintFilmThicknessCalc | PASS | cm3/m2 ≡ μm 自证成立 |
| 29 | FC_DL_SprayFlowRateCalc | MINOR | 雾化压力钳位不置 xClamped |
| 30 | FB_DL_BoothExhaustDamperSeq | **BLOCK**+**MAJOR** | 斜坡步长未闸 → NaN 出口；卡涩无启动掩蔽 |
| 31 | FC_DL_PaintConsumptionCalc | PASS | 利用率可超 100% 照实上报 |
| 32 | FB_DL_OvenCureProfileSeq | **MAJOR**+MINOR | 升温/冷却段无超时静默挂死；fRampCpm 死入参 |
| 33 | FC_DL_ElectrostaticVoltageCalc | MINOR | 头注释"四入参"实为五 |
| 34 | FB_DL_ColorChangeSeq | MINOR | xPilotOk 无预置校验 → 预闭合即假完成 |
| 35 | FC_DL_BoothFilterLifeCalc | MINOR | 剩余小时外推无上限钳 |
| 36 | FB_DL_PaintRobotPathSeq | **BLOCK** | 补偿量无闸 → NaN 直出 fGunDistCompMm |
| 37 | FB_DL_RotaryKnifeCutSyncCtrl | MINOR | 位置归一单次折回，>360°/拍时越界 |
| 38 | FB_DL_ElectronicLineShaftSeq | **BLOCK**+**MAJOR** | 故障期段1 重算速度给定→从站非零；相位无出口 |
| 39 | FB_DL_CamSlavePhaseOffsetSeq | **BLOCK**+MINOR | eHold/eIdle 直通实测偏置 → NaN 出口；eTargetLim 不可达 |
| 40 | FC_DL_SCurveTimeOptCalc | PASS | 七段/六段/四段互斥完备；二分 40 次收敛 |

## 三、BLOCK / MAJOR 证据（原文 + 行号 + 判据）

### BLOCK-1 FC_DL_ScreenEfficiencyCalc:56,62 —— 筛分效率公式多一个因子
```
56: fDen := (1.0 - fO) * (fF + fU - 1.0);
62: fEff := (fU / fF) * (fF - fO) / fDen;
```
判据：经典式为 η=(U/F)·(F−O)/(1−O)，本件分母多乘 (F+U−1)，等价 η_code = η_true/(F+U−1)。实算（本席核算）：(F,O,U)=(60,8,95)% → 真值 89.49%，本件 **100.00%**；(50,5,95)% → 真值 90.00%，本件 100.00%；(30,2,98)% → 真值 93.33%，本件 100.00%。工程常态下恒饱和到 100%（69 行 `IF fEff > 1.0 THEN fEff := 1.0` 把错误掩盖成"完美筛分"），仅极端输入给出错误小值（95/90/100 → 55.4% vs 真值 52.63%）。**功能不成立**。

### BLOCK-2 FB_DL_CoilTaperTensionSeq:80,97,98,105,113,117 —— NaN/0 卷径锁入张力设定
```
80: _fRatio := fDiaActMm / fDiaMaxMm;      ← 顶层，无 _bCalcOk 门控
97:     _fTaperKN := fTensionInitKN * (1.0 - (fTaperPct / DL_PCT) * _fRatio);   ← CASE eTaper 内，无门控
98:     _fRef := _fTaperKN;
113: IF (NOT _bCalcOk) AND (_ePhase <> ...eFault) THEN _ePhase := ...eIdle;   ← 门控只在 CASE 之后
117: fTensionRefKN := _fRef;
```
判据：`CASE`（83 行）整块未被 `_bCalcOk` 包裹；`fDiaActMm`=NaN 时 `_bCfgBad`=TRUE（有效），但 80 行仍算出 NaN，97/98 行把它写入保持量，113 行才切相、已无法回滚 → 出口 117 行 **NaN 冻结（eIdle 不改写 _fRef）**；`fDiaMaxMm`=0.0 时 80 行为 0 除 → ±INF → `_fRef` = ∓INF。头注释承诺"配置越域进冻结分支：输出保持末值"被违背。张力设定 INF/NaN 送卷取张力环 = 安全侧失效。

### BLOCK-3 FB_DL_BoothExhaustDamperSeq:101,108,147 —— 斜坡步长未闸，NaN 出口
```
 97: IF NOT _bCalcOk THEN _fSp := 0.0; END_IF
101: _fStep := fRampPctPerS * _fCy;      ← fRampPctPerS 非有限未被拦
108:     _fOut := _fOut - _fStep;         ← _fOut(>0) 减 NaN = NaN
147: fDamperOutPct := _fOut;
```
判据：`_bCfgBad`（含 fRampPctPerS 非有限）只置 `xValid := _bCalcOk`（148 行），未拦实值通路；运行中（_fOut=50）速率入参变 NaN → `_fSp`=0 → 108 行执行 → 出口 NaN。声明"输出保持末值"不成立。

### BLOCK-4 FB_DL_PaintRobotPathSeq:67,106,117 —— 补偿量 NaN 直出
```
67: _fComp := fGunDistSpMm - fGunDistActMm;   ← 顶层，无门控；NaN−x=NaN，且 68/70 两个 IF 对 NaN 均假
106:    _fComp := fGunDistSpMm - fGunDistActMm;   ← eFault 相又算一次，NaN 无法被清除
117: fGunDistCompMm := _fComp;
```
判据：本件无 `xValid` 出口，`_bCfgBad`（60 行）只驱动 xFault；枪距任一路 NaN 时出口持续 NaN（直至输入恢复），送伺服枪距补偿 = 危险指令。

### BLOCK-5 FB_DL_ElectronicLineShaftSeq:125,194,199 —— 故障锁存后从站速度给定被重算为非零
```
124: (* 速度给定：使能且未越限且就绪才跟随主轴 *)
125: IF xEnable AND (NOT _bLimBad) AND anSlaveReady[_nI] THEN
126:     _afVelRef[_nI] := fMasterVelRpm;
194:        _afVelRef[_nI] := 0.0;      ← 仅锁存当拍清零
199:    anSlaveVelRefRpm[_nI] := _afVelRef[_nI];
```
判据：125 行条件**不含** `NOT _bFaultLatch`。故障因 `_bCfgBad`（fMaxOffsetDeg=NaN 等，75-76 行）触发时 `_bLimBad` 对 NaN 恒假 → 段1 每拍把 4 个从站给定写成 `fMasterVelRpm`，194 行的清零只生效一拍，下一拍被 125 行覆盖 → **xFault=TRUE 期间从站仍有非零速度给定**。与头注释 ④"越限即拒并使能：故障锁存 + 四从站速度给定全部置 0（安全侧）"直接冲突。

### BLOCK-6 FB_DL_CamSlavePhaseOffsetSeq:98,132,136,180 —— 实测偏置 NaN 直通输出
```
 98:    _fOut := fOffsetActDeg;        ← 首扫播种
132:        _fOut := fOffsetActDeg;    ← eIdle→eHold
136:    _fOut := fOffsetActDeg;        ← eHold 每拍直通
180: fOffsetOutDeg := _fOut;
```
判据：`_bCfgBad`（78-84 行，含 fOffsetActDeg 非有限）只锁 eFault（174 行）；但 CASE（129 行）在锁存落地之前执行，eIdle/eHold 无条件把 NaN 抄入 `_fOut`，eFault 相不回写 `_fOut` → 偏置输出在故障驻留期持续 NaN，送凸轮相位注入 = 切点错位。

### MAJOR-1 FB_DL_AnnealCoolRateCtrl:80,71,83 —— NaN 快照中毒 + 一拍 fail-open
```
71:     _fRate := ((_fPrev - fTempActC) / _fCy) * DL_ACRC_SECMIN;
80:     _fPrev := fTempActC;      ← 冻结拍也同步快照（含 NaN）
83: fRateActCpm := _fRate;
```
判据：NaN 拍把 `_fPrev` 写成 NaN；下一拍输入恢复后 71 行算得 NaN，`xValid := _bCalcOk`=TRUE、`_bOverRate := _fRate > fMax` 对 NaN 恒假 → **速率输出 NaN 且超速保护漏报一拍**。窗口 1 拍、可自愈，故记 MAJOR（若下游无 NaN 防护应升 BLOCK）。

### MAJOR-2 FB_DL_ThickenerFlocDoseCtrl:70 vs 头 12 —— 代理方向与自述相反
```
12: ④ 固体吨位为代理量：以底流浓度近似给矿固体含量（保守偏小）
70: _fSolidsTph := fFeedM3h * DL_RHO_SL * (fUnderDensityPct / DL_PCT);
```
判据：底流浓度恒高于给矿浓度（本件自身在 ThickenerSettlingAreaCalc:34,59 就以"底流须高于给矿 ≥1%"为组态闸），故该代理**系统性偏大**，投加量按 3~5 倍过投；注释"保守偏小"方向错误，剂量口径不可信。

### MAJOR-3 FC_DL_StripLengthAccumCalc:50,59,67 vs 81 —— 冻结早退跳过快照推进
```
50/59/67: RETURN;                 ← 三处冻结/非法早退
81: _nPulsePrev := nPulse;        ← 唯一的快照推进，被上述早退绕过
```
判据：冻结期（如辊径磨损越限、nPulsePerRev 非法）快照停滞，配置恢复后 `_diDelta = nPulse − 陈旧快照` 为一整个冻结期的累计脉冲 → 长度一次暴跳（正增量被 72 行 `IF _diDelta > 0` 全额计入）。属"复位/冻结语义不清快照"型。

### MAJOR-4 FB_DL_OvenCureProfileSeq:102-114 —— 升温/冷却段无超时，静默挂死
```
102: E_DL_OcpPhase.eSeg1:  IF ABS(fTempActC - fTempSpC[1]) <= DL_OCP_TOL THEN ... END_IF   ← 唯一出口
112: E_DL_OcpPhase.eSeg3:  IF fTempActC <= fCoolToC THEN ... END_IF                          ← 唯一出口
```
判据：本件已有 `tSoakS` 时间引脚但只用于保温段（65 行）；加热器失效/热电偶漂移时 eSeg1 永久驻留，无 xFault、无码、xDone 不置 → 静默挂死（12 项 #8）。接口存在时间引脚，故不属"无引脚设计"。

### MAJOR-5 FB_DL_BoothExhaustDamperSeq:114,122 —— 卡涩判据无启动掩蔽/去抖
```
114: _bStuck := ABS(_fOut - fDamperActPct) > DL_BDS_STUCK;   ← 无 TON 去抖，无相内延时
122:     IF _bStuck THEN _eState := ...eFault;
```
判据：起机拍 `_fOut` 由 0 起斜坡（101 行步长 = 速率×周期，20 %/s @20 ms = 0.4 %/拍），实际风门行程时间通常 10~30 s，指令-实际偏差 1 s 内即超 10 % → 每次起机必误判卡涩锁故障。判据缺"斜坡到位前不监视"的掩蔽窗。

### MAJOR-6 FB_DL_ElectronicLineShaftSeq:53,184,199 —— 主轴相位广播无出口
```
53: _fMasterPhaseDeg : REAL := 0.0;   (* 主轴相位保持量 *)
184: _fMasterPhaseDeg := _fMasterPhaseDeg + _fAdvDeg;
199: anSlaveVelRefRpm[_nI] := _afVelRef[_nI];   ← 出口只有速度给定
```
判据：VAR_OUTPUT（36-41 行）仅速度数组 / xAllSynced / nSlaveOnline / xFault；`_fMasterPhaseDeg` 全件无消费者 → 头注释"主轴相位广播"这一主功能不存在出口，功能不成立（模块只能输出速度，无相位可广播）。

## 四、三道去重（全量 40 件）

- **道1 名称**：对 registry 1,803 件做 difflib≥0.78 + 去前缀核心名双口径比对 → **命中 9 件，真重复 0**。
  最高 3 项：`FB_DL_CoilTaperTensionSeq`↔`FB_DL_FilmTaperTension` 0.851（见道3）；`FB_DL_ColorChangeSeq`↔`FB_DL_ToolChangerSeq` 0.850（换色清洗 vs 机械换刀，介质与动作集不同）；`FC_DL_SprayFlowRateCalc`↔`FC_DL_SlewRateCalc` 0.829（流量计算 vs 斜率限制，纯词根巧合）。精确撞名 0。
- **道2 签名指纹**：按 R617 口径先算「类型序列 + 参数数 + 首三入参语义名」复合键 → **40 件复合键零同组**；纯类型序列同组 4 组 11 件（REAL×3 / REAL×4 / REAL×5，均为已知假阳性）；与 `_dedup_fingerprints.json` 比对 sig 撞 9 件、api 撞 0 件，逐件回读实现体后全部为异内核（如 `FC_DL_CrusherThroughputCalc`↔`FC_DL_PneuLeakRateCalc` 同为 REAL×5，内核为产能幂律 vs 泄漏率压降）。**真重复 0**。
- **道3 语义**：与本轮 40 件互比 + 与在册同族件比对（含水处理族 40 件 registry 无 file_path 条目，已逐一回读源码）：
  - **拒收建议 1 件**：`FB_DL_CoilTaperTensionSeq` —— 与在册 `FB_DL_WinderTensionTaperCtrl`（"给定内圈张力+锥度系数，按卷径外推张力设定，且经 fRampRate 斜坡限速输出"）同族同输入形态同输出语义（张力设定），线性锥度式 + 斜坡两者完全重合；本件新增仅"尾卷 D≥0.95Dmax 冻结"一项，未引入新数据类型域或新行业约束。同族已有 4 件（WinderTensionTaperCtrl / WinderTensionTaperCalc / WindingTensionCtrl / FilmTaperTension）。
  - **存疑放行 4 件**（供总监复议，本席不判重）：
    1. `FB_DL_ThickenerFlocDoseCtrl` vs `FC_DL_PolymerDoseCalc`（PAM 干固体单耗→质量/母液体积投加量）：前馈核心式同构，新增为底流浓度反馈 trim 与抗饱和；**但本件内联复制了该式而未调用在册 FC**，建议改"调用 FC"或说明理由。
    2. `FB_DL_CamSlavePhaseOffsetSeq` vs `FB_DL_CamPhaseTrim`/`FB_DL_CamOverrideTrim`：同为速率限幅相位偏置输出；新增"啮合互锁 + 关键区(0~20°/340~360°)拒切"属真实行业约束，按"新增工程价值"放行。
    3. `FB_DL_FurnaceDoorInterlockSeq` vs `FB_DL_LamDoorInterlock`：同为"开门三条件联锁"骨架，介质不同（气氛/正压 vs 真空），新增断气氛指令与回差退回；骨架同构度高，建议总监定夺是否计入族冗余。
    4. `FC_DL_BoothFilterLifeCalc` vs `FC_DL_DesiccantLifeEstimate`：同为"已耗量/满量程→剩余寿命%"；本件输入为压差三点并新增剩余小时外推，测量域不同，倾向放行。
  - 明确放行（防误杀）：`FC_DL_SCurveTimeOptCalc` vs `FB_DL_TrapezoidProfilePlanner`（七段 S 曲线 vs 三段梯形，**不同阶**）；`FB_DL_RotaryKnifeCutSyncCtrl` vs `FB_DL_FlyingShearSync`（位置相位锁 vs 速度级同步，控制量不可互换）；`FB_DL_BoothExhaustDamperSeq` vs `FB_DL_PaintBoothAirBalance`（开环模式序列 vs 闭环平衡 trim）；`FC_DL_PaintFilmThicknessCalc` vs `FC_DL_AnodizeFilmThicknessCalc`（涂料流变 vs 法拉第电量，物理域不同）；`FC_DL_ThickenerSettlingAreaCalc` vs `FC_DL_LamellaAreaCalc`（后者无固液衡算，输入形态不同）。

## 五、MINOR 明细（19 处）

| 件 | 行 | 判据 |
|---|---|---|
| ThickenerSettlingAreaCalc | 94 | `xSizingOk := fRiseVel < fSettlingVel`，而 A=(Qo/v)·1.15 ⇒ fRiseVel≡v/1.15，该出口恒 TRUE，无信息量 |
| ScreenPanelWearMonitor | 100 | `xReplaceAlarm := _bCalcOk AND ...`，冻结拍报警被强制收敛 FALSE（换板需求被遮蔽） |
| UnderflowDensityCalc | 18,60 | 入参注释"复核值"仅参与域闸，未与 fRhoCalc 比对，复核语义落空 |
| AnnealSoakTimeCalc | 47,52-57 | 47 行域闸已拒绝越域，52-57 行钳位为不可达死代码（自述 R117 两级回退） |
| FurnaceZoneHeatSeq | 107-108,127 | 顺序违例不按相位门控（eIdle/eAllReady 也锁存）；eAllReady 无 →eFault 路由，出现 xFault=TRUE 而 eState=eAllReady 的口径分裂 |
| AnnealCoolRateCtrl | 84 | `xRateAlarm := (...) AND _bCalcOk`，xEnable=FALSE 时超温报警静默抑制 |
| BilletTempUniformCalc | 8 | 头注释"五入参全部过非有限闸"，实际 VAR_INPUT 4 只 |
| ForgeDieLubeSeq | 8,10,53 | 头注释给出 101/102 码值，接口无 nErrCode 出口（53 行自述"本件无码出口"），口径互斥 |
| FurnaceDoorInterlockSeq | 73,100 | 段1 置 101 后 CASE 内可再覆盖为 102，组态非法被误报成正压超限 |
| CoilCarIndexSeq | 59 | 常量注释"取 5 倍公差不劣于公差"，实为定值 5.0 mm，fTolMm 最大可到 20 mm，注释与实现不符 |
| StripCrownCalc | 19,49,57 | fRefCrownPct 只进闸不参与运算（自述"不参与输出计算"），死入参 |
| SprayFlowRateCalc | 90-95 | 雾化压力钳位不置 xClamped，与流量钳位口径不一致（两处饱和仅一处报） |
| OvenCureProfileSeq | 31,68,72 | fRampCpm 只进闸不参与任何判据，升温速率监督缺失（死入参） |
| ElectrostaticVoltageCalc | 8,44 | 头注释"四入参"，实际 VAR_INPUT 5 只（44 行代码注释写"五入参"，同件自相矛盾） |
| ColorChangeSeq | 33,92 | `IF xPilotOk` 为电平判据且无"进相前须先 FALSE"校验，上一循环残留 TRUE 即假完成（试喷未做） |
| BoothFilterLifeCalc | 77-79 | `fRunHours*((span−used)/used)` 无上限钳（used 略大于 EPS 时可达 1e11 h）；DL_H_MAX 兼作"满寿命"语义借用 |
| RotaryKnifeCutSyncCtrl | 241,247 | 位置归一只做一次 ±360 折回，单拍增量 >360° 时违反 [0,360) 不变式（现工程域内不触发） |
| ElectronicLineShaftSeq | 102,111 | 偏置斜坡在 eIdle/eFault 也照推（段1 无相位门控），使能后 eRamp 立即"到位"，斜坡语义失效 |
| CamSlavePhaseOffsetSeq | 116 vs 84 | 目标越限已在 `_bCfgBad`（84 行）先判 eCfgBad，116 行 eTargetLim **永不产生**，五值 ENUM 少一可达值 |

## 六、就地修记录

**0 件**。本轮无"编译阻断 + 行为零变更"型缺陷（BLOCK 全部为语义/值通路缺陷，改动可观测行为），按 R333 例外口径一律不就地修，全部挂下轮。

## 七、挂账清单（下轮优先级）

| 优先级 | 件 | 内容 |
|---|---|---|
| P0 | CoilTaperTensionSeq / BoothExhaustDamperSeq / PaintRobotPathSeq / CamSlavePhaseOffsetSeq / AnnealCoolRateCtrl / ElectronicLineShaftSeq | 值通路统一闸：把 `_bCfgOk` 包住 CASE/顶层算式，或对每个 REAL 出口加 `IF 非有限 THEN 保持末值`；建议升为 dl_gate 机检锚点（见 QA_DEDUP_EVOLUTION R651） |
| P0 | FC_DL_ScreenEfficiencyCalc | 删除 (F+U−1) 因子，改 η=(U/F)(F−O)/(1−O)，并补 3 组验收向量 |
| P1 | FB_DL_ThickenerFlocDoseCtrl | 代理改给矿固体量或改用 FC_DL_PolymerDoseCalc 调用；修正注释方向 |
| P1 | FC_DL_StripLengthAccumCalc | 冻结分支同样推进 `_nPulsePrev`（或冻结期内置 delta=0 并记丢脉冲数） |
| P1 | FB_DL_OvenCureProfileSeq / FB_DL_BoothExhaustDamperSeq | 补段超时 TON 与卡涩掩蔽窗 |
| P2 | 19 处 MINOR | 随件修订（注释数量、死入参、死分支、钳位口径） |

## 八、存疑放行

4 件（见 §四道3）：ThickenerFlocDoseCtrl / CamSlavePhaseOffsetSeq / FurnaceDoorInterlockSeq / BoothFilterLifeCalc —— 本席倾向放行 + 条件（改造或说明），请总监复议后定稿。
另有 1 件判重但可复议：`FB_DL_CoilTaperTensionSeq`（若"尾卷冻结"被认定为有效新增工程价值，则转存疑放行）。
