# R93 编码作业书（42 件：40 入库 + 2 说明）

编码席按序号 1→40 顺序写盘，路径 `C:\Library\<Category>\<Name>.st`。
每件必须：①文件头 6 行块注释（功能 / 量纲单位 / 工况边界 / 代数值回代自检结果 / 开源溯源 clean-room 声明 / 复杂度）；②变量同行中英双语注释；③无占位符。

## 通用红线（逐件自检）
- 禁 `LREAL(x)`/`UINT(n)` 构造式转换 → `REAL_TO_LREAL`/`INT_TO_UINT`
- 禁 PROPERTY、GVL、VAR_EXTERNAL、%I/%Q/%M 物理地址
- 每个 VAR 声明以 `;` 结尾；ENUM 成员用 `:=`
- 除法前防零：分母加 `IF den > 1.0E-9` 或 `MAX(den,eps)`
- **非有限闸必须闸断实值通路（R19）**：`IF NOT(xFinite) THEN out := safe; xValid := FALSE; RETURN/ELSE分支;` 不得只置 xValid 而让 NaN 流到出口
- **判据与出口同源于原始值（R24）**：不得先 LIMIT 到量程再判超限
- 每件给 `xValid`/`xFault` 且故障时出口取安全值
- ENUM 名全库唯一（前缀 E_DL_ + 本件语义）

---

## 族 A 港口岸桥/场桥（序号 1-10）

### 1. FB_DL_GantryCraneAnchoringSeq（C4 · DL_Motion）
状态机：`E_DL_GcAnchorPhase {IDLE:=0, WIND_WARN:=10, DECEL:=20, CLAMPING:=30, ANCHORING:=40, ANCHORED:=50, RELEASING:=60, FAULT:=90}`，CASE 带 ELSE 兜底→FAULT+xFault。
输入：`xEnable, xRelease, rWindMs, xRailClampFb, xAnchorFb, rTimeoutS`
输出：`xClampCmd, xAnchorCmd, ePhase, xPermitTravel, xFault, nFaultCode`
逻辑：风速 <13.8 正常；13.8~20 降速（WIND_WARN）；20~25 → DECEL→CLAMPING→ANCHORED；>25 直接 ANCHORING。每相独立 TON 超时（R732），超时→FAULT 并回退命令。RELEASE 仅当风速 <13.8 且 xRelease。TON 实例每周期无条件调用（R7）。
码位：9101 夹轨超时 / 9102 锚定超时 / 9103 解除超时 / 9104 风速越限解除被拒。

### 2. FC_DL_TrolleyPendulumAngleCalc（C2 · DL_Motion）
输入 `rAccelMps2, rRopeLenM, rGravity(=9.80665), rAccelLimit(=1.0)`
输出 `rSwayAngleDeg, rPeriodS, xValid, xFault`
`θ = DEG(ATAN2(ABS(a), g))`，钳 ±15°；`T = 2π·SQRT(L/g)`（L>0.1 否则 fault 9301）。
回代：a=0.5, L=20 → θ=2.92°, T=8.97 s。

### 3. FC_DL_TrolleyAccelProfileCalc（C1 · DL_Motion）
输入 `rDistM, rVmaxMps, rAccMps2`（三者 >0）
输出 `rTAccS, rTCruiseS, rVPeakMps, xTriangular, xReachable`
若 `2*(v²/(2a)) > d` → 三角：`vPeak=SQRT(a*d)`，`tAcc=vPeak/a`，`tCruise=0`；否则梯形。
回代：d=10, v=2, a=0.5 → 2*4=8 <10 → 梯形 tAcc=4 s, dAcc=4 m, tCruise=(10-8)/2=1 s。

### 4. FC_DL_HoistSyncSpeedCalc（C2 · DL_Motion）
输入 `rVMasterMps, rVSlaveMps, rKp(=0.8), rTrimMaxMps(=0.05), rDevLimitMps(=0.02)`
输出 `rSlaveTrimMps, rDevMps, xInSync, xValid`
`dev=vMaster-vSlave; trim=LIMIT(-rTrimMax, Kp*dev, rTrimMax)`；`xInSync := ABS(dev)<=limit`。
回代：0.50/0.46 → dev=0.04, trim=0.032, 不 in-sync。

