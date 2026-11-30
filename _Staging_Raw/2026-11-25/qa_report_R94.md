# QA / DEDUP REPORT — R94（2026-11-25）

审校范围：40 件（DL_Process 20 / DL_Motion 10 / DL_Base 10），全部实读全文，行号可复核。
分级口径：BLOCK=安全侧或量纲/系数错；MAJOR=功能缺陷非安全侧；MINOR=注释/风格/信息级。

## 一、S1~S12 扫查结论（命中数 / 依据）

| 项 | 命中 | 依据 |
|---|---|---|
| S1 除零/分母下限 | 2 | 弱闸 2 处，见 m4、m5；其余 38 件分母均有显式下限（如 Pipe:L74、Sag:L67、Acid:L76-78） |
| S2 数组越界与索引域 | 0 | 3 处数组件均双边界校验：FlatWall L83-84+74、ReProductPurity L82-83+69、KilnZone L145-146+144 |
| S3 浮点等值容差 | 0 | 等值比较仅 `x=x / (x-x)=0` 的 NaN/Inf 自反判惯用法，无阈值等值比较 |
| S4 非有限值闸 | 0 | 40/40 件均逐输入列举（含数组元素 KilnZone L147、ReProductPurity L84），无漏项 |
| S5 精度与转换合法性 | 0 | 仅用 REAL_TO_UDINT / INT_TO_LREAL / LREAL_TO_INT / UDINT_TO_TIME / TIME_TO_REAL，无构造函数式转换 |
| S6 状态机 ELSE 兜底 | 0 | 4 FB 全有（HeatTrace L230、Epc L236、MixerSettler L228、Kiln L317）；FC 内 CASE 亦有（Convection L98、Offset L80、Fade L95） |
| S7 TON/R_TRIG 全周期 | 0 | 4 FB 均在段2 无条件刷新：HeatTrace L120-124、Epc L112-117、MixerSettler L128-135、Kiln L176-181 |
| S8 分号/双语注释 | 1 | m1（StripAcid L8 头注释「契化」错字 + L8-12 缩进不齐），其余 39 件全合规 |
| S9 可信标志与实值通路 | 2 | M1、M2 均在 FB_DL_WebGuideEpcSeq；其余 39 件的早退/降级路径与 xValid 一致（如 TapDensity L79-82、Fade L95-98 发布实测值同时不给 xValid） |
| S10 初值/冷启动 | 1 | m8 ReProductPurity；另 FlatWall 未配数组首拍判 9803、Kiln 未配温区偏差超带，两者属失效安全，不计缺陷 |
| S11 量纲代数值回代 | 0 | 40/40 量级合理，逐件数值见第二节 |
| S12 工艺阈值/系数 | 3 | m3、m6、m7 |

## 二、S11 代数值回代（逐件：代入 → 结果 → 量级）

