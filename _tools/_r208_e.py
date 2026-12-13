# -*- coding: utf-8 -*-
"""R208 批 E · B7 行业应用（7 件）：烧结机/转炉石灰/磨机装球/袋除尘气布比/离心滤饼水分/冷水机能效/制氮膜回收。"""
import sys
sys.path.insert(0, r"C:\Library\_tools")
from _r208_lib import S

P = "DL_Process"
ITEMS = [
    S("FC_DL_SinterMachineUtilization", P, ["烧结机", "利用系数", "产能", "冶金"],
      "烧结机利用系数：按台时产量与有效抽风面积求单位面积产能，衡量烧结工序负荷水平|"
      "判据：1.2~1.6 t/(m²·h) 为常规；>1.8 料层过薄或负压过高，<1.0 需查漏风与配碳",
      "rTph:REAL:台时产量 t/h;rAreaM2:REAL:有效抽风面积 m²;rBedMm:REAL:料层厚度 mm",
      "rUtilTphM2:REAL:利用系数 t/(m²·h);rSpecificTph:REAL:单位面积料量 t/(m²·h·mm)",
      ["rUtilTphM2=rTph/rAreaM2",
       "rSpecificTph=rUtilTphM2*1000.0/rBedMm"],
      "rUtilTphM2",
      "rTph*(1.0/rAreaM2)",
      dict(rTph=520.0, rAreaM2=360.0, rBedMm=700.0),
      aux="单位面积料量:rTph*1000.0/(rAreaM2*rBedMm):0:10",
      pos="rTph,rAreaM2,rBedMm", g="rBedMm < 300.0:料层低于 300 mm，烧结矿强度不足"),

    S("FC_DL_ConverterLimeCharge", P, ["转炉", "石灰", "加入量", "冶金"],
      "转炉炼钢石灰加入量：按铁水硅含量所需 CaO 量与石灰有效 CaO 折算吨钢石灰消耗|"
      "判据：30~60 kg/t 常规；>70 说明铁水硅高或石灰欠烧，<25 碱度不足易回磷",
      "rHotMetalT:REAL:铁水装入量 t;rSiPct:REAL:铁水硅含量 %;rLimeCaoPct:REAL:石灰有效 CaO %;rBasicity:REAL:目标碱度",
      "rSio2Kg:REAL:生成 SiO₂ 量 kg;rLimeKg:REAL:石灰加入量 kg;rLimeKgT:REAL:吨钢石灰 kg/t",
      ["rSio2Kg=rHotMetalT*rSiPct*21.4",
       "rLimeKg=rSio2Kg*rBasicity*100.0/rLimeCaoPct",
       "rLimeKgT=rLimeKg/rHotMetalT"],
      "rLimeKgT",
      "rSiPct*21.4*rBasicity*100.0/rLimeCaoPct",
      dict(rHotMetalT=105.0, rSiPct=0.45, rLimeCaoPct=88.0, rBasicity=3.2),
      aux="SiO₂ 生成 kg:rHotMetalT*rSiPct*21.4:0:1e5",
      pos="rHotMetalT,rLimeCaoPct,rBasicity", nz="rSiPct",
      g="rLimeCaoPct > 100.0:有效 CaO 不可能超过 100%"),

    S("FC_DL_MillGrindingMediaCharge", P, ["磨机", "钢球", "装填", "矿山"],
      "磨机钢球装填率：按装球质量与磨机有效容积、堆密度求充填率，控制磨矿效率与衬板磨损|"
      "判据：35~45% 为佳；>50% 电机过载且球被包裹，<25% 研磨能力不足、产品过粗",
      "rBallT:REAL:装球质量 t;rMillVolM3:REAL:磨机有效容积 m³;rBulkTPerM3:REAL:钢球堆密度 t/m³",
      "rBallVolM3:REAL:钢球占体积 m³;rFillPct:REAL:充填率 %",
      ["rBallVolM3=rBallT/rBulkTPerM3",
       "rFillPct=rBallVolM3*100.0/rMillVolM3"],
      "rFillPct",
      "rBallT*100.0/(rBulkTPerM3*rMillVolM3)",
      dict(rBallT=85.0, rMillVolM3=110.0, rBulkTPerM3=4.8),
      aux="钢球占体积 m³:rBallT/rBulkTPerM3:0:1000",
      pos="rBallT,rMillVolM3,rBulkTPerM3", g="rFillPct > 60.0:充填率超 60%，磨机将堵球"),

    S("FC_DL_BaghouseAirClothRatio", P, ["袋除尘", "气布比", "过滤", "环保"],
      "袋式除尘器气布比：按处理风量与有效过滤面积求过滤风速，决定排放与滤袋寿命|"
      "判据：0.6~1.0 m/min 长寿命；1.0~1.5 需加强清灰；>1.8 排放超标且滤袋半年内破损",
      "rGasM3h:REAL:处理风量 m³/h;rClothM2:REAL:有效过滤面积 m²",
      "rAirClothMh:REAL:气布比 m³/(m²·h);rAirClothMmin:REAL:过滤风速 m/min",
      ["rAirClothMh=rGasM3h/rClothM2",
       "rAirClothMmin=rAirClothMh/60.0"],
      "rAirClothMmin",
      "rGasM3h/(60.0*rClothM2)",
      dict(rGasM3h=120000.0, rClothM2=2400.0),
      aux="气布比 m³/(m²·h):rGasM3h/rClothM2:0:1e4",
      pos="rGasM3h,rClothM2", g="rAirClothMmin > 2.0:过滤风速超 2 m/min，滤袋寿命不可接受"),

    S("FC_DL_CentrifugeCakeMoisture", P, ["离心机", "滤饼", "含水", "矿山"],
      "离心机滤饼含水率：按湿饼与干料质量求水分百分比，并给出脱水效率|"
      "判据：精矿滤饼 8~12% 合格；>15% 影响运输与烧结，需提高转速或延长脱水时间",
      "rWetKg:REAL:湿饼质量 kg;rDryKg:REAL:干料质量 kg",
      "rWaterKg:REAL:水分质量 kg;rMoistPct:REAL:含水率 %;rDryPct:REAL:干料收得 %",
      ["rWaterKg=rWetKg-rDryKg",
       "rMoistPct=rWaterKg*100.0/rWetKg",
       "rDryPct=rDryKg*100.0/rWetKg"],
      "rMoistPct",
      "(rWetKg-rDryKg)*100.0/rWetKg",
      dict(rWetKg=100.0, rDryKg=88.0),
      aux="水分质量 kg:rWetKg-rDryKg:0:1e5",
      pos="rWetKg,rDryKg", g="rDryKg > rWetKg:干料质量大于湿饼，取样或计量错误"),

    S("FC_DL_ChillerCopDegradation", P, ["冷水机", "能效", "衰减", "空调"],
      "冷水机 COP 衰减率：以当前能效对额定能效求保留比例，量化污垢与制冷剂损失|"
      "判据：保留 ≥90% 正常；80~90% 清洗冷凝器；<75% 须查制冷剂与压缩机效率",
      "rCopNow:REAL:当前 COP;rCopRated:REAL:额定 COP;rLoadPct:REAL:负荷率 %",
      "rCopKeepPct:REAL:能效保留 %;rCopDegradePct:REAL:衰减幅度 %;rPartLoadCop:REAL:折算部分负荷 COP",
      ["rCopKeepPct=rCopNow*100.0/rCopRated",
       "rCopDegradePct=100.0-rCopKeepPct",
       "rPartLoadCop=rCopNow*rLoadPct/100.0"],
      "rCopKeepPct",
      "100.0*rCopNow/rCopRated",
      dict(rCopNow=4.2, rCopRated=5.6, rLoadPct=70.0),
      aux="部分负荷 COP:rCopNow*rLoadPct/100.0:0:20",
      pos="rCopNow,rCopRated,rLoadPct", g="rCopNow > 12.0:COP 超 12，超出蒸汽压缩循环极限"),

    S("FC_DL_NitrogenMembraneRecovery", P, ["制氮", "膜分离", "回收率", "化工"],
      "膜法制氮回收率：按产氮流量对进气中氮气量的比值求回收率，评估膜组件性能|"
      "判据：45~65% 常规中空纤维膜；<40% 膜丝堵塞或压差不足，>70% 往往纯度不达标",
      "rN2OutNm3h:REAL:产氮流量 Nm³/h;rAirInNm3h:REAL:进气流量 Nm³/h;rN2Frac:REAL:空气中氮体积分数",
      "rN2InNm3h:REAL:进气含氮量 Nm³/h;rRecoveryPct:REAL:氮回收率 %",
      ["rN2InNm3h=rAirInNm3h*rN2Frac",
       "rRecoveryPct=rN2OutNm3h*100.0/rN2InNm3h"],
      "rRecoveryPct",
      "rN2OutNm3h*100.0/(rAirInNm3h*rN2Frac)",
      dict(rN2OutNm3h=520.0, rAirInNm3h=1000.0, rN2Frac=0.78),
      aux="进气含氮量 Nm³/h:rAirInNm3h*rN2Frac:0:1e6",
      pos="rAirInNm3h,rN2Frac", nz="rN2OutNm3h",
      g="rRecoveryPct > 100.0:产氮量超进气含氮量，计量或纯度不符"),
]
