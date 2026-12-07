# R92 编码派单书（40 件，一次调用按序号 1→40 顺序写盘）

## 总则
- 写盘路径：`C:\Library\DL_Motion\<Name>.st`、`C:\Library\DL_Process\<Name>.st`、`C:\Library\DL_Device\<Name>.st`
- 每个文件必须以 `// <Name> v1.0.0` 起头，紧跟一行 `// 开源溯源：clean-room 自研（族 <族名>，ST 生态实测 0 命中，无外部代码引入）`，再接 `(* ... *)` 块注释（功能 / 轮次 R92 / 邻件差异声明 / 码位）。
- 简单件（FC，36 件）：**20~50 行**（含注释，不含空行可略少），结构固定五段：
  段 0 全路径缺省 → 段 1 非有限闸 → 段 2 域闸（防零/防负/防越界）→ 段 3 主计算 → 段 4 出口闸与有效回执。
- 复杂件（FB，4 件）：**110~180 行**，ENUM 状态机 + CASE + `ELSE` 兜底 + TON 周期刷新 + 非有限闸 + 故障锁存 + 复位路径。
- 变量注释一律**同行中英双语**（`// 中文说明 [单位] / English`）。
- 禁 METHOD（本轮 4 件复杂 FB 均为无 METHOD 的纯 CASE 状态机，规避 E006/E007）；禁 PROPERTY；禁 GVL/VAR_EXTERNAL；禁 `%I/%Q` 物理地址。
- 禁构造转换：一律 `REAL_TO_LREAL` / `INT_TO_UINT` / `INT_TO_DWORD` / `REAL_TO_INT`。
- 所有 VAR 声明**分号结尾**，有行尾注释时分号在注释前。
- 每个 FC 的 `VAR_OUTPUT` 必须含 `bValid : BOOL` 与 `uErrorId : UDINT`（0 = 无事件；`16#0002_R2xx` 形态的域外码）。
- 非有限判据一律写 `(x <> x) OR (ABS(x) >= 3.0E38)`。
- **R19 三阶**：非有限闸必须让 `bValid := FALSE` 且**实值出口保持安全缺省**，不得把被检入参回灌到出口；出口处再加一道终闸。

---

## 族 A — AGV/AMR 移动底盘运动学（DL_Motion）· 10 件

### 1. FC_DL_MecanumWheelInverseCalc（C2，简单）
- IN: `fVx` 纵向速度 [m/s]、`fVy` 横向速度 [m/s]、`fOmega` 自转角速度 [rad/s]、`fRadius` 轮半径 [m]、`fHalfLen` 半轴距 a [m]、`fHalfWid` 半轮距 b [m]
- OUT: `fVelFL/fVelFR/fVelRL/fVelRR` 四轮线速度 [m/s]、`fOmegaTotal` 合成角速度
- 公式：k = fHalfLen + fHalfWid；vFL = vx − vy − ωk；vFR = vx + vy + ωk；vRL = vx + vy − ωk；vRR = vx − vy + ωk
- 域闸：fRadius < 1e-3 拒收（轮速换算依赖半径，虽本式不含半径，仍校验以保接口一致性）；k <= 0 拒收
- 出口闸：任一 |v| > 3.0 视为超速 → `bOverSpeed := TRUE`（仅告警，不否决）

### 2. FC_DL_MecanumWheelForwardCalc（C2，简单）
- IN: `fVelFL/fVelFR/fVelRL/fVelRR`、`fHalfLen`、`fHalfWid`
- OUT: `fVx`、`fVy`、`fOmega`
- 公式：k = a+b；vx = (vFL+vFR+vRL+vRR)/4；vy = (−vFL+vFR+vRL−vRR)/4；ω = (−vFL+vFR−vRL+vRR)/(4k)
- 域闸：k <= 1e-6 拒收；出口对三输出各做一次非有限复核

