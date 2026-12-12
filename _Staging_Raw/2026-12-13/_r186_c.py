# -*- coding: utf-8 -*-
"""R186 班1 C 段：虚拟场景 14 件（行业域轮转，落 B7/B6）。
每件=具体设备+工况+可复算公式；验收向量由 _r180_lib.emit 的 py 侧独立回代生成。
"""
ITEMS = [
    ('c12', 'FC_DL_BuriedPipeSoilThermalResistCalc', 'DL_Process', 'FC',
     '地源热泵竖直埋管，土壤导热系数对应热阻率 1.2 K·m/W，埋深 1.5 m，管外径 32 mm，按 McAdams 式求单位管长土壤热阻。',
     ['地源热泵', '埋地管', '土壤热阻'], {'rRho': 1.2, 'rLen': 1.5, 'rDia': 0.032}),

    ('c29', 'FC_DL_DuplexPistonPumpFlowCalc', 'DL_Process', 'FC',
     '双缸双作用活塞泵，每缸每冲程排量 0.85 L，转速 120 r/min，容积效率 0.92，求理论排量（m3/h）。',
     ['泵站', '往复泵', '排量'], {'rV': 0.85, 'rN': 120.0, 'rEv': 0.92}),

    ('c22', 'FC_DL_FermenterCoolRateConstantCalc', 'DL_Process', 'FC',
     '发酵罐降温段，起始活菌浓度 1.0，2.5 h 后降至 0.35，按一级衰减求冷却速率常数（1/h）。',
     ['发酵', '降温', '速率常数'], {'rC1': 1.0, 'rC2': 0.35, 'rDt': 9000.0}),

    ('c23', 'FC_DL_AirjetLoomWeaveOutputCalc', 'DL_Process', 'FC',
     '喷气织机，主轴转速 700 r/min，纬密 30 根/cm，织造效率 0.85，求台时产量（m/h）。',
     ['纺织', '织造', '台时产量'], {'rRpm': 700.0, 'rWeft': 30.0, 'rEff': 0.85}),

    ('c33', 'FC_DL_ClosedTankDpLevelCalc', 'DL_Process', 'FC',
     '密闭储罐差压液位计，变送器读数 45.2 kPa，介质密度 920 kg/m3，安装零点偏移 -0.35 m，求实际液位高度（m）。',
     ['化工', '储罐', '差压液位'], {'rDp': 45.2, 'rRho': 920.0, 'rOffset': -0.35}),

    ('f04', 'FC_DL_ApronFeederCapacityCalc', 'DL_Process', 'FC',
     '重板给料机，槽宽有效面积 1.2 m2，链板速度 0.08 m/s，物料松散密度 1.6 t/m3，装满系数 0.75，求给料能力（t/h）。',
     ['矿山', '给料机', '产能'], {'rArea': 1.2, 'rVel': 0.08, 'rBulk': 1.6, 'rFill': 0.75}),

    ('c35', 'FC_DL_Pt100CvdTempInverseCalc', 'DL_Device', 'FC',
     'Pt100 铂电阻，0 ℃ 阻值 100.0 ohm，实测阻值 119.4 ohm，Callendar-Van Dusen 系数 A=3.9083e-3、B=-5.775e-7，求被测温度（℃）。',
     ['仪表', '铂电阻', '温度换算'], {'rR0': 100.0, 'rR': 119.4, 'rA': 0.0039083, 'rB': -0.0000005775}),

    ('f18', 'FC_DL_CstrResidenceTimeCalc', 'DL_Process', 'FC',
     '连续搅拌釜反应器，有效容积 12 m3，进料流量 4.5 m3/h，求平均停留时间（h）并判是否超 240 h 上限。',
     ['化工', '反应器', '停留时间'], {'rVol': 12.0, 'rQ': 4.5}),

    ('f01', 'FC_DL_ThermalOilHeaterDutyCalc', 'DL_Process', 'FC',
     '导热油加热器，导热油循环量 18000 kg/h，比热 3.6 kJ/(kg·K)，进出口温差 30 ℃，求换热功率（kW）。',
     ['化工', '导热油', '换热'], {'rFlow': 18000.0, 'rCp': 3.6, 'rTin': 160.0, 'rTout': 190.0}),

    ('f07', 'FC_DL_MineFilterAreaSizingCalc', 'DL_Process', 'FC',
     '矿山破碎筛分除尘系统，处理风量 300 m3/min，过滤风速 1.2 m/min，安全系数 1.15，求所需滤袋总面积（m2）。',
     ['矿山', '除尘', '滤袋'], {'rQ': 300.0, 'rVs': 1.2, 'rSafe': 1.15}),

    ('f05', 'FC_DL_DdgsDryerEvapWaterCalc', 'DL_Process', 'FC',
     '酒精糟 DDGS 干燥机，湿糟进料 8000 kg/h，进料含水率 65 %，出料含水率 12 %，求蒸发水量（kg/h）。',
     ['饲料', '干燥', '蒸发量'], {'rFeed': 8000.0, 'rW1': 65.0, 'rW2': 12.0}),

    ('h01', 'FC_DL_PumpNpshaMarginCalc', 'DL_Process', 'FC',
     '循环水泵吸入侧，吸水池绝对压力 101.3 kPa，水温对应汽化压力 3.2 kPa，静吸入高度 3.5 m，吸入管路损失 1.2 m，求有效汽蚀余量（m）。',
     ['泵站', '汽蚀', '余量'], {'rPabs': 101.3, 'rPv': 3.2, 'rHs': 3.5, 'rHf': 1.2}),

    ('i05', 'FC_DL_ReactiveCompensationKvarCalc', 'DL_Process', 'FC',
     '10 kV 配电所无功补偿，有功负荷 1200 kW，补偿前功率因数 0.78，目标功率因数 0.95，求所需补偿容量（kvar）。',
     ['配电', '无功补偿', '功率因数'], {'rP': 1200.0, 'rCos1': 0.78, 'rCos2': 0.95}),

    ('c04', 'FC_DL_CompressorPolytropicEffCalc', 'DL_Process', 'FC',
     '工艺空气压缩机，空气绝热指数 1.4，实测多变指数 1.55，求多变效率（%）用于机组性能验收。',
     ['压缩机', '多变效率', '性能'], {'rK': 1.4, 'rNpol': 1.55}),
]
