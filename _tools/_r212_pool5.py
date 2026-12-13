# -*- coding: utf-8 -*-
"""R212 题名探针池 5：能源与公用工程侧长尾补料（末段补足班次件数）。"""
PR, DV, CT, CM, DG, MO, EL, AL, MD, BA = ("DL_Process", "DL_Device", "DL_Control", "DL_Comm",
                                          "DL_Diag", "DL_Motion", "DL_Electric", "DL_Algo",
                                          "DL_MathData", "DL_Base")
RAW = [
    ("FC_DL_SteamHeaderBalance", PR, ["蒸汽母管", "平衡率", "计量"]),
    ("FC_DL_CondensateReturnPct", PR, ["凝结水", "回收率", "疏水"]),
    ("FC_DL_BlowdownHeatLoss", PR, ["排污", "热损失", "锅炉"]),
    ("FC_DL_TrapSteamLoss", PR, ["疏水阀", "漏汽", "损失"]),
    ("FC_DL_InsulationSurfaceLoss", PR, ["保温", "散热损失", "表面温度"]),
    ("FC_DL_ExcessAirRatio", PR, ["过量空气系数", "烟气", "含氧量"]),
    ("FC_DL_FlueGasDewPoint", PR, ["烟气", "露点", "低温腐蚀"]),
    ("FC_DL_CombustionEfficiency", PR, ["燃烧效率", "排烟", "热损"]),
    ("FC_DL_HeatRecoveryPct", PR, ["余热回收", "回收率", "换热"]),
    ("FC_DL_ChillerCopCalc", PR, ["冷水机组", "COP", "能效"]),
    ("FC_DL_CoolingTowerApproach", PR, ["冷却塔", "逼近度", "湿球"]),
    ("FC_DL_AirReceiverCapacity", PR, ["储气罐", "容量", "缓冲"]),
    ("FC_DL_CompressedAirLeakCost", PR, ["压缩空气", "泄漏", "成本"]),
    ("FC_DL_CompressedAirDewPoint", PR, ["压缩空气", "露点", "干燥"]),
    ("FC_DL_PumpNpshMargin", PR, ["泵", "汽蚀余量", "裕度"]),
    ("FC_DL_FanStaticPressure", PR, ["风机", "静压", "余量"]),
    ("FC_DL_ValveAuthorityRatio", CT, ["调节阀", "权度", "压降比"]),
    ("FC_DL_OrificeRangeability", DV, ["量程比", "差压", "可测下限"]),
    ("FC_DL_TankTurnoverRate", PR, ["储罐", "周转率", "停留"]),
    ("FC_DL_MixingTankResidenceTime", PR, ["混合罐", "停留时间", "搅拌"]),
    ("FC_DL_ReactorHeatRemovalMargin", PR, ["反应器", "移热", "裕度"]),
    ("FC_DL_DryerMoistureRemoval", PR, ["干燥器", "除湿量", "热耗"]),
    ("FC_DL_ScreenPressureDrop", PR, ["筛网", "压降", "堵塞"]),
    ("FC_DL_CentrifugeGForce", PR, ["离心机", "分离因数", "转速"]),
    ("FC_DL_FilterFluxRate", PR, ["过滤", "通量", "滤饼"]),
    ("FC_DL_SludgeAgeDays", PR, ["污泥龄", "回流", "生化"]),
    ("FC_DL_AerationDemandKw", PR, ["曝气", "需氧", "功率"]),
    ("FC_DL_StackDraftMargin", PR, ["烟囱", "抽力", "余量"]),
]
SPECS = [dict(n=n, cat=c, tags=t) for n, c, t in RAW]
TAGS = {n: t for n, c, t in RAW}