### 3. FC_DL_DiffDriveOdometryCalc（C2，简单）
- IN: `fDeltaLeft/fDeltaRight` 左右轮增量位移 [m]、`fWheelBase` 轮距 B [m]、`fThetaPrev` 上一周期航向 [rad]
- OUT: `fDeltaX`、`fDeltaY`、`fThetaNew`、`fDeltaS` 弧长
- 公式：ds = (dR + dL)/2；dθ = (dR − dL)/B；dx = ds·COS(θ + dθ/2)；dy = ds·SIN(θ + dθ/2)；θnew = θ + dθ
- 域闸：fWheelBase <= 1e-6 拒收；θnew 归一化到 (−π, π]（用 WHILE 或两次 IF 均可，禁 VLA）

### 4. FC_DL_PurePursuitCurvatureCalc（C2，简单）
- IN: `fTargetX/fTargetY` 预瞄点在车体坐标 [m]、`fLookAhead` 预瞄距离 [m]、`fMinLook` 最小预瞄 [m]
- OUT: `fCurvature` 曲率 [1/m]、`fAlpha` 预瞄角 [rad]
- 公式：Ld = MAX(fLookAhead, fMinLook)；alpha = ATAN2(fTargetY, fTargetX)（若无 ATAN2 用 ATAN(y/x) + 象限修正，用 IF 补全四象限）；κ = 2·SIN(alpha)/Ld
- 域闸：Ld <= 1e-3 拒收；目标点与原点重合（|x|+|y| < 1e-6）拒收

### 5. FC_DL_StanleySteerAngleCalc（C2，简单）
- IN: `fHeadingErr` 航向偏差 [rad]、`fCrossTrack` 横向偏差 [m]（左正）、`fSpeed` 车速 [m/s]、`fGain` 增益 k [-]、`fSoft` 低速软化速度 [m/s]
- OUT: `fSteerAngle` [rad]、`bSaturated`
- 公式：δ = ψe + ATAN(fGain·e / (|v| + fSoft))；限幅 ±0.6 rad，超限置 bSaturated
- 域闸：fSoft < 0 → 取 0；fGain 非有限拒收

### 6. FC_DL_AckermannSteerPairCalc（C2，简单）
- IN: `fSteerCenter` 中心轮转角 [rad]（右正）、`fWheelBase` 轴距 [m]、`fTrackWidth` 轮距 [m]
- OUT: `fSteerInner`、`fSteerOuter`
- 公式：R = fWheelBase / TAN(|δ|)（δ 近零则两轮同角）；δin = ATAN(L/(R − T/2))，δout = ATAN(L/(R + T/2))；按 δ 符号回填正负
- 域闸：|δ| < 1e-4 → 直接返回同角；R − T/2 <= 1e-6 拒收（转向几何不可达）

### 7. FC_DL_WheelSlipRatioCalc（C2，简单）
- IN: `fWheelSpeed` 轮缘线速度 [m/s]、`fVehicleSpeed` 车速 [m/s]、`fSlipLimit` 打滑阈值 [-]
- OUT: `fSlipRatio`、`bSlipAlarm`
- 公式：den = MAX(|v_veh|, 0.05)；s = (v_wheel − v_veh)/den；|s| > fSlipLimit → 告警
- 域闸：fSlipLimit <= 0 → 用 0.2 缺省

### 8. FC_DL_AgvSpeedLimitProfileCalc（C2，简单）
- IN: `fPathCurvature` 路径曲率 [1/m]、`fLatAccMax` 允许侧向加速度 [m/s²]、`fSpeedMax` 车最大速度 [m/s]
- OUT: `fSpeedLimit`、`bStraight`
- 公式：|κ| < 1e-4 → 直道，限速 = fSpeedMax 且 bStraight = TRUE；否则 v = SQRT(fLatAccMax/|κ|)，再 MIN 到 fSpeedMax
- 域闸：fLatAccMax <= 0 拒收

### 9. FC_DL_AgvChargeDockAlignCalc（C2，简单）
- IN: `fOffsetY` 横向偏差 [m]、`fAngleErr` 角度偏差 [rad]、`fDist` 到桩距离 [m]、`fAlignTolY` 横向容差 [m]、`fAlignTolA` 角度容差 [rad]
- OUT: `fSpeedCmd` 前进速度指令 [m/s]、`fYawRateCmd` 转向指令 [rad/s]、`bAligned`
- 公式：bAligned = (|fOffsetY| <= fAlignTolY) AND (|fAngleErr| <= fAlignTolA)；v = MIN(0.15, 0.3·fDist)（fDist 负则 0）；ω = 1.5·fAngleErr，限幅 ±0.4
- 域闸：fDist 非有限拒收；对齐时输出零速零转

