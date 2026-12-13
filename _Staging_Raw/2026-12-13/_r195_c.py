# -*- coding: utf-8 -*-
"""R195 C 路径批（虚拟场景生成 14 件）。族见 _r195_fam.py。"""
import _r195_fam  # noqa: F401  注册族

ITEMS = [
    ("c01", "FC_DL_SteamEjectorEntrainRatio", "DL_Process", "FC",
     "蒸汽喷射器（热力压缩器）引射系数：以工作蒸汽喷嘴焓降与压缩段焓升之比开方乘效率，给出 kg 吸入/kg 工作与吸入质量份额，用于蒸发器乏汽回收与真空系统抽气量核算。",
     ["蒸汽喷射器", "引射系数", "真空", "热力压缩", "乏汽回收"],
     dict(rHm1=2750.0, rHm2=2400.0, rHd=2620.0, rHs=2500.0, rEta=0.85)),

    ("c02", "FC_DL_MolecularSieveRegenHeatTime", "DL_Process", "FC",
     "吸附式干燥器分子筛床再生加热时间：床层显热加脱附潜热除以再生气加热功率与热效率，用于切换周期与再生气耗量排程。",
     ["分子筛", "再生", "加热时间", "吸附", "露点"],
     dict(rMzeo=800.0, rCpz=0.92, rT0=30.0, rTreg=280.0, rMads=45.0,
          rHdes=2800.0, rP=60.0, rEta=0.9)),

    ("c03", "FC_DL_RotaryKilnFillDegree", "DL_Process", "FC",
     "回转窑物料填充率与窑内滞留料量：体积流除以截面积与轴向料速之积给出填充率，填充率乘窑容积与堆积密度给出窑内存料量，用于窑况稳定与停机保温判断。",
     ["回转窑", "填充率", "物料存量", "截面负荷", "窑况"],
     dict(rQm=180.0, rRho=1.35, rD=3.6, rVax=2.4, rL=60.0)),

    ("c04", "FC_DL_ColdStoreDefrostInterval", "DL_Process", "FC",
     "冷库冷风机除霜周期：由送风量与进出风含湿量差算析湿率，再按允许霜层厚度与霜层密度反解达到限厚所需时间。",
     ["冷库", "蒸发器", "除霜周期", "霜层", "析湿"],
     dict(rQair=8000.0, rRhog=1.2, rDin=8.0, rDout=6.2, rAev=45.0,
          rRhof=400.0, rDmax=3.0)),

    ("c05", "FC_DL_CycloneCutDiameter", "DL_Process", "FC",
     "旋风除尘器分割粒径：按 Lapple 式由气体黏度、进气口宽度、旋流圈数、进气速度与固气密度差求 d50，用于选型与分级效率预估。",
     ["旋风除尘", "分割粒径", "分离效率", "含尘气流", "选型"],
     dict(rMu=1.8e-5, rB=0.1, rN=5.0, rVin=18.0, rRhop=2500.0, rRhog=1.2)),

    ("c06", "FC_DL_PumpVfdStaticHeadShare", "DL_Process", "FC",
     "循环水泵变频调速的静扬程占比与节能上限：按相似定律扬程随转速平方、功率随转速立方，由静扬程占比给出可降最低转速比与最低转速下轴功率降幅。",
     ["水泵", "变频调速", "静扬程占比", "相似定律", "节能量"],
     dict(rH0=50.0, rHst=20.0)),

    ("c07", "FC_DL_BoilerStackLossQ2", "DL_Process", "FC",
     "锅炉排烟热损失（反平衡 q2）：单位燃料烟气容积乘烟气平均比热与排烟冷风温差得排烟显热，再除以燃料低位热值折成百分比。",
     ["锅炉", "排烟热损失", "反平衡", "热效率", "排烟温度"],
     dict(rVfg=11.5, rCpg=1.38, rTg=150.0, rTa=20.0, rQnet=45000.0)),

    ("c08", "FC_DL_FlashFurnaceMatteGrade", "DL_Process", "FC",
     "铜闪速熔炼冰铜品位：按铜全部入冰铜、铁按分配比入冰铜，用 Cu2S 与 FeS 化学计量折算冰铜质量并求铜的质量分数，用于配料与富氧浓度调整。",
     ["铜冶炼", "闪速熔炼", "冰铜品位", "硫氧平衡", "配料"],
     dict(rMass=100.0, rCuPct=28.0, rFePct=26.0, rFtoM=0.35)),

    ("c09", "FC_DL_BucketElevatorShaftPower", "DL_Process", "FC",
     "斗式提升机轴功率与单位电耗：提升功按输送量乘提升高度除传动效率，加空载运行功率，再折算每吨电耗，用于驱动选型与电耗对标。",
     ["斗式提升机", "轴功率", "提升高度", "单位电耗", "输送"],
     dict(rQm=120.0, rH=35.0, rEta=0.85, rP0=6.0)),

    ("c10", "FC_DL_CoolingTowerDriftLoss", "DL_Process", "FC",
     "冷却塔蒸发、风吹与排污损失及总补水：蒸发按汽化潜热折算、风吹按飘滴率、排污按盐平衡维持浓缩倍数，三项相加得补水量。",
     ["冷却塔", "风吹损失", "飘滴", "补水率", "浓缩倍数"],
     dict(rQ=1000.0, rDt=10.0, rDrift=0.1, rCoC=4.0)),

    ("c11", "FC_DL_EspSpecificCollectArea", "DL_Process", "FC",
     "电除尘器比集尘面积：由 Deutsch 式反解 -ln(穿透率)/驱进速度得比集尘面积，乘烟气体积流量得所需集尘面积，用于电场数与极板面积校核。",
     ["电除尘器", "比集尘面积", "Deutsch", "驱进速度", "除尘效率"],
     dict(rEta=99.5, rW=0.08, rQ=300000.0)),

    ("c12", "FC_DL_GasHolderSealOilRate", "DL_Process", "FC",
     "稀油密封煤气柜密封油消耗：按柜位行程长度乘侧板周长与挂壁油膜厚度算每行程带走量，乘日升降次数并叠加静置渗漏，折成小时与日消耗。",
     ["煤气柜", "密封油", "稀油密封", "柜位", "消耗量"],
     dict(rDh=30.0, rPerim=200.0, rFilm=3.0, rCycles=4.0, rLeak=2.0)),

    ("c13", "FC_DL_SlurryPumpSettlingVelocity", "DL_Process", "FC",
     "浆体输送管道不淤临界流速：按 Durand 式由管径与固液相对密度差求临界流速，再按满管折算最小输送流量，用于浆液泵最低频率与防沉积设定。",
     ["浆液泵", "临界流速", "固液两相", "管道沉积", "Durand"],
     dict(rFl=1.2, rD=0.2, rS=2.65)),

    ("c14", "FC_DL_InductionFurnaceMeltPower", "DL_Process", "FC",
     "中频感应炉熔炼功率与单位电耗：升温显热加熔化潜热除以要求熔化时间与电热效率，得所需电源功率，并折算 kWh/t 单位电耗。",
     ["中频炉", "熔炼功率", "熔化率", "单位电耗", "铸铁"],
     dict(rMass=1000.0, rCp=0.67, rT0=25.0, rTm=1450.0, rLat=270.0,
          rTime=1.0, rEta=0.75)),
]
