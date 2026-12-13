# -*- coding: utf-8 -*-
PR, DV = "DL_Process", "DL_Device"
RAW = [
    ("FC_DL_SprayDryerOutletTemp", PR, ["喷雾干燥", "出口温度", "粘壁"]),
    ("FC_DL_FluidBedGranulatorAir", PR, ["流化床制粒", "风量", "流化"]),
    ("FC_DL_BucketChainTension", DV, ["斗链", "张紧", "伸长"]),
    ("FC_DL_TubeBundleVibration", DV, ["管束", "振动", "跨距"]),
    ("FC_DL_BoilerSlaggingIndex", PR, ["结渣", "指数", "灰熔点"]),
    ("FC_DL_FurnaceDraftBalance", PR, ["炉膛", "风压", "平衡"]),
    ("FC_DL_SiloAirPadPressure", DV, ["气力卸料", "气压", "流化"]),
    ("FC_DL_SteamHeaderDrainLoss", PR, ["母管", "疏水", "损失"]),
    ("FC_DL_GasTurbineHeatRate", PR, ["燃机", "热耗率", "效率"]),
    ("FC_DL_CompressedAirLeakCost", PR, ["压缩空气", "泄漏", "成本"]),
]
SPECS = [dict(n=n, cat=c, tags=t) for n, c, t in RAW]
TAGS = {n: t for n, c, t in RAW}