### 10. FB_DL_AgvPathTrackSeq（C4，复杂）
- 状态机 ENUM `E_DL_AgvTrackState`：`IDLE / ALIGN / TRACK / AVOID / DOCK / FAULT`
- IN: `xEnable`、`xStart`、`xReset`、`xObstacle`、`xDockZone`、`fOffsetY`、`fAngleErr`、`fDist`、`fSpeedLimit`、`fCycleS`
- OUT: `eState`、`xRun`、`fSpeedCmd`、`fYawRateCmd`、`xFault`
- 转移：IDLE --Start&Enable--> ALIGN；ALIGN --对齐到位--> TRACK；TRACK --Obstacle--> AVOID；AVOID --解除障碍+T_AVOID 到--> TRACK；TRACK --DockZone--> DOCK；DOCK --对齐且 dist<0.05--> IDLE（完成）；任一状态 --非有限/超时--> FAULT；FAULT --Reset--> IDLE
- 必备：三个 TON（tAlign/tAvoid/tDock）**无条件周期刷新**（放在 CASE 之前）；速度指令在 AVOID 必须为 0；FAULT 出口零速；ENUM 成员 `:=` 赋值；CASE 必须有 `ELSE` 回 IDLE 并置 xFault

---

## 族 B — 铝电解槽 potline（DL_Process）· 10 件

### 11. FC_DL_PotlineBathRatioCalc（C2）
- IN: `fNaFWt` NaF 质量分数 [%]、`fAlF3Wt` AlF3 质量分数 [%]、`fCaF2Wt` [%]
- OUT: `fCryoliteRatio` 分子比 CR [-]、`fExcessAlF3` 过剩 AlF3 [%]
- 公式：nNaF = fNaFWt/41.99；nAlF3 = fAlF3Wt/83.97；CR = nNaF/nAlF3；过剩 AlF3 ≈ fAlF3Wt − (fNaFWt·83.97/41.99)/2
- 域闸：fAlF3Wt <= 0.5 拒收；二者之和 > 100 拒收

### 12. FC_DL_PotlineAluminaFeedRateCalc（C2）
- IN: `fCurrentKA` 系列电流 [kA]、`fCE` 电流效率 [%]、`fLossRatio` 氧化铝损耗率 [%]
- OUT: `fAlRate` 产铝 [kg/h]、`fAluminaRate` 氧化铝下料 [kg/h]
- 公式：fAlRate = fCurrentKA·0.3355·fCE/100；Al2O3 理论 = fAlRate·1.889；下料 = Al2O3/(1 − fLossRatio/100)
- 域闸：fLossRatio >= 100 拒收；fCE <= 0 或 > 100 拒收

### 13. FC_DL_PotlineAnodeEffectEnergyCalc（C2）
- IN: `fEffectVoltage` 效应电压 [V]、`fLineCurrentKA` [kA]、`fEffectMin` 效应时长 [min]、`fEffectsPerDay` 效应次数 [次/日]
- OUT: `fEnergyPerEffect` 单次能耗 [kWh]、`fEffectCoefficient` 效应系数 [次/槽日]、`fDailyEnergy` [kWh/日]
- 公式：单次 = V·I·t/60（kA·V·min/60 = kWh）；日能耗 = 单次×次数
- 域闸：时长 <= 0 拒收；次数 < 0 拒收

### 14. FC_DL_PotlineCellVoltageBudgetCalc（C2）
- IN: `fRevEMF` 反电动势 [V]、`fConcOver` 浓差过电位 [V]、`fActOver` 活化过电位 [V]、`fBathRes` 电解质电阻 [µΩ]、`fAnodeRes` 阳极气泡电阻 [µΩ]、`fCurrentKA`
- OUT: `fCellVoltage` 槽电压 [V]、`fOhmicDrop` 欧姆压降 [V]、`bValid`
- 公式：Rtot = (fBathRes + fAnodeRes)·1e-6 [Ω]；I = fCurrentKA·1000 [A]；欧姆 = I·Rtot；槽电压 = 反电动势+浓差+活化+欧姆
- 域闸：任一电阻 < 0 拒收；槽电压结果 > 8.0 或 < 2.0 置 bValid FALSE（工艺异常域）

