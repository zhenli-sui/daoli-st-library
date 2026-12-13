# -*- coding: utf-8 -*-
"""R213 题名探针池 4：小补料，填满班 2。"""
PR, DV, CT, CM, DG, MO, EL, AL, MD, BA = ("DL_Process", "DL_Device", "DL_Control", "DL_Comm",
                                          "DL_Diag", "DL_Motion", "DL_Electric", "DL_Algo",
                                          "DL_MathData", "DL_Base")
RAW = [
    ("FC_DL_SlakerLimeDosing", PR, ["石灰乳", "消化", "投加"]),
    ("FC_DL_ScrubberPackingWetting", PR, ["填料塔", "润湿率", "喷淋"]),
    ("FC_DL_SiloDischargeRate", DV, ["料仓", "卸料", "流动"]),
    ("FC_DL_BearingGreaseInterval", DG, ["轴承", "加脂", "周期"]),
    ("FC_DL_GearOilChangeInterval", DG, ["齿轮油", "换油", "周期"]),
    ("FC_DL_PumpWearRingLeak", DV, ["泵", "口环", "泄漏"]),
    ("FC_DL_CompressorUnloadCycle", DV, ["空压机", "加卸载", "周期"]),
    ("FC_DL_ChillerCondenserFouling", DV, ["冷水机组", "冷凝器", "污垢"]),
    ("FC_DL_SteamTrapSizing", PR, ["疏水阀", "选型", "排量"]),
    ("FC_DL_BlowdownRateControl", PR, ["排污率", "炉水", "含盐"]),
    ("FC_DL_HydraulicOilTempRise", DV, ["液压油", "温升", "油箱"]),
    ("FC_DL_ScrewAirEndEfficiency", DV, ["螺杆", "比功率", "排气量"]),
]
SPECS = [dict(n=n, cat=c, tags=t) for n, c, t in RAW]
TAGS = {n: t for n, c, t in RAW}
