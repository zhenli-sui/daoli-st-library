# -*- coding: utf-8 -*-
"""R202 批次表：14 件 C（虚拟场景生成）+ 6 件 D（自研 AUTHOR）。

AUX：副输出量级断言（体量与工程带），由 _r202_verify.py 独立复算，不写进件内。
"""

ITEMS = [
    # ---------------- C 路径：divirtual 场景生成（工艺计算，DL_Process → B7） ----------------
    ("c01", "FC_DL_BagasseFiberBalance", "DL_Process", "FC（纯函数）",
     ["蔗渣纤维平衡：由甘蔗榨量与纤维分反解蔗渣产量，供压榨工段物料平衡核算",
      "判据：蔗渣产量/榨量比落在 0.20~0.35（糖厂典型得率带），越带即纤维分或损失率录入错"],
     ["食品", "制糖", "蔗渣", "纤维分"],
     dict(rCane=420.0, rFiberCane=13.5, rFiberBagasse=48.0, rFiberLoss=2.5)),

    ("c02", "FC_DL_YeastPitchingRate", "DL_Process", "FC（纯函数）",
     ["酵母接种量折算：由目标接种浓度与麦汁体积推细胞数，再折商品酵母泥质量",
      "判据：接种量/麦汁体积落在 0.15~1.20 kg/hL（艾尔与拉格工艺带），越带即浓度或泥浓度错"],
     ["发酵", "酵母", "接种量", "麦汁"],
     dict(rWortVolume=500.0, rTargetConc=10.0, rSlurryConc=4.0)),

    ("c03", "FC_DL_PsaOxygenRecovery", "DL_Process", "FC（纯函数）",
     ["变压吸附制氧回收率：产品纯氧量与原料空气含氧量之比，用于分子筛切换周期评估",
      "判据：回收率落在 45~92%（双塔 PSA 工程带），偏低即切换周期或均压时间失配"],
     ["空分", "变压吸附", "制氧", "回收率"],
     dict(rFeedFlow=1000.0, rProductFlow=180.0, rPurity=93.0)),

    ("c04", "FC_DL_H2StationStorageCapacity", "DL_Process", "FC（纯函数）",
     ["加氢站储氢瓶组可用氢量与可加注车次：按压力窗口与理想气体折算质量",
      "判据：单车加注量 4~8 kg、可用氢量 20~60 kg，越带即压力窗口或水容积录入错"],
     ["氢能", "储氢", "加氢站", "加注"],
     dict(rBankVolume=1500.0, rPStart=45.0, rPEnd=20.0, rTempK=298.0, rFillPerVehicle=5.0)),

    ("c05", "FC_DL_EsrMeltRate", "DL_Process", "FC（纯函数）",
     ["电渣重熔熔化速率：由重熔电流电压与电热效率反解电极熔化速率",
      "判据：熔速落在 150~700 kg/h（电渣锭 1~3 t 级工程带），越带即效率或熔化热设错"],
     ["冶金", "电渣", "重熔", "熔化速率"],
     dict(rCurrent=8.0, rVoltage=32.0, rEff=55.0, rMeltHeat=1350.0)),

    ("c06", "FC_DL_RhDecarbCycleTime", "DL_Process", "FC（纯函数）",
     ["RH 真空脱碳达目标碳所需时间：一阶混合模型按循环流量与钢水量反解处理时间",
      "判据：处理时间落在 5~40 min（250 t 级钢包 RH 工程带），越带即循环流量或平衡碳错"],
     ["冶金", "真空脱气", "脱碳", "钢水"],
     dict(rC0=350.0, rCt=30.0, rCeq=15.0, rVol=250.0, rCirc=120.0)),

    ("c07", "FC_DL_TurbineExtractionFlow", "DL_Process", "FC（纯函数）",
     ["汽轮机回热抽汽量：由给水焓升与抽汽放热区间做加热器热平衡反解",
      "判据：抽汽率落在 3~15% 给水量（高压加热器工程带），越带即焓值录入错"],
     ["电力", "汽轮机", "抽汽", "回热"],
     dict(rFwFlow=600.0, rHfwIn=600.0, rHfwOut=760.0, rHstm=2950.0, rHdrn=790.0)),

    ("c08", "FC_DL_ArcSuppressionCoilTuning", "DL_Process", "FC（纯函数）",
     ["消弧线圈补偿度：由中性点电感电流与系统电容电流之比判过补偿/欠补偿",
      "判据：补偿度落在 -20~+20%（规程带，过补偿 5~10% 为佳），越带即电感或电容电流错"],
     ["配电", "消弧", "补偿度", "电容电流"],
     dict(rIC=25.0, rUPhase=6.35, rFreq=50.0, rInduct=0.5)),

    ("c09", "FC_DL_GroundGridResistance", "DL_Process", "FC（纯函数）",
     ["接地网接地电阻：Schwarz 双项式（面积项+导体长度项），用于变电站接地验收核算",
      "判据：接地电阻落在 0.3~4.0 ohm（10 kV 及以下配电站带），越带即电阻率或面积错"],
     ["配电", "接地网", "接地电阻", "土壤电阻率"],
     dict(rRho=120.0, rArea=2500.0, rCondLen=800.0)),

    ("c10", "FC_DL_BoosterPumpPressureSetpoint", "DL_Process", "FC（纯函数）",
     ["二次供水加压设定压力：由最不利点需求压力+静压高差+管路损失+余量反推泵出口设定",
      "判据：设定压力落在 200~900 kPa（高层二次供水工程带），越带即高差或余量设错"],
     ["管网", "二次供水", "加压", "最不利点"],
     dict(rDemandKPa=150.0, rStaticHeight=48.0, rPipeLossKPa=35.0, rMarginKPa=20.0)),

    ("c11", "FC_DL_WaterLossIndex", "DL_Process", "FC（纯函数）",
     ["管网漏损率与 ILI 指数：产销差漏损率除以不可避免漏损率，用于分区计量考核",
      "判据：漏损率落在 5~35%、ILI 落在 0.3~2.5（行业评级带），越带即水量计量错"],
     ["管网", "漏损", "产销差", "水量"],
     dict(rSupply=1200.0, rBilled=1000.0, rUARL=18.0)),

    ("c12", "FC_DL_CmpPrestonRemovalRate", "DL_Process", "FC（纯函数）",
     ["CMP 抛光 Preston 去除速率：去除速率正比于压力与相对线速度，用于抛光配方核算",
      "判据：去除速率落在 50~600 nm/min（氧化物 CMP 工程带），越带即压力或线速度错"],
     ["半导体", "化学机械", "抛光", "去除率"],
     dict(rK=0.02, rPressure=20.0, rVelocity=1.2, rTimeMin=2.0)),

    ("c13", "FC_DL_RockWoolMeltEnergy", "DL_Process", "FC（纯函数）",
     ["岩棉熔制单位能耗：显热+潜热经炉窑热效率折算为 kWh/t 并折天然气单耗",
      "判据：单位能耗落在 600~1100 kWh/t（冲天炉/电炉熔制工程带），越带即效率或潜热错"],
     ["冶金", "岩棉", "熔化", "能耗"],
     dict(rCp=1.05, rTin=20.0, rTmelt=1450.0, rLatent=400.0, rEff=62.0)),

    ("c14", "FC_DL_CombineHarvesterLossRate", "DL_Process", "FC（纯函数）",
     ["联合收割机籽粒损失率：割台损失加脱粒清选损失占喂入量的比例，用于收获质量判级",
      "判据：总损失率 ≤3%（联合收割机作业质量标准），越带即风量或滚筒转速失配"],
     ["农业", "收割", "损失率", "谷物"],
     dict(rFeedRate=8.5, rThreshLoss=0.10, rHeaderLoss=0.06)),

    # ---------------- D 路径：自研 AUTHOR（数学/算法/诊断） ----------------
    ("d01", "FC_DL_OnlineLeastSquaresSlope", "DL_MathData", "FC（纯函数）",
     ["在线最小二乘斜率：由五个累加量（n、Σx、Σy、Σxx、Σxy）直接解正规方程",
      "判据：x 全同（分母近零）时不出斜率；截距应过样本均值点"],
     ["数学", "正规方程", "累加量", "在线统计"],
     dict(rN=10.0, rSx=45.0, rSy=120.0, rSxx=285.0, rSxy=650.0), "original-author"),

    ("d02", "FC_DL_DebounceStableTime", "DL_Algo", "FC（纯函数）",
     ["数字输入去抖稳定时间：一阶 RC 响应反解到达判定阈值所需时间，并折 10 ms 扫描数",
      "判据：阈值 90% 时稳定时间约 2.3 倍时间常数；阈值越接近 100% 时间趋于无穷"],
     ["控制", "数字量", "去抖", "滤波"],
     dict(rTauMs=120.0, rThreshPct=90.0), "original-author"),

    ("d03", "FC_DL_WatchdogHeartbeatTimeout", "DL_Diag", "FC（纯函数）",
     ["看门狗心跳超时阈值：标称周期×（允许丢帧+1）+ 抖动裕度，用于通信监视定时器整定",
      "判据：阈值应大于 2 个周期且小于 10 个周期，过小误跳、过大失监"],
     ["看门狗", "心跳", "超时", "通信"],
     dict(rPeriodMs=100.0, rMissAllowed=3.0, rJitterPct=15.0), "original-author"),

    ("d04", "FC_DL_PeakHoldDecayRate", "DL_Algo", "FC（纯函数）",
     ["峰值保持器单步衰减量与回落时间：一阶释放差分 + 指数衰减到 2% 带的时间",
      "判据：单步衰减应小于当前待释放差量；回落时间约 3.0 倍时间常数（ln20）"],
     ["控制", "信号", "峰值", "保持"],
     dict(rPeak=100.0, rNow=60.0, rTauS=2.5, rDtMs=100.0), "original-author"),

    ("d05", "FC_DL_MatrixDet3", "DL_MathData", "FC（纯函数）",
     ["3x3 行列式：对角线展开，用于坐标变换矩阵可逆性判定（|det| 近零即奇异）",
      "判据：以九元素绝对值之和作量级参照，|det|/scale < 1E-6 判奇异"],
     ["数学", "线性代数", "行列式", "矩阵"],
     dict(rA11=2.0, rA12=1.0, rA13=3.0, rA21=0.0, rA22=4.0, rA23=5.0,
          rA31=1.0, rA32=0.0, rA33=6.0), "original-author"),

    ("d06", "FC_DL_RungeKutta4Step", "DL_MathData", "FC（纯函数）",
     ["RK4 单步推进：四段斜率加权积分，动态模型仿真的积分核（斜率由外部模型算好后传入）",
      "判据：对 dy/dt=y 且 dt=0.05，两步后应与 exp(0.1)=1.105170918 同量级（误差 <1E-6）"],
     ["数学", "数值积分", "RK4", "仿真"],
     dict(rX0=1.0, rDt=0.05, rK1=2.0, rK2=2.1, rK3=2.105, rK4=2.21), "original-author"),
]