### 15. FC_DL_PotlineCurrentEfficiencyCalc（C2）
- IN: `fActualAlKg` 实测产铝 [kg]、`fCurrentKA`、`fHours` 统计时长 [h]
- OUT: `fCE` 电流效率 [%]、`bValid`
- 公式：理论 = fCurrentKA·0.3355·fHours；CE = 100·实测/理论
- 域闸：理论 <= 1e-6 拒收；CE > 105 判为计量异常置 bValid FALSE

### 16. FC_DL_PotlineBathTempDeviationCalc（C2）
- IN: `fBathTemp` 槽温 [°C]、`fCR` 分子比 [-]、`fCaF2` [%]、`fMgF2` [%]
- OUT: `fLiquidus` 初晶温度 [°C]、`fSuperheat` 过热度 [°C]、`bOverheat`
- 公式：fLiquidus = 961.0 − 12.5·(fCR − 2.0) − 3.5·(fCaF2/100·100)/8.0 − 2.0·(fMgF2/8.0)（简化线性式，注释写明为工程近似式）；过热度 = 槽温 − 初晶温度；> 12 °C 置 bOverheat
- 域闸：fCR < 1.5 或 > 3.5 拒收

### 17. FC_DL_PotlineMetalLevelCalc（C2）
- IN: `fMetalMassKg` 槽内铝量 [kg]、`fCavityArea` 槽膛面积 [m²]、`fBathDepth` 电解质层厚 [cm]、`fMetalDensity` 铝液密度 [kg/m³]
- OUT: `fMetalLevel` 铝水平 [cm]、`fBathLevel` 电解质水平 [cm]、`bValid`
- 公式：fMetalLevel = fMetalMassKg/(fMetalDensity·fCavityArea)·100；fBathLevel = fMetalLevel + fBathDepth
- 域闸：面积、密度 <= 0 拒收；fMetalDensity 缺省 1.0 时用 2300.0（注释说明缺省由调用方保证）

### 18. FC_DL_PotlineBusbarShuntCalc（C2）
- IN: `fTotalCurrent` 总电流 [kA]、`fBranchRes` 本支路电阻 [µΩ]、`fOtherRes` 其余并联等效电阻 [µΩ]
- OUT: `fBranchCurrent` 本支路电流 [kA]、`fShuntRatio` 分流比 [-]
- 公式：分流比 = fOtherRes/(fBranchRes + fOtherRes)；本支路 = 总电流×分流比
- 域闸：任一电阻 <= 0 拒收

### 19. FC_DL_PotlineCrustBreakerEnergyCalc（C2）
- IN: `fImpactForce` 冲击力 [kN]、`fStroke` 行程 [mm]、`fStrikesPerBreak` 单次打壳冲击数、`fBreaksPerHour` 打壳频次 [次/h]
- OUT: `fEnergyPerBreak` 单次打壳机械能 [kJ]、`fPowerAvg` 平均功率 [kW]、`bValid`
- 公式：单次冲击 = F[kN]·s[mm]/1000 [kJ]（kN·mm = J）；单次打壳 = ×冲击数；功率 = 单次×频次/3600
- 域闸：任一 <= 0 拒收；冲击数 < 1 拒收

