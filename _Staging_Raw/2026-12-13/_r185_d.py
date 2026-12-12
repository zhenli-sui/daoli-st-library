# -*- coding: utf-8 -*-
"""R185 班1 题源 D 段：AUTHOR 主创 6 件（控制/信号/运动/批处理），origin=original-author。
优先填 B3（控制算法）与 B2（信号处理）。
撞名撤题（R185 实测）：PidAntiWindupBack（月 FC_PidAntiWindupBackCalc）／AlarmPriorityClass
（L3 与 AlarmRootCauseClosure 撞）／BatchPhaseRemain（L1 全等），三项整题换新。
新增族 x01（无扰切换偏置）为本轮自写：ST 体与 py 闭式同构，验收向量脚本回代。
"""
import _r183_fam as _FM

_FM.FAMS['x01'] = dict(
    ins=[('rUman', 'REAL', '切换前手操输出 %'),
         ('rSp', 'REAL', '当前设定值'),
         ('rPv', 'REAL', '当前测量值'),
         ('rKp', 'REAL', '比例增益'),
         ('rKi', 'REAL', '积分增益 1/s')],
    outs=[('rIsum', 'REAL', '积分项预置值 %·s'), ('bOk', 'BOOL', '数据有效')],
    py="0.0 if (rKi<=0.0) else (rUman-rKp*(rSp-rPv))/rKi",
    body="""    rIsum := 0.0;                                 // 预置值清零
    bOk := FALSE;                                  // 默认无效
    IF (rKi <= 0.0) THEN                           // 积分增益须为正
        RETURN;                                    // 纯比例控制器不回退积分
    END_IF;
    IF (rKp <= 0.0) THEN                           // 比例增益须为正
        RETURN;                                    // 负增益不支持无扰切换
    END_IF;
    rIsum := (rUman - rKp * (rSp - rPv)) / rKi;    // 令 PI 输出等于手操值
    bOk := TRUE;                                   // 有效
    {F} := rIsum;                                  // 返回积分项预置值
""")

ITEMS = [
    ('h10', 'FC_DL_LoadCellCreepDriftCalc', 'DL_Algo', 'FC',
     '称重传感器蠕变漂移：额定输出 2.0 mV/V，加载率 80%，30 min 蠕变量 1.5%，'
     '已连续加载 45 min，求当前蠕变漂移量（%FS）。',
     ['称重', '蠕变', '漂移'], {'rRated': 2.0, 'rLoadPct': 80.0, 'rCreepPct': 1.5, 'rElapsed': 45.0}),

    ('d03', 'FC_DL_ValveDeadbandHystCalc', 'DL_Algo', 'FC',
     '调节阀定位死区与回差：设定 52.0%，实际 49.6%，死区 0.8%，回差 0.5%，'
     '上周期偏差绝对值 0.4%，求本周期应输出的有效偏差。',
     ['控制', '死区', '回差'], {'rSp': 52.0, 'rPv': 49.6, 'rDb': 0.8, 'rHys': 0.5, 'rPrevAbs': 0.4}),

    ('d05', 'FC_DL_ActuatorFollowDevCalc', 'DL_Algo', 'FC',
     '电动执行器跟随偏差监视：阀位指令 65.0%，阀位反馈 61.2%，允许偏差 3.0%，'
     '求行程偏差并判是否超差（超差置 bOk=FALSE）。',
     ['控制', '执行器', '偏差'], {'rCmd': 65.0, 'rAct': 61.2, 'rTol': 3.0}),

    ('d06', 'FC_DL_EmaFilterAlphaCalc', 'DL_MathData', 'FC',
     '一阶指数滤波系数计算：采样周期 0.2 s，滤波时间常数 1.5 s，'
     '求平滑系数 alpha（本周期新值权重）。',
     ['滤波', '一阶', '系数'], {'rDt': 0.2, 'rTau': 1.5}),

    ('i14', 'FC_DL_ServoAccelTimeCalc', 'DL_Motion', 'FC',
     '伺服轴启动时间估算：折算转动惯量 0.0062 kg·m2，目标转速 3000 r/min，'
     '平均加速转矩 6.5 N·m，负载转矩 1.2 N·m，求理论启动时间。',
     ['运动控制', '伺服', '启动'], {'rJ': 0.0062, 'rN': 3000.0, 'rTa': 6.5, 'rTl': 1.2}),

    ('x01', 'FC_DL_BumplessSwitchBiasCalc', 'DL_Algo', 'FC',
     'PID 手操切自动无扰切换：切换瞬间手操输出 62.0%，设定 80.0，测量 76.0，'
     '比例增益 2.4，积分增益 0.5 1/s，求积分项预置值使切换瞬间输出无扰。',
     ['控制', '无扰切换', '积分'], {'rUman': 62.0, 'rSp': 80.0, 'rPv': 76.0, 'rKp': 2.4, 'rKi': 0.5}),
]