- PipeInsulationLoss：150/25℃、λ=0.045、r1=54mm、r2=104mm → ln=0.655，q=35.34/0.655≈54 W/m（2πλΔT 分子 35.3）→ DN100+50mm 保温 54 W/m 属表中量级 ✓
- InsulationCriticalRadius：0.045/10×1000=4.5 mm ✓（λ/h 折 mm 正确）
- InsulationThickness：ΔT=125、q=40 W/m → 迭代 r2≈126 mm → 厚度 72 mm，代回 40.0 W/m → 与上件 54 W/m@50mm 自洽 ✓✓
- FlatWallHeatLoss：2×(0.1/0.045)=4.44…实取 Σt/λ=2.222+1/10=2.322 → q=95/2.322=40.9 W/m² ✓
- SurfaceConvection：垂直 ΔT30/L1 → 30^0.25=2.34，h=1.42×2.34=3.32 W/m²K ✓（自然对流 3~6 区间）
- TankHeatLoss：D2/H3/ΔT60 → 侧 18.85m²×2×60=2262 W＋顶 565＋底 188 → 3.02 kW ✓
- HeatTracePower：40×1.25=50 W/m×50m=2.5 kW → /220V=11.4 A ✓
- ThermalBridgeFactor：1+0.15/2=1.075 → 7.5% ✓（无量纲）
- DewPointSurfaceRisk：30℃/60%RH → γ=1.4244，Td=346.3/16.196=21.4℃ → 裕度 3.6 K → eCaution ✓（教科书值 21.4）
- WebGuideOffset：中心模式 (50+400-50)/2=200 → 偏移 0 ✓
- WebGuideCamber：L=1000、h=2 → 8000×2/1e6=0.016 mm/m；R=(125000/2)/1000=62.5 m；1000/R=0.016 两式互证 ✓
- WebTensionFromDancer：200+0.5×50=225 N /2 股=112.5 N ✓
- WebSag：0.5×9.80665×9/(8×500)=0.011 m=11 mm ✓
- WebGuideDeadband：0.2+0.8×0.5=0.6 mm ✓
- WebRewindTaper：D/D0=4 → 1+0.3×3=1.9 → 300/1.9=157.9 N ✓
- WebAccumulator：20m/(100/60)=12 s；周长 π×0.375=1.178 → 17 圈 ✓
- WebGuideRateLimit：√(2×50×0.8)=8.94 mm/s < 20 ✓
- WebSlitWidth：1500/300→5 条；1500-4×300=300 → 单边 150 ≥5 ✓
- ReExtractionFactor：D1/(1+1)=0.5→50% ✓
- ReTheoreticalStages：ln100/ln3=4.19→5 级 ✓
- ReSaponification：10/12×100=83.3% ✓
- ReOrganicLoading：100 g/L×5/5=100 g/L（体流量相消，无 1000 系数，正确）✓ 但默认超限见 m3
- RePhaseRatio：5/5=1；总 10；偏差 0% → 一致 ✓
- ReStageEfficiency：8/10=80%<90 → xEffLow ✓
- ReStripAcidDosage：20×5×1000/140=714 mol/h → ×3×36.46/1000=78.1 kg/h → /200=0.39 m³/h ✓（三条换算链各自闭环）
- ReWashRatio：ln25/ln1.3=3.219/0.2624=12.3→13 级 ✓
- ReProductPurity：(1-Σ/1e6)×100，Σ<5000 ppm 才达 99.5% ✓
- CathodeLiExcess：(1.03/1.03-1)=0% ✓
- CathodeSinterSoak：2²/(4×0.05)=20 min → 抬底 120 min；xThrough 2<2.5=FALSE ✓
- CathodeO2：0.21×101.325=21.28 kPa；21×10000=210000 ppm ✓（1%=1e4ppm）
- CathodeSaggerLoad：8×6×0.5=24 kg ≤30 ✓（998001 片上限 INT 可表）
- CathodeMillThroughput：5000×200/1e6=1 t/h；rpm=rpm_ref → 因子 1 ✓
- CathodeTapDensity：100/50=2.0 g/ml；振次相同 → 修正 0 ✓
- CathodeMoistureSpec：-20×ln(0.01)=92.1 min ≤180 ✓
- CathodeCapacityFade：(1-4.5/5)=10%；线性 0.02×500=10% 与实测互证；√500×0.4=8.9% ✓
- CathodeD50Target：30000/3000=10 μm ∈[1,30] 不钳位 ✓

**S11 结论：40/40 量级合理，本轮无 100×/1000×/基准错。**（R92 型惨案未复现；重点复核的是 Pipe/Thickness/Camber/Acid/O2 五条最易错链，全部通过，且 Pipe↔Thickness 互为交叉验证。）

## 三、缺陷清单（3 MAJOR + 8 MINOR，BLOCK 0）