### 20. FB_DL_PotlineAnodeChangeSeq（C5，复杂）
- ENUM `E_DL_AnodeChangePhase`：`IDLE / APPROACH / UNCLAMP / LIFT / WITHDRAW / NEWANODE / CLAMP / COVER / VERIFY / FAULT`
- IN: `xEnable`、`xStart`、`xReset`、`xAtPosition`、`xClampOpened`、`xClampClosed`、`xLiftDone`、`xWithdrawDone`、`xNewAnodeReady`、`xCoverDone`、`fAnodeCurrentKA`、`fCurrentTargetKA`、`fCycleS`
- OUT: `ePhase`、`xCraneEnable`、`xClampCmd`、`xLiftCmd`、`xWithdrawCmd`、`xCoverCmd`、`xDone`、`xFault`、`uErrorId`
- 关键联锁：VERIFY 相若 `fAnodeCurrentKA < fCurrentTargetKA` 且持续 30 s → FAULT（新极未导通）；LIFT 前必须 `xClampOpened`；CLAMP 后才可 COVER
- 必备：≥4 个 TON 无条件刷新；每相超时监控（APPROACH 30s / LIFT 20s / VERIFY 30s）；FAULT 时所有执行器命令清零 + 锁存；Reset 边沿复位

---

## 族 C — 玻璃纤维拉丝（DL_Device）· 10 件

### 21. FC_DL_BushingTempZoneCalc（C2）
- IN: `fBaseTemp` 中心区设定 [°C]、`fGradient` 区间梯度 [°C/区]、`iZoneIndex` 区号（0 起）、`iZoneCount` 总区数
- OUT: `fZoneTemp`、`bValid`
- 公式：偏移 = fGradient·(iZoneIndex − (iZoneCount−1)/2)；fZoneTemp = 基准 + 偏移
- 域闸：iZoneCount <= 0 拒收；iZoneIndex 越界（<0 或 >= 区数）拒收；结果超出 1100~1350 °C 置 bValid FALSE

### 22. FC_DL_BushingDwellFlowCalc（C2）
- IN: `fDeltaP` 漏板上下压差 [Pa]、fHoleDia 孔径 [mm]、fDwellLen 孔长 [mm]、fViscosity 玻璃液黏度 [Pa·s]、iHoleCount、fDensity [kg/m³]
- OUT: `fFlowPerHole` 单孔质量流量 [g/h]、`fFlowTotal` 总流量 [kg/h]、`bValid`
- 公式：r = d/2/1000 [m]，L = len/1000；Q = π·Δp·r⁴/(8·μ·L) [m³/s]；单孔 = Q·ρ·3.6e6 [g/h]；总 = 单孔×孔数/1000 [kg/h]
- 域闸：μ <= 0、r<=0、L<=0 拒收；孔数 < 1 拒收

### 23. FC_DL_FiberDiameterFromDrawRateCalc（C2）
- IN: `fFlowRate` 单孔质量流量 [g/h]、`fDrawSpeed` 拉丝速度 [m/min]、`fDensity` [kg/m³]
- OUT: `fDiameterUm` 纤维直径 [µm]、`bValid`
- 公式：Q = fFlowRate/3.6e6/ρ [m³/s]... 用 m/min 换算：A = (fFlowRate/1000/ρ)/(fDrawSpeed/60) [m²]；d = 2·SQRT(A/π)·1e6 [µm]
- 域闸：fDrawSpeed <= 0、ρ <= 0 拒收；结果 > 30 µm 或 < 3 µm 置 bValid FALSE

### 24. FC_DL_WinderTraversePitchCalc（C2）
- IN: `fStrandWidth` 丝束带宽 [mm]、`fOverlapRatio` 搭接率 [-]、`fWinderSpeed` 卷绕线速 [m/min]、`fTraverseLen` 排线行程 [mm]
- OUT: `fPitch` 排线节距 [mm]、`fTraverseSpeed` 排线速度 [mm/s]、`fReversalPerMin` 每分钟换向次数
- 公式：节距 = 带宽·(1 − 搭接率)；排线速度 = 卷绕线速·1000/60·节距/（π·卷径近似用 fTraverseLen 替代）→ 简化：v_trav = 节距·(fWinderSpeed·1000/60)/(2·fTraverseLen)·... 
  **采用简化工程式**：fTraverseSpeed = fPitch · (fWinderSpeed·1000/60) / (2·fTraverseLen) [mm/s]，换向次数 = (fWinderSpeed·1000/60)/(2·fTraverseLen) [次/min]；注释注明为等比近似
- 域闸：搭接率 >= 1 或 < 0 拒收；fTraverseLen<=0 拒收

