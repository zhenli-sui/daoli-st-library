# ROUND_PLAN_R88 — 2026-11-25 02:23（当日首轮·冲刺轮）

- 目标 40：复杂 4 + 简单 36（简单占 90.0%，铁律二达标：≥28）
- 冲刺判定：今日累计 0 < 1×38 → 复杂上限 4（已执行）
- 存量修复配额：当日首轮，允许 ≤4 件（不计产出，另表 R88_FIX）
- 磁盘差集：registry 1764 / .st 1764 / 双向差集 0；40 名与 registry+磁盘双查 **零撞名**
- 开源供料：猎人同轮并行采集，队列当前 209 条（绿 149/黄 60/红 0）

| # | 组件名 | 分类 | 前缀 | 功能 | 来源标签 | 复杂度 | 批次 | 档 |
|---|---|---|---|---|---|---|---|---|
| 1 | FB_DL_GearHobAxialShiftSeq | DL_Motion | FB_DL | 滚齿轴向窜刀与对刀状态机（窜刀量/换位/回零/超程） | VERT-DOMAIN/齿轮工艺 | C4 | 1 | 复杂 |
| 2 | FB_DL_HoneHeadExpansionSeq | DL_Motion | FB_DL | 珩磨头涨缩与往复联动序（进给/保压/退刀/超时） | VERT-DOMAIN/表面精整 | C4 | 1 | 复杂 |
| 3 | FB_DL_ElectrolyzerStackPurgeSeq | DL_Process | FB_DL | 电解槽氮气吹扫与升压序（置换率/保压/泄放） | VERT-DOMAIN/氢能 | C4 | 1 | 复杂 |
| 4 | FB_DL_SputterTargetBurnInSeq | DL_Process | FB_DL | 溅射靶预烧与功率爬坡序（真空/气流/打火保护） | VERT-DOMAIN/半导体 | C4 | 1 | 复杂 |
| 5 | FC_DL_GearModuleFromCpCalc | DL_MathData | FC_DL | 由周节Cp反算模数m并校验范围 | VERT-DOMAIN/齿轮工艺|语义邻域 | C2 | 2 | 简单 |
| 6 | FC_DL_GearAddendumCircleCalc | DL_MathData | FC_DL | 齿顶圆直径da=m(z+2ha*) | VERT-DOMAIN/齿轮工艺|语义邻域 | C2 | 2 | 简单 |
| 7 | FC_DL_GearRootCircleCalc | DL_MathData | FC_DL | 齿根圆直径df=m(z-2.5) | VERT-DOMAIN/齿轮工艺|语义邻域 | C2 | 2 | 简单 |
| 8 | FC_DL_GearBaseCircleCalc | DL_MathData | FC_DL | 基圆直径db=m·z·cosα | VERT-DOMAIN/齿轮工艺|语义邻域 | C2 | 2 | 简单 |
| 9 | FC_DL_GearSpanMeasurementCalc | DL_MathData | FC_DL | 跨k齿公法线长度Wk | VERT-DOMAIN/齿轮工艺|语义邻域 | C2 | 2 | 简单 |
| 10 | FC_DL_GearToothThicknessCalc | DL_MathData | FC_DL | 分度圆弦齿厚s | VERT-DOMAIN/齿轮工艺|语义邻域 | C2 | 2 | 简单 |
| 11 | FC_DL_GearBacklashAllowCalc | DL_Algo | FC_DL | 齿侧间隙允许值(中心距/温升) | VERT-DOMAIN/齿轮工艺|语义邻域 | C2 | 2 | 简单 |
| 12 | FC_DL_GearContactRatioCalc | DL_Algo | FC_DL | 端面重合度εα | VERT-DOMAIN/齿轮工艺|语义邻域 | C2 | 2 | 简单 |
| 13 | FC_DL_GearUndercutLimitCalc | DL_Algo | FC_DL | 不根切最小齿数zmin | VERT-DOMAIN/齿轮工艺|语义邻域 | C2 | 2 | 简单 |
| 14 | FC_DL_HoneCrosshatchAngleCalc | DL_MathData | FC_DL | 珩磨网纹夹角2atan(vr/vt) | VERT-DOMAIN/表面精整|语义邻域 | C1 | 2 | 简单 |
| 15 | FC_DL_HoneStonePressureCalc | DL_Algo | FC_DL | 珩磨油石比压(力/面积) | VERT-DOMAIN/表面精整|语义邻域 | C1 | 2 | 简单 |
| 16 | FC_DL_GrindWheelPeripheralSpeedCalc | DL_MathData | FC_DL | 砂轮线速度m/s | VERT-DOMAIN/表面精整|语义邻域 | C1 | 2 | 简单 |
| 17 | FC_DL_GrindSpecificEnergyCalc | DL_MathData | FC_DL | 比磨削能J/mm³ | VERT-DOMAIN/表面精整|语义邻域 | C1 | 2 | 简单 |
| 18 | FC_DL_BoreRoundnessCalc | DL_Algo | FC_DL | 圆度(极值半径差) | VERT-DOMAIN/表面精整|语义邻域 | C1 | 2 | 简单 |
| 19 | FC_DL_BoreCylindricityCalc | DL_Algo | FC_DL | 圆柱度(多截面合成) | VERT-DOMAIN/表面精整|语义邻域 | C1 | 2 | 简单 |
| 20 | FC_DL_PolishPadPressureCalc | DL_Algo | FC_DL | 抛光垫比压 | VERT-DOMAIN/表面精整|语义邻域 | C1 | 2 | 简单 |
| 21 | FC_DL_DeburrBrushSpeedCalc | DL_MathData | FC_DL | 去毛刺刷线速度 | VERT-DOMAIN/表面精整|语义邻域 | C1 | 2 | 简单 |
| 22 | FC_DL_SurfaceRoughnessRzFromRaCalc | DL_Algo | FC_DL | Ra→Rz换算与区间校验 | VERT-DOMAIN/表面精整|语义邻域 | C1 | 2 | 简单 |
| 23 | FC_DL_ElectrolyzerH2RateCalc | DL_MathData | FC_DL | 法拉第产氢率Nm³/h | VERT-DOMAIN/氢能|语义邻域 | C1 | 3 | 简单 |
| 24 | FC_DL_ElectrolyzerCellVoltageCalc | DL_MathData | FC_DL | 单槽电压(能斯特+欧姆) | VERT-DOMAIN/氢能|语义邻域 | C1 | 3 | 简单 |
| 25 | FC_DL_ElectrolyzerEfficiencyHHVCalc | DL_Algo | FC_DL | HHV电解效率 | VERT-DOMAIN/氢能|语义邻域 | C1 | 3 | 简单 |
| 26 | FC_DL_ElectrolyzerKohConcCalc | DL_MathData | FC_DL | KOH质量分数与电导率 | VERT-DOMAIN/氢能|语义邻域 | C1 | 3 | 简单 |
| 27 | FC_DL_FuelCellStoichAirCalc | DL_MathData | FC_DL | 电堆空气计量比 | VERT-DOMAIN/氢能|语义邻域 | C1 | 3 | 简单 |
| 28 | FC_DL_FuelCellWaterBalanceCalc | DL_Algo | FC_DL | 阴极水平衡 | VERT-DOMAIN/氢能|语义邻域 | C1 | 3 | 简单 |
| 29 | FC_DL_H2PurgeIntervalCalc | DL_Algo | FC_DL | 氢气吹扫周期(杂质累积) | VERT-DOMAIN/氢能|语义邻域 | C1 | 3 | 简单 |
| 30 | FC_DL_H2LeakRateCalc | DL_MathData | FC_DL | 压降法泄漏率 | VERT-DOMAIN/氢能|语义邻域 | C1 | 3 | 简单 |
| 31 | FC_DL_ElectrolyzerStackThermalCalc | DL_MathData | FC_DL | 电堆热负荷 | VERT-DOMAIN/氢能|语义邻域 | C1 | 3 | 简单 |
| 32 | FC_DL_SputterDepositionRateCalc | DL_MathData | FC_DL | 溅射沉积速率nm/min | VERT-DOMAIN/半导体|语义邻域 | C2 | 3 | 简单 |
| 33 | FC_DL_SputterTargetUtilCalc | DL_Algo | FC_DL | 靶材利用率(侵蚀剖面) | VERT-DOMAIN/半导体|语义邻域 | C2 | 3 | 简单 |
| 34 | FC_DL_EpitaxyGrowthRateCalc | DL_MathData | FC_DL | 外延生长速率 | VERT-DOMAIN/半导体|语义邻域 | C2 | 3 | 简单 |
| 35 | FC_DL_CvdFilmStressCalc | DL_MathData | FC_DL | Stoney薄膜应力 | VERT-DOMAIN/半导体|语义邻域 | C2 | 3 | 简单 |
| 36 | FC_DL_FilmSheetResistanceCalc | DL_MathData | FC_DL | 方阻Rs=ρ/t | VERT-DOMAIN/半导体|语义邻域 | C2 | 3 | 简单 |
| 37 | FC_DL_DepositionUniformityCalc | DL_Algo | FC_DL | 沉积均匀性(极差/均值) | VERT-DOMAIN/半导体|语义邻域 | C2 | 3 | 简单 |
| 38 | FC_DL_PlasmaPowerDensityCalc | DL_MathData | FC_DL | 等离子功率密度W/cm² | VERT-DOMAIN/半导体|语义邻域 | C2 | 3 | 简单 |
| 39 | FC_DL_VacuumPumpdownTimeCalc | DL_Algo | FC_DL | 抽真空时间(指数近似) | VERT-DOMAIN/半导体|语义邻域 | C2 | 3 | 简单 |
| 40 | FC_DL_WaferThermalBudgetCalc | DL_Algo | FC_DL | 晶圆热预算(Dt) | VERT-DOMAIN/半导体|语义邻域 | C2 | 3 | 简单 |

