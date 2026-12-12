# -*- coding: utf-8 -*-
"""R185 班1 题源 C 段：虚拟场景 14 件（14 个行业域轮转）。
每件=具体设备+工况+可复算公式；验收向量由 _r180_lib.emit 的 py 侧独立回代生成，禁手写。
撞名撤题（R185 实测）：DieCastClampForce（月 DieCastLockingForce 撞）／CoolTowerApproach（撞
CoolingTowerApproach）／SteamValveCvSizing（L1 全等），三项整题换新，未改名蒙混。
"""
ITEMS = [
    ('c16', 'FC_DL_BallMillBallChargeCalc', 'DL_Process', 'FC',
     '选矿厂 φ3.6×11 m 溢流型球磨机，钢球充填率 34%，筒体内径 3.6 m、有效长度 11 m，'
     '装球量折算系数 4.5 t/m3，求一次装球量并判是否超 250 t 上限。',
     ['矿山', '球磨', '装球量'], {'rPhi': 0.34, 'rD': 3.6, 'rLen': 11.0}),

    ('h02', 'FC_DL_BeltConveyorTensionCalc', 'DL_Process', 'FC',
     '粮仓进仓胶带机：驱动圆周力 8600 N，改向滚筒包角 206°（3.6 rad），'
     '胶带与滚筒摩擦系数 0.35，按欧拉公式求紧边与松边张力。',
     ['粮仓', '输送', '张力'], {'rTe': 8600.0, 'rMu': 0.35, 'rWrap': 3.6}),

    ('c27', 'FC_DL_ElevatorUpsChargeTimeCalc', 'DL_Process', 'FC',
     '电梯断电平层装置超级电容组 5.0 F / 96 V，充电回路综合效率 0.88，'
     '充电电源输出 2.2 kW，求从零充至额定电压的时间。',
     ['电梯', '超级电容', '充电'], {'rC': 5.0, 'rUb': 96.0, 'rK': 0.88, 'rP': 2.2}),

    ('c21', 'FC_DL_SterilizeF0ValueCalc', 'DL_Process', 'FC',
     '灭菌柜湿热灭菌，灭菌段实测 121.4 ℃ 维持 18 min，Z 值取 10 ℃，'
     '以 121.1 ℃ 为基准求 F0 累积灭菌值并判是否达 15 min。',
     ['制药', '灭菌', 'F0'], {'rT': 121.4, 'rTime': 18.0, 'rZ': 10.0}),

    ('c34', 'FC_DL_TCoupleColdJunctionCalc', 'DL_MathData', 'FC',
     'K 型热电偶冷端补偿：实测热电势 18.6 mV，冷端（接线盒）温度 28.0 ℃，'
     '该温区平均塞贝克系数 40.6 uV/℃，求热端实际温度。',
     ['仪表', '热电偶', '冷端'], {'rEmf': 18.6, 'rTcj': 28.0, 'rSeebeck': 40.6}),

    ('h13', 'FC_DL_VfdCabinetThermalMarginCalc', 'DL_Process', 'FC',
     '变频柜散热校核：柜内变频器输入 45 kW，传动效率 0.96，柜体散热系数 0.012 kW/(m2·K)，'
     '有效散热面积 6.5 m2，允许温升 15 K，求散热裕度百分比（负值表示散热不足）。',
     ['配电', '散热', '裕度'], {'rPin': 45.0, 'rEff': 0.96, 'rKth': 0.012, 'rArea': 6.5, 'rDt': 15.0}),

    ('f45', 'FC_DL_ScreenClassEffCalc', 'DL_Process', 'FC',
     '选矿厂振动筛筛分效率：原料中细粒级含量 42%，筛上产物中细粒级 6%，'
     '筛下产物中细粒级 88%，求筛分效率。',
     ['矿山', '筛分', '效率'], {'rFeedFine': 42.0, 'rOverFine': 6.0, 'rUnderFine': 88.0}),

    ('f11', 'FC_DL_SugarEvapSteamDemandCalc', 'DL_Process', 'FC',
     '糖厂多效蒸发罐：有效热负荷 2400 kW，汁汽汽化潜热 2200 kJ/kg，'
     '冷凝水过冷修正 0.97，求加热蒸汽耗量。',
     ['食品', '蒸发', '蒸汽'], {'rQkw': 2400.0, 'rLatent': 2200.0, 'rSubcool': 0.97}),

    ('f05', 'FC_DL_JuiceEvaporatorLoadCalc', 'DL_Process', 'FC',
     '果汁三效浓缩蒸发器，进料量 12000 kg/h，进料含水率 88%，'
     '出料含水率 42%，求需蒸发的水量。',
     ['食品', '浓缩', '蒸发'], {'rFeed': 12000.0, 'rW1': 88.0, 'rW2': 42.0}),

    ('c31', 'FC_DL_OrificeDischargeCalc', 'DL_Process', 'FC',
     '泵站前池泄水孔口：孔径 150 mm，孔口流量系数 0.62，'
     '孔口中心作用水头 2.4 m，求泄流流量。',
     ['泵站', '孔口', '出流'], {'rCd': 0.62, 'rD': 150.0, 'rH': 2.4}),

    ('c30', 'FC_DL_PipeVelocityCheckCalc', 'DL_Process', 'FC',
     '换热站二次网 DN200 管道，循环流量 180 m3/h，求管内平均流速并判是否超 2.0 m/s 上限。',
     ['换热站', '管网', '流速'], {'rQv': 180.0, 'rD': 200.0}),

    ('c07', 'FC_DL_SteamPipeThermalGrowthCalc', 'DL_Process', 'FC',
     '主蒸汽管道全长 32 m，材质线膨胀系数 12e-6 /K，安装温度 20 ℃，'
     '额定工况管壁温度 285 ℃，求冷态到热态的热伸长量。',
     ['电力', '汽轮机', '热膨胀'], {'rLen': 32.0, 'rT1': 20.0, 'rT2': 285.0, 'rAlpha': 12.0}),

    ('f42', 'FC_DL_VacChamberBackfillTimeCalc', 'DL_Process', 'FC',
     '半导体镀膜真空腔容积 1.8 m3，粗抽后压力 1 mbar，回充至 600 mbar，'
     '干燥氮气充气速率 0.35 m3/min（标态），求回充时间。',
     ['半导体', '真空', '回充'], {'rVolM3': 1.8, 'rP1': 0.001, 'rP2': 0.6, 'rComp': 0.35}),

    ('f36', 'FC_DL_BallastPumpShaftPowerCalc', 'DL_Process', 'FC',
     '船舶压载泵流量 320 m3/h，扬程 28 m，泵效率 0.76，求轴功率并判是否超 75 kW 电机额定。',
     ['船舶', '压载泵', '轴功率'], {'rQ': 320.0, 'rHead': 28.0, 'rEff': 0.76}),
]