| # | 文件:行 | 级 | 判定式与理由 |
|---|---|---|---|
| M1 | FB_DL_WebGuideEpcSeq L120 / L121 / L197-207 | MAJOR | 声明「EDGE_LOST 冻结保持末值以免阶跃回弹」，但 xMotionEnabled 在段3 L121 预置 FALSE 且 EDGE_LOST 分支（L197-207）无任何置位 → 使能撤掉，冻结指令不生效，实际等效停车，文档承诺的工程收益为空（S9 值通路与声明不一致，非安全侧） |
| M2 | 同上 L138-139 / L153 / L164-170 | MAJOR | xStop→IDLE 时 rLastCmd 未清零；重启扫描进入 EDGE_SEARCH 已置 xMotionEnabled=TRUE（L153），若 rAbsOff≤rFindBand 直接转 TRACKING 而 rActCmdMmS 仍为段3 预置的上次残留快照（L120 取 rLastCmd）→ 单拍输出陈指令（最大 rCorrRateMmS 5 mm/s） |
| M3 | FB_DL_ReMixerSettlerSeq L128 / L170-177 / L240 | MAJOR | 无进料许可时 L240 关阀 → 流量开关必断 → tonFeed（L128 仅看 NOT xFeedFlowOk）累计 rFeedTmoS=180 s 后判 9811 故障（L173-177），与 L169-171「无许可只驻留、告警信息级 9810」的声明矛盾，驻留不可持续 |
| m1 | FC_DL_ReStripAcidDosageCalc L8-12 | MINOR | 头注释键名「契化」写成错字（应「契约」），且 L9-12 缩进与 L8 不齐 |
| m2 | FB_DL_HeatTraceCtrlSeq L70 声明 / L112 赋值 | MINOR | xSampleOk 赋值后全件未读取（死变量）；实际只用 xSensorOk（L151）与 xParamBad |
| m3 | FC_DL_ReOrganicLoadingCalc L17-20 | MINOR | 缺省组合 100 g/L、5/5 m³h、上限 25 g/L → 开箱即 100 g/L=400% 上限、xOverLoad=TRUE；缺省不自洽（S12） |
| m4 | FC_DL_CathodeMillThroughputCalc L69 / L79 | MINOR | 域闸只判 nWheelRpm<0，转速 0 可过闸 → L79 LN(0) 域外（EXP 后虽退化为 0）；建议闸 ≥1（同族 D50Target L63 已用 >1） |
| m5 | FC_DL_PipeInsulationLossCalc L45 / L74 | MINOR | rR1 下限 1.0E-9 [mm] 形同无下限，仅靠 L82 |ln| 复检兜底；建议与半径工程域（mm 级）对齐 |
| m6 | FB_DL_CathodeKilnZoneSeq L134-138 / L255 | MINOR | 域闸未约束 rTempTolK < (rSoakSetC−rPreheatC)；tol 过大时 RAMP→SOAK 在预热终点即触发（L255 判据退化），配比闸不完整 |
| m7 | FC_DL_WebGuideOffsetCalc L18 / L29 | MINOR | 缺省 eMode=eEdge 但 rCenterRefMm=200（中心模式零点）→ 缺省调用输出 −150 mm 偏移，缺省模式与基准不自洽（中心模式缺省为 0） |
| m8 | FC_DL_ReProductPurityCalc L18 / L19 / L113 | MINOR（存疑） | afImpPpm 无初值、nImpCount 缺省 8；冷启动未配置时累加 0 → 纯度 100%、xPass=TRUE 且 xValid=TRUE，无「未配置」迹；若作放行门用建议加强制配置闸 |
| m9 | HeatTraceCtrl L108-110／Epc L104-106／MixerSettler L117-121／Kiln L168-171 | MINOR ×4（系统性） | `REAL_TO_UDINT(rTimeoutS*1000)` 四件全无上限钳位：闸只判 >0（如 HeatTrace L103-106、Epc L100-102），rTimeoutS>4.29E6 s 即超 UDINT 上限，UDINT_TO_TIME 行为未定义。**与 R93 在册规则 R748 完全同型、本轮复现 4 件** → 触「同族系统性缺陷 ≥3 件」，报总监扩面复审（全库 FB 时间换算普查） |

## 四、三道去重

**道1 名称**：registry 2001 条全量比对，40 件**零命中**（含去 FB_/FC_/DL_ 前缀规范化后）。同义邻件逐一验过：Re* 无、Cathode* 无、Web* 无、Insulation*/HeatTrace*/DewPoint*SurfaceRisk 均为新名。