### 5. FC_DL_SpreaderTwistLockChk（C2 · DL_Device）
输入 `xLockFL,xLockFR,xLockRL,xLockRR, xUnlockFL..RR`（8 个 BOOL）
输出 `nLockState(0未知/1全锁/2全开/3故障), xLockedOk, xUnlockedOk, xFault, nFaultCode`
全锁 = 4 锁位 ON 且 4 开位 OFF；全开反之；混合/同角双 ON → 3+ fault 9201。

### 6. FC_DL_StsCraneRailClampChk（C1 · DL_Device）
输入 `xClampCmd, xClampFb, xRailPresent, xAnchorFb`
输出 `xClampOk, xIllegal, nFaultCode`
`xClampOk := xClampCmd AND xClampFb AND xRailPresent`；命令与反馈不一致 → xIllegal（9202 命令不一致 / 9203 无轨）。
超时由调用方 FB 计时（本件不持 TON，保持纯函数）。

### 7. FC_DL_CraneWindSpeedLimitChk（C1 · DL_Device）
输入 `rWindMs, rGustMs`（阵风取 3 s 均值）
输出 `nLevel(0正常/1降速/2停工/3锚定), xPermitWork, xPermitTravel, xRequireAnchor`
阈值常量（GB/T 3811 工作状态风）：13.8 / 20.0 / 25.0 m/s。以 **MAX(均值, 阵风)** 判定。
回代：22.0 → level 2；26.0 → level 3。

### 8. FC_DL_ContainerStackHeightCalc（C2 · DL_Algo）
输入 `nTier(1..nMaxTier), nMaxTier, rTierHm(=2.591), rBaseHm(=0.30), rMaxStackHm(=30.0)`
输出 `rTopElevM, nFreeTier, xOverHeight, xValid`
`top = base + (tier-1)*tierH + tierH`；tier 越界 → xValid FALSE + 9611。
回代：tier=5 → 0.30+4*2.591+2.591=13.25 m。

### 9. FC_DL_CraneCycleTimeEstimate（C2 · DL_Algo）
输入 `rHoistDistM(=20), rTrolleyDistM(=30), rGantryDistM(=0), rVHoist(=1.2), rVTrolley(=2.5), rVGantry(=3.0), rAcc(=0.5), rFixedS(=25.0)`
输出 `rHoistS, rTrolleyS, rGantryS, rCycleS`
每轴用梯形时间：`t = d/v + v/a`（当 d>=v²/a），否则 `2*SQRT(d/a)`；总 = 三轴 + fixed。
回代：hoist 20/1.2+1.2/0.5=19.1 s；trolley 30/2.5+2.5/0.5=17.0 s；cycle=19.1+17+0+25=61.1 s。

### 10. FC_DL_CraneLoadMomentCalc（C2 · DL_Algo）
输入 `rLoadT, rOutreachM, rCraneWeightT, rCgDistM, rWheelBaseM(=16.0), rSfMin(=1.5)`
输出 `rOverturnMomentTm, rResistMomentTm, rSafetyFactor, xSafe, xValid`
`Mo = W_load*L_out`；`Mr = W_crane*Cg + W_crane*(RailBase - Cg)`，简化 `Mr = W_crane*WheelBase/2`；`SF=Mr/Mo`。
回代：load 40 t @ 40 m → Mo=1600；crane 1000 t ×8 = 8000；SF=5.0 → safe。

---

## 族 B 卷烟制丝线（序号 11-20）

### 11. FB_DL_TobaccoCuttingLineSeq（C4 · DL_Process）
`E_DL_TobCutPhase {IDLE:=0, FEEDING:=10, CUTTING:=20, DRYING:=30, COOLING:=40, BLENDING:=50, DONE:=60, FAULT:=90}`
输入：`xStart, xStop, xFeedReady, xCutterReady, xDryerReady, rMoistOutPct, rMoistTargetPct, rTimeoutS`
输出：`xFeedCmd, xCutterCmd, xDryerCmd, xBlendCmd, ePhase, xComplete, xFault, nFaultCode`
每相独立 TON 超时；DRYING 出口水分进入 `[target±0.5]` 才转 COOLING（否则停在上限并报 9401 水分偏超时）；xStop 任意相 → 按逆序停（先停 cutter 再停 feed）。
码位 9401..9406。

