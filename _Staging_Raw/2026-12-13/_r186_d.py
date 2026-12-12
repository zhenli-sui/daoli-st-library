# -*- coding: utf-8 -*-
"""R186 班1 D 段：AUTHOR 主创 6 件（控制/诊断/功能安全/能效原语，origin=original-author）。
"""
ITEMS = [
    ('d04', 'FC_DL_AlarmSeverityEscalCalc', 'DL_Diag', 'FC',
     '报警管理站，首报严重度 2 级，响应时限 0.8 min（<1 min 触发升级），同因重复 2 次（降级门槛 ≥3 次，本例未触发），求调整后报警严重度级别。',
     ['报警', '严重度', 'ISA18.2'], {'rSeverity': 2.0, 'rRespMin': 0.8, 'rRepeat': 2.0}),

    ('g07', 'FC_DL_ValveBacklashRatioCalc', 'DL_Algo', 'FC',
     '调节阀检修，启动死区 1.8 %FS，运行回差 0.6 %FS，全行程量程 100 %，求回差占量程百分比（%），用于判阀芯磨损。',
     ['调节阀', '回差', '检修'], {'rBreakaway': 1.8, 'rRunning': 0.6, 'rSpan': 100.0}),

    ('i12', 'FC_DL_LocalResistanceLossCalc', 'DL_Algo', 'FC',
     '除尘风管弯头处，局部阻力系数 K=1.5，空气密度 1.2 kg/m3，管内风速 14 m/s，求局部阻力损失（Pa）。',
     ['通风', '风管', '阻力'], {'rRho': 1.2, 'rVel': 14.0, 'rK': 1.5}),

    ('h12', 'FC_DL_GearboxOutputPowerCalc', 'DL_Algo', 'FC',
     '轧机主传动减速机，输入转矩 42 kN·m（42000 N·m），输出转速 35 r/min，传动效率 0.96，求输出功率（kW）。',
     ['传动', '减速机', '功率'], {'rTorque': 42000.0, 'rRpm': 35.0, 'rEff': 0.96}),

    ('h05', 'FC_DL_BufferTankHeatPowerCalc', 'DL_Process', 'FC',
     '供热系统蓄热水箱 80 m3，水温由 55 ℃ 升至 67 ℃，蓄热时长 4 h，水密度 1000 kg/m3、比热 4.18 kJ/(kg·K)，求平均蓄热功率（kW）。',
     ['供热', '蓄热', '水箱'], {'rVolM3': 80.0, 'rRho': 1000.0, 'rCp': 4.18, 'rDt': 12.0, 'rHours': 4.0}),

    ('i08', 'FC_DL_AirCompressorUnloadRatioCalc', 'DL_Process', 'FC',
     '空压站加卸载控制，单周期加载 420 s、卸载 180 s，求卸载时间占比（%），用于评估储气罐容量是否偏小。',
     ['空压', '加卸载', '占空比'], {'rLoadSec': 420.0, 'rUnloadSec': 180.0, 'rQrated': 24.5}),
]