**道2 签名指纹**（VAR_INPUT/VAR_OUTPUT 类型序列 sha1）：
- 与全库既有件（2001 条）：**零碰撞**（脚本比对，非人工抽看）。
- 批内碰撞 5 组，逐组判定——4 组为 `LREAL×4` 类型序列假阳性（ReOrganicLoading/CathodeMoistureSpec/WebSag/WebGuideDeadband；CathodeLiExcess/O2PartialPressure/WebGuideCamber；CathodeSinterSoak/ThermalBridgeFactor；WebAccumulatorCapacity/HeatTracePower），公式互不相同，排除。
- 1 组为**结构真同构**：`ReSaponificationRateCalc` ≡ `ReStageEfficiencyCalc`（3×LREAL in、同型 out、同为「实测量/基准量×100 + 0~100 钳位 + 信息级阈值标志」，见 L62-85 与 L61-83）。物理量不同（碱量 vs 萃取量）故不拒收，**列存疑放行**。

**道3 语义**（重点近邻）：
- 稀土族 vs DryerSolventLoadCalc / CoaterSolventBalanceCalc / CoaterArealLoadingCalc：物质流不同（稀土液相负载 vs 溶剂/面密度），**不重复**。
- 锂电族 vs SinterShrinkageCalc（收缩率）/ SinterFurnaceRampCtrl（升温曲线状态机 FBC）/ AnnealSoakTimeCalc：机理与输入不同（扩散 t=L²/4D、Li/M 比、pO2），**不重复**；CathodeSinterSoakCalc↔AnnealSoakTimeCalc 同属「保温时间反算」，机理不同（扩散解析式 vs 厚度+装炉经验式）→ 有效变体，**存疑放行**。
- 锂电族 vs CrusherThroughputCalc / BeltThroughputCalc / GranuleSizeD50Calc / PowderFillDensityCalc：口径不同，**不重复**。
- 纠偏族 vs WindingAlignEdge / EdgeTrimTraverse：FC 为开环计算、FB 为闭环时序，**不重复**；但 **FB_DL_WebGuideEpcSeq ↔ FB_DL_WindingAlignEdge（C7）** 同为边缘伺服状态机，registry 无函数描述**无法判定**差异 → **存疑放行（高）**。
- **FB_DL_CathodeKilnZoneSeq ↔ FB_DL_LehrZoneTempSeq / FB_DL_SinterFurnaceRampCtrl / FB_DL_KilnTempZoneCascade**：相序列 IDLE-PREHEAT-RAMP-SOAK-COOL-DISCHARGE-FAULT、TON 组、速率限幅基准锁存同构，**重复风险高**；新增价值仅断棒/辊道互锁 + 8 温区阵列偏差判定。按防误杀原则不拒收，**列总监复议第一顺位**。
- 保温族 vs HeatExchangerLmtd / OrificeFlowCalc：传热/流量机理不同，**不重复**。

**拒收名单：无。** 存疑放行 4 项：KilnZoneSeq(高)、WebGuideEpcSeq↔WindingAlignEdge(高)、ReSaponification↔ReStageEfficiency(中)、CathodeSinterSoak↔AnnealSoakTime(中)。

## 五、归属统计

- BLOCK 0 / MAJOR 3 / MINOR 12（含 m9 的系统性 4 处）。
- 无缺陷 PASS **30 件**；MINOR 附条件放行 8 件；MAJOR 挂账 2 件（FB_DL_WebGuideEpcSeq、FB_DL_ReMixerSettlerSeq，修后入）。
- 挂账优先级：M1>M3>M2（M1/M2 同件，一次修）。
- 同族系统性缺陷：**m9 成立**（4 件同为无上限钳位的 REAL_TO_UDINT 时间换算，与 R93 规则 R748 同型）→ 报总监触发扩面复审：全库 FB 时间量换算普查 + dl_gate.py 加机检锚点。S9 两项仍集中在同一 FB，属单件问题，不另触发扩面。