### 12. FC_DL_CutTobaccoWidthCalc（C2 · DL_Process）
输入 `rLineSpeedMps, nRpm, nBlades, rTargetMm(=1.0), rTolMm(=0.1)`
输出 `rWidthMm, xInTolerance, xValid`
`w_mm = (rLineSpeedMps*1000*60)/(nRpm*nBlades)`（nRpm>0, nBlades>0）
回代：v=0.5, rpm=3000, blades=10 → 500*60/30000=1.0 mm ✓ 目标 1.0。

### 13. FC_DL_StemExpansionRateCalc（C2 · DL_Process）
输入 `rBulkDensBefore(=0.35 g/cm³), rBulkDensAfter(=0.18)`
输出 `rExpansionPct, xValid`
`rate = (before/after - 1)*100`；after<=0 → fault。
回代：0.35/0.18-1=94.4%。

### 14. FC_DL_DryerMoistureRemovalCalc（C2 · DL_Process）
输入 `rFeedKgH(=5000 湿基), rMoistInPct(=18), rMoistOutPct(=12)`
输出 `rWaterRemovedKgH, rDryMatterKgH, xValid`
干物料 `Gd = G*(100-w1)/100`；去水 `W = Gd*(w1-w2)/(100-w2)`。
回代：Gd=4100；W=4100*6/88=279.5 kg/h。

### 15. FC_DL_CasingRateCalc（C2 · DL_Process）
输入 `rLeafKgH(=5000), rCasingKgH, rTargetPct(=3.0), rTolPct(=0.2)`
输出 `rRatePct, rCasingFlowLh(=按密度 1.05), xInTolerance`
`rate = casing/leaf*100`。

### 16. FC_DL_FlavorDosingCalc（C2 · DL_Process）
输入 `rCutTobaccoKgH(=4000), rTargetPct(=0.8), rDensityKgL(=0.95), rActualFlowLh`
输出 `rSetFlowLh, rActualPct, rDevPct, xValid`
`setFlow = G*rate/100/ρ`。

### 17. FC_DL_TobaccoComponentRatioCalc（C1 · DL_Process）
输入 `rLeafCutPct, rStemCutPct, rExpandedPct`
输出 `rSumPct, xBalanced(Σ=100±0.1), nDominant(1/2/3)`
三值任一 <0 → xValid FALSE 9501。

### 18. FC_DL_LeafConditioningMoistureCalc（C2 · DL_Process）
输入 `rFeedKgH(=6000), rMoistInPct(=12), rMoistOutPct(=18), rSteamKgH`
输出 `rWaterAddKgH, rTotalWaterKgH, xValid`
`Wadd = Gd*(w2-w1)/(100-w2)`，Gd 按入口湿基算。

### 19. FC_DL_TobaccoFillValueCalc（C1 · DL_Process）
输入 `rSampleMassG(=50), rCylinderVolMl(=500)`（松装）
输出 `rFillValueCm3g, xValid`
`FV = V/m`；回代 500/50=10 cm³/g（膨胀丝 8~12）。

### 20. FC_DL_CutTobaccoFinesCalc（C1 · DL_Process）
输入 `rSampleG(=100), rFinesG(≤0.5mm), rLongG(≥2.5mm)`
输出 `rFinesPct, rLongPct, xValid`
两率与 >100 → 9511。

---

## 族 C 数据中心精密空调（序号 21-30）

### 21. FB_DL_CrahGroupEconomizerSeq（C4 · DL_Device）
`E_DL_EconMode {MECH:=0, PARTIAL:=10, FREE:=20, MIXED:=30, FAULT:=90}`
输入：`xEnable, rOutdoorEnthalpyKJkg, rReturnEnthalpyKJkg, rOutdoorTempC, nUnitsAvail, rDeltaHystKJkg(=4.0), rTimeoutS`
输出：`nFreeUnits, nMechUnits, xDamperOpen, eMode, xFault, nFaultCode`
判据：`rOutdoor < rReturn - hyst` → FREE；两者相近（±hyst）→ MIXED；否则 MECH。nUnitsAvail=0 → FAULT 9601。切换须滞环 + 最短驻留 120 s（TON）。每相独立超时。
码位 9601..9605。

