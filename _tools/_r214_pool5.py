# -*- coding: utf-8 -*-
"""R214 pool5：班3 补料（C 路径工艺/设备 52 候选）。"""
PR, DV, CT, CM, DG, MO, EL, AL, MD, BA = ("DL_Process", "DL_Device", "DL_Control", "DL_Comm",
                                          "DL_Diag", "DL_Motion", "DL_Electric", "DL_Algo",
                                          "DL_MathData", "DL_Base")
RAW = [
    # 玻璃陶瓷 6
    ("PR_GlassAnnealingLehrLoad", PR, ["退火窑", "装载率", "玻璃"]),
    ("PR_CeramicKilnFiringCurve", PR, ["陶瓷窑", "烧成曲线", "陶瓷"]),
    ("PR_GlazeSlipDensityControl", PR, ["釉浆", "密度控制", "陶瓷"]),
    ("PR_FloatGlassThicknessTolerance", PR, ["浮法玻璃", "厚度公差", "玻璃"]),
    ("DV_GlassMoldCoolingRate", DV, ["玻璃模具", "冷却速率", "玻璃"]),
    ("DV_CeramicPressCycleTime", DV, ["压机", "压制节拍", "陶瓷"]),
    # 水泥 5
    ("PR_RawMillThroughput", PR, ["生料磨", "台时产量", "水泥"]),
    ("PR_CementMillSeparatorEff", PR, ["水泥磨", "选粉效率", "水泥"]),
    ("PR_KilnSpecificHeatConsumption", PR, ["回转窑", "单位热耗", "水泥"]),
    ("PR_ClinkerCoolerRecovery", PR, ["篦冷机", "热回收率", "水泥"]),
    ("DV_CementPackingRate", DV, ["包装机", "包装能力", "水泥"]),
    # 冶金 6
    ("PR_SinterMachineUtilization", PR, ["烧结机", "利用系数", "冶金"]),
    ("PR_BlastFurnaceCokeRate", PR, ["高炉", "焦比", "冶金"]),
    ("PR_SteelLadleTemperatureLoss", PR, ["钢包", "温降", "冶金"]),
    ("PR_ContinuousCasterSpeedLimit", PR, ["连铸", "拉速上限", "冶金"]),
    ("DV_LadleTurretCycle", DV, ["钢包回转台", "周转周期", "冶金"]),
    ("PR_PicklingAcidConsumption", PR, ["酸洗", "酸耗", "冶金"]),
    # 化工 5
    ("PR_ReactorConversionYield", PR, ["反应器", "转化收率", "化工"]),
    ("PR_DryerMoistureRemovalDuty", PR, ["干燥器", "除湿负荷", "化工"]),
    ("PR_AbsorberStageEfficiency", PR, ["吸收塔", "级效率", "化工"]),
    ("PR_ExtractionSolventRatio", PR, ["萃取", "溶剂比", "化工"]),
    ("DV_ReactorAgitatorTorque", DV, ["反应釜", "搅拌扭矩", "化工"]),
    # 造纸 4
    ("PR_PulpDigesterKappaNumber", PR, ["蒸煮", "卡伯值", "造纸"]),
    ("PR_BleachChemicalCharge", PR, ["漂白", "化学品用量", "造纸"]),
    ("PR_PaperMachineSteamRate", PR, ["纸机", "吨纸汽耗", "造纸"]),
    ("DV_ReelDensityProfile", DV, ["卷取", "紧度分布", "造纸"]),
    # 食品饮料 4
    ("PR_PasteurizationHoldTime", PR, ["巴氏杀菌", "保持时间", "食品"]),
    ("PR_BeverageCarbonationLevel", PR, ["饮料", "含气量", "食品"]),
    ("PR_BakingOvenZoneBalance", PR, ["烤炉", "分区热平衡", "食品"]),
    ("DV_FillerNozzleWear", DV, ["灌装阀", "磨损量", "食品"]),
    # 制药 3
    ("PR_FluidBedDryingTime", PR, ["流化床", "干燥时间", "制药"]),
    ("PR_GranulationBinderRatio", PR, ["制粒", "黏合剂比例", "制药"]),
    ("DV_AutoClaveCycleTime", DV, ["灭菌柜", "灭菌周期", "制药"]),
    # 纺织 3
    ("PR_DyeBathExhaustion", PR, ["染浴", "上染率", "纺织"]),
    ("PR_StenterHeatRecovery", PR, ["定型机", "热回收率", "纺织"]),
    ("DV_LoomWeftDensity", DV, ["织机", "纬密", "纺织"]),
    # 矿山 3
    ("PR_CrusherReductionRatio", PR, ["破碎机", "破碎比", "矿山"]),
    ("PR_BallMillCirculatingLoad", PR, ["球磨机", "循环负荷", "矿山"]),
    ("DV_ConveyorBeltCapacity", DV, ["带式输送机", "输送能力", "矿山"]),
    # 电力 4
    ("PR_BoilerEfficiencyLoss", PR, ["锅炉", "效率损失", "电力"]),
    ("PR_TurbineHeatRate", PR, ["汽轮机", "热耗率", "电力"]),
    ("PR_CondenserVacuumMargin", PR, ["凝汽器", "真空裕度", "电力"]),
    ("DV_CoalMillCapacity", DV, ["磨煤机", "出力", "电力"]),
    # 水务 2
    ("PR_ClarifierSurfaceLoading", PR, ["沉淀池", "表面负荷", "水务"]),
    ("PR_FilterBackwashRate", PR, ["滤池", "反冲洗强度", "水务"]),
    # 楼宇 2
    ("PR_AhuCoolingCoilLoad", PR, ["空调箱", "表冷负荷", "楼宇"]),
    ("PR_VavBoxAirflowCheck", PR, ["变风量末端", "风量校核", "楼宇"]),
    # 机械 4
    ("DV_GearModuleStrength", DV, ["齿轮", "模数强度", "机械"]),
    ("DV_ShaftCriticalSpeed", DV, ["轴系", "临界转速", "机械"]),
    ("DV_CouplingTorqueMargin", DV, ["联轴器", "扭矩裕度", "机械"]),
    ("DV_BeltConveyorPower", DV, ["带式机", "驱动功率", "机械"]),
    # 包装 2
    ("DV_CartonCompressionStrength", DV, ["纸箱", "抗压强度", "包装"]),
    ("PR_ShrinkFilmTension", PR, ["收缩膜", "张力控制", "包装"]),
    # 通用热工 4
    ("PR_HeatRecoveryEffectiveness", PR, ["热回收", "有效度", "热工"]),
    ("PR_InsulationThicknessOptimum", PR, ["保温", "经济厚度", "热工"]),
    ("DV_MotorEfficiencyClass", DV, ["电机", "效率等级", "机械"]),
    ("PR_SteamTrapDischargeLoss", PR, ["疏水阀", "漏汽损失", "热工"]),
    # 补 6（凑 C 路径占比）
    ("PR_LehrCoolingZoneGradient", PR, ["退火窑", "冷却带梯度", "玻璃"]),
    ("DV_KilnTyreClearance", DV, ["回转窑", "轮带间隙", "水泥"]),
    ("PR_EvaporatorSteamEconomy", PR, ["蒸发器", "蒸汽经济性", "化工"]),
    ("DV_PressFilterCycleTime", DV, ["压滤机", "过滤周期", "化工"]),
    ("PR_DigesterBlowYield", PR, ["蒸煮锅", "放锅得率", "造纸"]),
    ("DV_SlitterKnifeLife", DV, ["分切刀", "刀具寿命", "造纸"]),
]
SPECS = [dict(n=n, cat=c, tags=t) for n, c, t in RAW]
TAGS = {n: t for n, c, t in RAW}
