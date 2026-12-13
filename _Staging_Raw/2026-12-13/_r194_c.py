# -*- coding: utf-8 -*-
"""R194 C 路径批（虚拟场景生成，14 件）。族见 _r194_fam.py（导入即注册进 FM.FAMS）。"""
import _r194_fam  # noqa: F401  注册族

ITEMS = [
    ("c01", "FC_DL_AmmoniaChillerSeparationTemp", "DL_Process", "FC",
     "由氨冷器出口温度与循环气压力算平衡氨分率，给出液氨分离率与氨净值；用于合成回路冷量分配核算。",
     ["化工", "合成氨", "氨冷器", "分离率", "氨净值"],
     dict(rTc=-10.0, rP=14.0, rY0=0.12)),

    ("c02", "FC_DL_CrackerCoilResidenceTime", "DL_Process", "FC",
     "按理想气体体积流折算乙烯裂解炉炉管停留时间，用于裂解深度与结焦倾向的工艺校核。",
     ["石化", "乙烯", "裂解炉", "停留时间", "炉管"],
     dict(rV=120.0, rP=0.35, rT=1123.0, rM=18000.0, rMw=28.0)),

    ("c03", "FC_DL_VcmInitiatorHalfLifeTemp", "DL_Process", "FC",
     "按 Arrhenius 关系把引发剂参考温度半衰期温移到实际聚合温度，用于 PVC 悬浮聚合引发剂选型。",
     ["化工", "PVC", "引发剂", "半衰期", "聚合"],
     dict(rTh=1.0, rTref=343.15, rT=333.15, rEa=120.0)),

    ("c04", "FC_DL_FreezeDrySublimationRate", "DL_Process", "FC",
     "冻干一次干燥传热控制段的冰升华速率：由搁板与产品温差、总传热系数和升华潜热算 kg/h。",
     ["冻干", "制药", "升华", "传热", "干燥"],
     dict(rA=2.0, rTsh=-10.0, rTp=-28.0, rK=30.0, rDh=2834.0)),

    ("c05", "FC_DL_DetergentRinseResidueCount", "DL_Process", "FC",
     "按逐次漂洗的指数稀释模型算达到残留限值所需漂洗次数，用于洗涤工艺水量与节拍核算。",
     ["化工", "洗涤剂", "漂洗", "稀释", "残留"],
     dict(rC0=800.0, rClim=5.0, rVb=2.5, rVr=15.0)),

    ("c06", "FC_DL_EnzymeMichaelisRate", "DL_Process", "FC",
     "含底物抑制项的米氏速率式，算酶反应器在高底物浓度下的实际反应速率，用于投料上限校核。",
     ["化工", "酶催化", "米氏", "底物抑制", "生化"],
     dict(rVmax=12.0, rKm=4.5, rKi=120.0, rS=18.0)),

    ("c07", "FC_DL_RailBrakeDistanceReaction", "DL_Process", "FC",
     "轨道车辆制动距离：空走时间内走行距离加黏着限定的制动距离，用于信号闭塞分区校核。",
     ["轨道交通", "制动", "空走", "黏着", "列车"],
     dict(rV=80.0, rTr=2.5, rMu=0.12, rGam=0.06)),

    ("c08", "FC_DL_BiomassMoistureLhvCorrection", "DL_Process", "FC",
     "把干基低位热值按下式修正到湿基：扣除水分占位并按 2.443 MJ/kg 扣汽化潜热，用于入炉燃料折标。",
     ["生物质", "含水率", "低位热值", "燃料", "热工"],
     dict(rLhvDry=18.5, rM=25.0)),

    ("c09", "FC_DL_LandfillGasGensetFuelRate", "DL_Process", "FC",
     "填埋气发电机组单位电量气耗：由甲烷体积分数、发电效率与甲烷热值折算 Nm3/kWh。",
     ["电力", "填埋气", "发电", "气耗", "机组"],
     dict(rY=55.0, rEta=38.0, rLhv=35.8)),

    ("c10", "FC_DL_UhvShuntReactorRating", "DL_Process", "FC",
     "按线路充电功率与目标补偿度算特高压并联电抗器容量 Mvar，用于无功补偿配置。",
     ["电力", "电网", "特高压", "电抗器", "补偿"],
     dict(rU=1100.0, rLen=400.0, rC=0.0135, rF=50.0, rDeg=70.0)),

    ("c11", "FC_DL_GasTurbineInletAirCooling", "DL_Process", "FC",
     "燃机进气冷却增出力：按质量流量与 1/sqrt(T) 近似算冷却后出力增量 MW。",
     ["电力", "燃机", "进气冷却", "出力", "发电"],
     dict(rP=300.0, rTref=288.15, rTair=278.15)),

    ("c12", "FC_DL_EdmDischargeEnergyRoughness", "DL_Process", "FC",
     "电火花单脉冲储能 0.5CU2、欠阻尼峰值电流与经验粗糙度 Ra 联算，用于放电参数选档。",
     ["机加工", "电火花", "放电能量", "粗糙度", "模具"],
     dict(rC=10.0, rU=120.0, rL=50.0, rK=0.35)),

    ("c13", "FC_DL_CompositeCureExothermPeak", "DL_Process", "FC",
     "复合材料固化绝热温升与峰温上界：反应热乘固化度增量除比热，用于模具控温上限设定。",
     ["化工", "复合材料", "固化", "放热", "峰温"],
     dict(rH=350.0, rDa=0.85, rCp=1.6, rT=150.0)),

    ("c14", "FC_DL_CageAquacultureDoBalance", "DL_Process", "FC",
     "网箱养殖溶氧平衡：由存箱生物量、摄食率与耗氧系数算耗氧速率，再按进出水氧差算所需换水流量。",
     ["农业", "渔业", "网箱", "溶解氧", "换水"],
     dict(rBio=50000.0, rFeed=1.5, rOx=0.6, rDin=8.0, rDout=5.0)),
]