### 22. FC_DL_CrahCoolingCapacityCalc（C2 · DL_Device）
输入 `rAirflowM3h(=8000), rTreturnC(=35), rTsupplyC(=22), rRho(=1.2), rCp(=1.005)`
输出 `rCoolingKw, rSensibleRatio?`（只给 Kw 与 `rDeltaT`）
`Q_kW = ρ*cp*V(m³/s)*ΔT`；V(m³/s)=V/3600。
回代：8000 m³/h, ΔT=13 → 1.2*1.005*2.222*13=34.8 kW。

### 23. FC_DL_RackAirflowDemandCalc（C2 · DL_Device）
输入 `rRackLoadKw(=8), rDeltaTC(=12), rRho(=1.2), rCp(=1.005)`
输出 `rAirflowM3h, xValid`
`V(m³/h) = 3600*Q/(ρ*cp*ΔT)`。
回代：3600*8/(1.206*12)=1990 m³/h。

### 24. FC_DL_ChilledWaterDeltaTCalc（C1 · DL_Device）
输入 `rLoadKw(=100), rFlowM3h(=17.2), rRho(=1000), rCp(=4.186)`
输出 `rDeltaTK, rFlowForTargetM3h`
`Q = ρ*cp*V̇*ΔT`，V̇ m³/s → `ΔT = Q/(ρ*cp*V̇)`。
回代：17.2 m³/h → 0.004778 m³/s → 100000/(1000*4.186*0.004778)=5.0 K ✓

### 25. FC_DL_CrahSupplyTempResetCalc（C2 · DL_Device）
输入 `rWorstRackInletC(=27), rRackTargetC(=24), rGain(=0.6), rMinC(=18), rMaxC(=27), rBaseC(=20)`
输出 `rSupplySetpointC, xClamped, xValid`
`sp = base + gain*(worst - target)`，LIMIT 到 [min,max]。
回代：20+0.6*3=21.8 ℃。

### 26. FC_DL_PueInstantCalc（C1 · DL_Device）
输入 `rItKw(=500), rTotalKw(=700)`
输出 `rPue, xValid`（it<=0 → fault 9621）
回代：1.40。

### 27. FC_DL_AisleLeakageMixCalc（C2 · DL_Device）
输入 `rColdC(=22), rHotC(=35), rLeakRatio(=0.15)`
输出 `rMixedC, rColdSupplyDeficitK`
`Tmix = leak*hot + (1-leak)*cold`。ratio 钳 [0,1]。
回代：0.15*35+0.85*22=23.95 ℃。

### 28. FC_DL_UpsLoadRateCalc（C1 · DL_Device）
输入 `rLoadKw(=320), rRatedKw(=400), nModules(=4), nRedundant(=1)`
输出 `rLoadRatePct, rMaxPermittedPct, xOverload, xRedundancyOk`
`maxPct = (n-nRed)/n*100`；回代 400 kW×3/4=300 kW → 320>300 → overload。

### 29. FC_DL_BatteryBackupTimeCalc（C2 · DL_Device）
输入 `rCapacityAh(=200), rStringV(=480), rLoadKw(=100), rDerate(=0.85), rEolFactor(=0.8)`
输出 `rBackupMin, xValid`
`t_min = C*V*derate*eol/(P*1000)*60`。
回代：200*480*0.85*0.8=65280 Wh；/100 kW=0.6528 h=39.2 min。

### 30. FC_DL_FreeCoolingHoursCalc（C2 · DL_Device）
输入 `arOutdoorC : ARRAY[1..24] OF REAL`（逐时）、`rReturnC(=30)`, `rHystK(=2.0)`
输出 `rFreeHours, nFreeBins, rMinOutdoorC`
固定 24 长数组（禁 VLA）。每格 `out < return - hyst` 计 1 h。

---

## 族 D 铸造砂处理与造型线（序号 31-40）

### 31. FB_DL_MoldingLineSandSeq（C4 · DL_Process）
`E_DL_SandLinePhase {IDLE:=0, RETURN_SAND:=10, MAGNET:=20, COOLING:=30, MULLING:=40, AERATING:=50, MOLDING:=60, POURING:=70, FAULT:=90}`
输入：`xStart, xStop, xSandReady, xMoldReady, xPourPermit, rSandTempC, rSandTempMaxC(=45), rTimeoutS`
输出：`xReturnCmd, xMagnetCmd, xCoolCmd, xMullerCmd, xAerateCmd, xMoldCmd, xPourCmd, ePhase, xFault, nFaultCode`
COOLING 需 `rSandTempC <= rSandTempMaxC` 才转 MULLING，超时 9701；POURING 需 `xPourPermit`，否则驻留并告警 9702。每相独立超时、独立使能出口（R731/R732）。