### 25. FC_DL_SizeApplicatorPickupCalc（C2）
- IN: `fSizeFlow` 浸润剂流量 [L/h]、`fSizeSolids` 固含量 [%]、`fStrandRate` 丝束产出 [kg/h]
- OUT: `fPickup` 上胶率 [%]、`bValid`
- 公式：干基 = fSizeFlow·fSizeSolids/100 [kg/h]（取密度 1.0 kg/L）；上胶率 = 100·干基/丝束产出
- 域闸：fStrandRate <= 0 拒收；上胶率 > 3% 或 < 0.1% 置 bValid FALSE（工艺窗）

### 26. FC_DL_StrandTensionAtWinderCalc（C2）
- IN: `fTotalTension` 总张力 [N]、`iStrandCount` 丝束根数、`fFrictionDrop` 导纱摩擦损失 [N]、`fAccel` 加速度 [m/s²]、`fMassPerLen` 线密度 [kg/m]
- OUT: `fTensionPerStrand` 单束张力 [cN]、`bValid`
- 公式：有效总张力 = 总张力 − 摩擦 + 线密度·加速度；单束 [N] = 有效/根数；换算 cN ×100
- 域闸：根数 < 1 拒收；有效总张力 <= 0 拒收

### 27. FC_DL_BushingPowerBalanceCalc（C2）
- IN: `fCurrent` 漏板电流 [A]、`fResistance` 漏板电阻 [mΩ]、`fSurfaceArea` 表面积 [m²]、`fTemp` 板温 [°C]、`fAmbient` 环境温度 [°C]
- OUT: `fPowerIn` 输入功率 [kW]、`fLossConv` 对流散热 [kW]、`fLossRad` 辐射散热 [kW]、`fEfficiency` [-]
- 公式：P_in = I²·R/1000/1000 [kW]（mΩ→Ω 除 1000，W→kW 除 1000）；对流 = 12·A·ΔT/1000；辐射 = 5.67e-8·0.85·A·((T+273.15)⁴−(Ta+273.15)⁴)/1000
- 域闸：R<=0 拒收；温度 <= −273.15 拒收；效率 = 1 −（对流+辐射）/P_in，P_in<=1e-6 拒收

### 28. FC_DL_FiberCoolingAirflowCalc（C2）
- IN: `fHeatToRemove` 需带走热量 [kW]、`fAirInletTemp` 进风温度 [°C]、`fAirOutletTemp` 出风温度 [°C]、`fAirDensity` [kg/m³]
- OUT: `fAirflowM3h` 风量 [m³/h]、`bValid`
- 公式：ΔT = 出 − 进；若 ΔT <= 0.5 拒收；质量流量 = Q[kW]/(1.005·ΔT) [kg/s]；体积 = 质量/密度·3600 [m³/h]
- 域闸：密度 <= 0 拒收

### 29. FC_DL_CakeMoistureDryCalc（C2）
- IN: `fWetMass` 湿饼质量 [kg]、`fDryMass` 干基质量 [kg]、`fTargetMoisture` 目标含水率 [%]、`fDryRate` 干燥速率 [kg/h]
- OUT: `fMoistureNow` 当前含水率 [%]、`fWaterToRemove` 待除水 [kg]、`fDryTimeH` 预计干燥时长 [h]
- 公式：当前 = 100·(湿−干)/湿；目标水 = 干·目标/(100−目标)... 待除 = 当前水 − 目标水；时长 = 待除/干燥速率
- 域闸：湿 <= 干 或 湿 <= 0 拒收；目标 >= 100 拒收；速率 <= 0 拒收