# 副输出量级断言：(名称, [(表达式, 下限, 上限, 说明), ...])
AUX = {
    "FC_DL_BagasseFiberBalance": [
        ("rFiberIn", 40.0, 80.0, "入榨纤维量 t/h"),
        ("rBagasse/rCane", 0.20, 0.35, "蔗渣得率"),
    ],
    "FC_DL_YeastPitchingRate": [
        ("rPitch/rWortVolume", 0.15, 1.20, "接种量 kg/hL"),
        ("rCells", 300.0, 800.0, "细胞数 1E12"),
    ],
    "FC_DL_PsaOxygenRecovery": [
        ("rO2Product", 100.0, 220.0, "产品纯氧量 Nm3/h"),
    ],
    "FC_DL_H2StationStorageCapacity": [
        ("rUsableKg", 20.0, 60.0, "可用氢量 kg"),
        ("rFillCount", 4.0, 12.0, "可加注车次"),
    ],
    "FC_DL_EsrMeltRate": [
        ("rPowerKW", 100.0, 800.0, "输入电功率 kW"),
    ],
    "FC_DL_RhDecarbCycleTime": [
        ("rPasses", 1.0, 6.0, "循环遍数"),
    ],
    "FC_DL_TurbineExtractionFlow": [
        ("rHeatKW", 5000.0, 40000.0, "加热热负荷 kW"),
        ("rExtract/rFwFlow", 0.03, 0.15, "抽汽率"),
        ("rExtract*1000.0/3600.0*rHstm", 30000.0, 60000.0, "抽汽焓流 kW"),
    ],
    "FC_DL_ArcSuppressionCoilTuning": [
        ("rCoilCurrent", 20.0, 60.0, "电感电流 A"),
    ],
    "FC_DL_GroundGridResistance": [
        ("rRes", 0.3, 4.0, "接地电阻 ohm"),
        ("rEquivDia", 30.0, 120.0, "等效圆直径 m"),
    ],
    "FC_DL_BoosterPumpPressureSetpoint": [
        ("rSetMPa", 0.2, 0.9, "设定压力 MPa"),
        ("rSetKPa-9.80665*rStaticHeight", 180.0, 320.0, "扣除静压后需求侧"),
    ],
    "FC_DL_WaterLossIndex": [
        ("rILI", 0.3, 2.5, "ILI 指数"),
    ],
    "FC_DL_CmpPrestonRemovalRate": [
        ("rMrr", 50.0, 600.0, "去除速率 nm/min"),
        ("rRemoved", 100.0, 1200.0, "累计去除 nm"),
    ],
    "FC_DL_RockWoolMeltEnergy": [
        ("rEnergyKWh", 600.0, 1100.0, "单位能耗 kWh/t"),
        ("rGasPerT", 50.0, 130.0, "折天然气 Nm3/t"),
    ],
    "FC_DL_CombineHarvesterLossRate": [
        ("rLossTotalPct", 0.5, 3.0, "总损失率 %"),
        ("rThreshPct", 0.1, 2.5, "脱粒损失率 %"),
    ],
    "FC_DL_OnlineLeastSquaresSlope": [
        ("rIntercept", 5.0, 7.0, "截距"),
    ],
    "FC_DL_DebounceStableTime": [
        ("rScanCount", 20.0, 40.0, "10ms 扫描数"),
        ("rStableMs/rTauMs", 2.0, 2.5, "稳定时间/时间常数比"),
    ],
    "FC_DL_WatchdogHeartbeatTimeout": [
        ("rTimeoutMs/rPeriodMs", 2.0, 10.0, "超时/周期比"),
        ("rMarginMs", 10.0, 20.0, "抖动裕度 ms"),
    ],
    "FC_DL_PeakHoldDecayRate": [
        ("rSettleS", 3.0, 12.0, "回落时间 s"),
        ("rSettleS/rTauS", 2.6, 3.3, "回落时间/时间常数比"),
    ],
    "FC_DL_MatrixDet3": [
        ("rDet", 30.0, 60.0, "行列式"),
        ("rScale", 20.0, 30.0, "元素量级"),
    ],
    "FC_DL_RungeKutta4Step": [
        ("rGain", 0.008, 0.009, "步长增益 s"),
    ],
}