## 族划分（简单件族模板批量派生）
- F1: 9 件 → FC_DL_GearModuleFromCpCalc, FC_DL_GearAddendumCircleCalc, FC_DL_GearRootCircleCalc, FC_DL_GearBaseCircleCalc, FC_DL_GearSpanMeasurementCalc, FC_DL_GearToothThicknessCalc, FC_DL_GearBacklashAllowCalc, FC_DL_GearContactRatioCalc, FC_DL_GearUndercutLimitCalc
- F2: 9 件 → FC_DL_HoneCrosshatchAngleCalc, FC_DL_HoneStonePressureCalc, FC_DL_GrindWheelPeripheralSpeedCalc, FC_DL_GrindSpecificEnergyCalc, FC_DL_BoreRoundnessCalc, FC_DL_BoreCylindricityCalc, FC_DL_PolishPadPressureCalc, FC_DL_DeburrBrushSpeedCalc, FC_DL_SurfaceRoughnessRzFromRaCalc
- F3: 9 件 → FC_DL_ElectrolyzerH2RateCalc, FC_DL_ElectrolyzerCellVoltageCalc, FC_DL_ElectrolyzerEfficiencyHHVCalc, FC_DL_ElectrolyzerKohConcCalc, FC_DL_FuelCellStoichAirCalc, FC_DL_FuelCellWaterBalanceCalc, FC_DL_H2PurgeIntervalCalc, FC_DL_H2LeakRateCalc, FC_DL_ElectrolyzerStackThermalCalc
- F4: 9 件 → FC_DL_SputterDepositionRateCalc, FC_DL_SputterTargetUtilCalc, FC_DL_EpitaxyGrowthRateCalc, FC_DL_CvdFilmStressCalc, FC_DL_FilmSheetResistanceCalc, FC_DL_DepositionUniformityCalc, FC_DL_PlasmaPowerDensityCalc, FC_DL_VacuumPumpdownTimeCalc, FC_DL_WaferThermalBudgetCalc
- C1: 1 件 → FB_DL_GearHobAxialShiftSeq
- C2: 1 件 → FB_DL_HoneHeadExpansionSeq
- C3: 1 件 → FB_DL_ElectrolyzerStackPurgeSeq
- C4: 1 件 → FB_DL_SputterTargetBurnInSeq

## 语义三查留痕
- 名称查：40/40 与在册 1764 及磁盘 1764 零命中（脚本断言）
- 签名查：族内统一 fc 型（REAL/LREAL 混合入参 → 单 REAL 出 + 双输出诊断），族间初值域不同
- 语义查：四族均属「垂直工艺公式族」，前 6 轮实测该域开源命中 0，库内无同式换名件
- 驳回：计划首版 44 名，驳回 4 名（FC_DL_FilmThicknessFromRoughnessCalc 语义含混 / FC_DL_LapPadWearCalc 与在册 PolishPad 邻件过近 / FB_DL_BevelGearGenSeq 与 GearHob 同构 / FC_DL_WaferBowCalc 与在册 WaferMapping 邻件过近）