### 30. FB_DL_BushingDrawStartSeq（C4，复杂）
- ENUM `E_DL_DrawStartPhase`：`IDLE / HEAT / DRIP / ATTACH / RAMP / STEADY / BREAK / FAULT`
- IN: `xEnable`、`xStart`、`xReset`、`fBushingTemp`、`fTempTarget`、`xDripDetected`、`xStrandAttached`、`fWinderSpeed`、`fSpeedTarget`、`xBreakDetected`、`fCycleS`
- OUT: `ePhase`、`xHeatEnable`、`xWinderEnable`、`fSpeedCmd`、`xSteady`、`xFault`、`uErrorId`
- 转移：HEAT 达到 `fTempTarget − 5` 保持 300 s 后 → DRIP；DRIP 检出滴料 → ATTACH；ATTACH 检出附着 → RAMP；RAMP 速度按斜坡 20 m/min² 升至目标 → STEADY；STEADY 断丝 → BREAK（降速至 30% 保持 60 s 等重接）；BREAK 重接 → RAMP；任一相非有限或超时 → FAULT
- 必备：5 个 TON 无条件刷新；HEAT 温度未达标的 xWinderEnable 必须 FALSE；FAULT 时 xWinderEnable FALSE + fSpeedCmd 0（安全侧）；CASE ELSE 兜底

---

## 族 D — 啤酒酿造（DL_Process）· 10 件

### 31. FC_DL_MashStepInfusionCalc（C2）
- IN: `fMashMass` 醪液质量 [kg]、`fCp` 比热 [kJ/(kg·K)]、`fTempStart`、`fTempEnd` [°C]、`fLossRate` 热损率 [%]、`fSteamLatent` 蒸汽潜热 [kJ/kg]
- OUT: `fHeatNeed` 需热量 [kJ]、`fSteamNeed` 需蒸汽 [kg]、`bValid`
- 公式：Q = m·cp·(末−初)/(1 − 热损/100)；蒸汽 = Q/潜热
- 域闸：末 <= 初 拒收；热损 >= 100 拒收；潜热 <= 0 拒收

### 32. FC_DL_WortAerationRateCalc（C2）
- IN: `fWortFlow` 麦汁流量 [hL/h]、`fAirFlow` 无菌空气流量 [Nm³/h]、`fO2Frac` 氧体积分数 [-]、`fAbsorbEff` 吸收效率 [-]
- OUT: `fO2ppm` 溶解氧 [mg/L]、`bValid`
- 公式：供氧质量 = 风量·1.429·氧分数·效率 [kg/h] → g/h；麦汁体积 = 流量·100 L/h；ppm = 供氧 g/h / 体积 L/h ×1000
- 域闸：麦汁流量 <= 0 拒收；效率 > 1 或 <= 0 拒收；结果 > 20 ppm 置 bValid FALSE

### 33. FC_DL_WortBoilEvaporationCalc（C2）
- IN: `fVolBefore` 煮沸前体积 [hL]、`fVolAfter` 煮沸后体积 [hL]、`fBoilMin` 煮沸时长 [min]
- OUT: `fEvapRate` 蒸发强度 [%/h]、`fTotalEvap` 总蒸发率 [%]、`bValid`
- 公式：总蒸发 = 100·(前−后)/前；强度 = 总蒸发·60/时长
- 域闸：时长 <= 0 拒收；后 > 前 拒收（体积不得增加）

### 34. FC_DL_FermentAttenuationCalc（C2）
- IN: `fOrigExtract` 原麦汁浓度 [°P]、`fApparentExtract` 表观浓度 [°P]
- OUT: `fApparentAtten` 表观发酵度 [%]、`fAlcoholVol` 酒精度 [%v/v]、`bValid`
- 公式：表观发酵度 = 100·(原−表观)/原；酒精度 ≈ (原 − 表观)·0.51
- 域闸：原 <= 0 拒收；表观 > 原 拒收；发酵度 > 95 置 bValid FALSE

### 35. FC_DL_YeastPitchRateCalc（C2）
- IN: `fCellCount` 酵母细胞数 [百万/mL]、`fViability` 活率 [%]、`fWortVol` 麦汁量 [hL]、`fPitchRate` 目标接种率 [百万/mL/°P]、`fPlato`
- OUT: `fYeastMass` 需酵母泥 [kg]、`bValid`
- 公式：需活细胞总数 = 目标接种率·fPlato·体积[L]；可用活细胞 = 细胞数·活率/100；酵母泥质量按 1e9 cells/g 折算 → kg
- 域闸：活率 <= 0、体积 <= 0、fPlato <= 0 拒收