### 32. FC_DL_GreenSandMoistureTargetCalc（C2 · DL_Process）
输入 `rCompactabilityPct(=38), rA(=0.55), rB(=0.0525)`
输出 `rTargetMoisturePct, xValid`
经验线性：`w = a + b*CB` → 0.55+1.995=2.545%？过低。改用 `w = 1.2 + 0.04*CB` → 38 → 2.72%。**采用 a=1.2, b=0.04，回代 38→2.72%**（湿型砂 2.5~3.5% 合理）。CB 钳 [20,60]。

### 33. FC_DL_SandToMetalRatioCalc（C1 · DL_Process）
输入 `rSandKgH(=120000), rMetalKgH(=15000)`
输出 `rRatio, xValid`（metal<=0 → 9711）
回代：8.0。

### 34. FC_DL_MullerBatchWeightCalc（C2 · DL_Process）
输入 `rCapacityKg(=2000), rFillFactor(=0.75), rNewSandPct(=10), rBentonitePct(=1.2), rWaterPct(=2.8)`
输出 `rBatchKg, rNewSandKg, rBentoniteKg, rWaterKg, rReturnSandKg`
回代：batch=1500；新砂 150；膨润土 18；水 42；旧砂 1500-150-18-42=1290。

### 35. FC_DL_BentoniteAdditiveCalc（C2 · DL_Process）
输入 `rMbValueMl(=35 亚甲基蓝吸附量/100g 砂), rMbTarget(=40), rSandRateKgH(=120000), rEffPct(=65)`
输出 `rDeficitMb, rBentoniteKgH, xValid`
有效膨润土需补 `ΔMB/ (eff)`；`addKg = sandRate * deficit/100 * 100/eff /100`……明确给出：`addKgH = rSandRateKgH * (deficit/100.0) * (100.0/rEffPct)`
回代：deficit=5 → 120000*0.05*1.538=9231？过大。改为按「每 1 ml MB 当量需 0.15% 膨润土」：`addPct = deficit*0.15 = 0.75%` → 900 kg/h。**采用 0.15 系数**。

### 36. FC_DL_GreenSandCompactabilityCalc（C1 · DL_Process）
输入 `rMoisturePct(=3.0), rA(=1.2), rB(=0.04)`
输出 `rCompactabilityPct, xInRange(30~45), xValid`
`CB = (w - a)/b`，b 不可为 0。回代 3.0 → 45%。

### 37. FC_DL_MoldClampForceCalc（C2 · DL_Process）
输入 `rCavityVolL(=12), rMetalDensityKgL(=7.0 铁水), rGravity(=9.80665), rSf(=1.5)`
输出 `rBuoyancyKn, rClampKn, xValid`
`F = V*ρ*g/1000 kN`；`clamp = F*SF`。
回代：12*7*9.80665/1000=0.824 kN；×1.5=1.24 kN（小件，合理）。

### 38. FC_DL_PouringTimeCalc（C2 · DL_Process）
输入 `rPourWeightKg(=50), rCoeff(=1.8 s/√kg), rMinS(=4.0), rMaxS(=30.0)`
输出 `rPourTimeS, xClamped, xValid`
`t = k*SQRT(G)`。回代 1.8*7.07=12.7 s。

### 39. FC_DL_ShakeoutCoolingTimeCalc（C1 · DL_Process）
输入 `rVolumeCm3(=2000), rSurfaceCm2(=1200), rModulusCoeffB(=2.5 min/cm²)`
输出 `rCoolingMin, rModulusCm, xValid`
Chvorinov：`t = B*(V/A)^2`。回代 V/A=1.667 → 2.5*2.78=6.94 min。

### 40. FC_DL_CoreSandBakeCurveCalc（C2 · DL_Process）
输入 `rTargetC(=200), rRampKmin(=3.0), rStartC(=25), rHoldMin(=60)`
输出 `rRampMin, rTotalMin, rResidualMoistPct`
`ramp = (target-start)/rate`；`total = ramp + hold`；残余水分按 hold 时间指数衰减 `res = 1.5*EXP(-hold/40)`。
回代：ramp=58.3 min；total=118.3；res=1.5*EXP(-1.5)=0.33%。
