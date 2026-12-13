# -*- coding: utf-8 -*-
PR, DV = "DL_Process", "DL_Device"
RAW = [
    ("FC_DL_CokeBreezeBlendRatio", PR, ["焦粉", "配比", "烧结"]),
    ("FC_DL_LimeKilnRingJudgement", PR, ["石灰窑", "结圈", "判据"]),
    ("FC_DL_BofLanceCoolingWater", PR, ["氧枪", "冷却水", "流量"]),
    ("FC_DL_CcmMoldOscillation", DV, ["结晶器", "振动", "负滑脱"]),
    ("FC_DL_EafTapWeight", PR, ["电炉", "出钢量", "留钢"]),
    ("FC_DL_SlabScarfingDepth", PR, ["板坯", "火焰清理", "深度"]),
    ("FC_DL_SinterBedPermeability", PR, ["烧结", "料层透气性", "负压"]),
    ("FC_DL_BlastFurnaceBurdenRatio", PR, ["高炉", "焦比", "煤比"]),
]
SPECS = [dict(n=n, cat=c, tags=t) for n, c, t in RAW]
TAGS = {n: t for n, c, t in RAW}