### 36. FC_DL_DiacetylRestWindowCalc（C2）
- IN: `fTemp` 还原温度 [°C]、`fDiacetylNow` 当前双乙酰 [mg/L]、`fDiacetylTarget` 目标 [mg/L]、`fRateRef` 参考温度下衰减速率 [1/h]、`fTempRef` 参考温度 [°C]
- OUT: `fHoursNeeded` 预计还原时长 [h]、`bValid`
- 公式：速率 = fRateRef·2^((T − Tref)/10)（Q10=2 工程近似）；时长 = LN(当前/目标)/速率
- 域闸：当前 <= 目标 → 时长 0 直接返回；目标 <= 0、速率 <= 0 拒收

### 37. FC_DL_KegFillingCounterPressureCalc（C2）
- IN: `fBeerTemp` 酒温 [°C]、`fCO2Vol` 目标 CO2 体积倍数 [-]、`fHenryK` 亨利常数 [bar]、`fHeight` 液柱高度 [m]、`fDensity` 密度 [kg/m³]
- OUT: `fCounterPressure` 背压 [bar]、`bValid`
- 公式：饱和压 = fHenryK·fCO2Vol·(1 + 0.02·(T−10))（温度修正工程式）；静压 = ρ·9.81·h/1e5；背压 = 饱和 + 静压 + 0.2 裕量
- 域闸：fCO2Vol <= 0、fHenryK <= 0 拒收；背压 > 6 bar 置 bValid FALSE

### 38. FC_DL_CipCausticStrengthCalc（C2）
- IN: `fConcNow` 当前碱液浓度 [%]、`fVolNow` 当前液量 [L]、`fConcTarget` 目标浓度 [%]、`fConcStock` 浓碱浓度 [%]
- OUT: `fAddVol` 需补浓碱体积 [L]、`fAddWater` 需补水体积 [L]、`bValid`
- 公式：目标碱量 = fConcTarget·fVolNow/100；当前碱量；缺量/（浓碱−目标）→ 补碱体积；若当前浓度高于目标则补水 = fVolNow·(当前/目标 − 1)
- 域闸：fConcTarget <= 0 或 >= fConcStock 拒收；fVolNow <= 0 拒收

### 39. FC_DL_BeerCoolingLoadCalc（C2）
- IN: `fFlow` 流量 [hL/h]、`fTempIn` 进料温度 [°C]、`fTempOut` 出料温度 [°C]、`fCp` 比热 [kJ/(kg·K)]、`fDensity` [kg/m³]、`fFermentHeat` 发酵放热 [kW]
- OUT: `fCoolLoad` 冷负荷 [kW]、`bValid`
- 公式：质量流量 = fFlow·100/3600·ρ [kg/s]；显热 = 质量流量·cp·(进−出)；总 = 显热 + 发酵热
- 域闸：出 >= 进 拒收；流量 <= 0 拒收

### 40. FB_DL_BrewFermentTempRampSeq（C4，复杂）
- ENUM `E_DL_FermentRampPhase`：`IDLE / PITCH / MAIN / REST / COOL / HOLD / FAULT`
- IN: `xEnable`、`xStart`、`xReset`、`fTankTemp`、`fPitchTemp`、`fMainTemp`、`fRestTemp`、`fCoolTemp`、`fRampRate` [°C/h]、`fExtract`、`fExtractEnd`、`fCycleS`
- OUT: `ePhase`、`fTempSp` 温度设定、`xCoolValve`、`xHeatValve`、`xDone`、`xFault`、`uErrorId`
- 转移：PITCH 到 fTankTemp 达 fPitchTemp±0.5 → MAIN；MAIN 当 fExtract <= fExtractEnd → REST；REST 满 48 h → COOL；COOL 到 fCoolTemp → HOLD；HOLD 满 24 h → DONE（回 IDLE 置 xDone）
- 斜坡：设定值以 fRampRate 斜坡逼近目标（每周期增量 = 速率·fCycleS/3600），**不得阶跃**
- 必备：6 个 TON 无条件刷新；冷却/加热双阀互锁（不得同时 TRUE）；温度非有限 → FAULT 且双阀 FALSE；CASE ELSE 兜底
