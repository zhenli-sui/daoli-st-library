# -*- coding: utf-8 -*-
"""R189 D 段：AUTHOR 主创 6 件（origin=original-author）。控制算法/诊断/信号处理/数据结构。
族为本轮新写；ST 体与 py 闭式同构，验收向量由 emit 的 py 侧回代。
"""
import sys
sys.path.insert(0, r"C:\Library\_tools")
import _r183_fam as FM

# ---- d18901 积分分离带判定：偏差在带内才参与积分
FM.FAMS["n01"] = dict(
    ins=[('rErr', 'REAL', '当前偏差'), ('rBand', 'REAL', '积分分离带宽度')],
    outs=[('rEffErr', 'REAL', '实际参与积分的偏差'), ('bIntegrate', 'BOOL', '本周期是否积分'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rEffErr := 0.0;                              // 积分输入清零
    bIntegrate := FALSE;                         // 默认不积分
    bOk := FALSE;                                // 默认无效
    IF rBand < 0.0 THEN                          // 带宽负值
        RETURN;                                  // 参数非法
    END_IF;
    IF ABS(rErr) <= rBand THEN                   // 偏差落在分离带内
        rEffErr := rErr;                         // 全额积分
        bIntegrate := TRUE;                      // 置积分使能
    ELSE
        rEffErr := 0.0;                          // 带外冻结积分（防饱和）
    END_IF;
    bOk := TRUE;                                 // 有效
    {F} := rEffErr;                              // 返回主值
""",
    py="0.0 if rBand<0.0 else (rErr if abs(rErr)<=rBand else 0.0)",
    ret="REAL",
)

# ---- d18902 等百分比调节阀相对流量核算（Q/Qmax = R^(x-1)，可调比与开度校核）
FM.FAMS["n02"] = dict(
    ins=[('rR', 'REAL', '固有可调比 R'), ('rX', 'REAL', '相对开度 0~1')],
    outs=[('rQq', 'REAL', '相对流量 Q/Qmax'), ('bControllable', 'BOOL', '是否在可控区'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rQq := 0.0;                                  // 相对流量清零
    bControllable := FALSE;                      // 默认不可控
    bOk := FALSE;                                // 默认无效
    IF rR <= 1.0 THEN                            // 可调比须大于 1
        RETURN;                                  // 参数非法
    END_IF;
    IF (rX < 0.0) OR (rX > 1.0) THEN             // 开度越界
        RETURN;                                  // 参数非法
    END_IF;
    rQq := EXPT(rR, rX - 1.0);                   // 等百分比特性
    IF rQq >= 0.02 THEN                          // 高于 2% 视为可控
        bControllable := TRUE;                   // 在可控区
    END_IF;
    bOk := TRUE;                                 // 有效
    {F} := rQq;                                  // 返回主值
""",
    py="0.0 if (rR<=1.0 or rX<0.0 or rX>1.0) else rR**(rX-1.0)",
    ret="REAL",
)

# ---- d18903 自持振荡周期判定：两次同向过零间隔 + 幅值门槛
FM.FAMS["n03"] = dict(
    ins=[('rT1', 'REAL', '首次同向过零时刻 s'), ('rT2', 'REAL', '再次同向过零时刻 s'),
         ('rAmp', 'REAL', '峰峰值'), ('rAmpTh', 'REAL', '振荡幅值门槛')],
    outs=[('rPeriod', 'REAL', '振荡周期 s'), ('bOsc', 'BOOL', '是否判定为自持振荡'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rPeriod := 0.0;                              // 周期清零
    bOsc := FALSE;                               // 默认非振荡
    bOk := FALSE;                                // 默认无效
    IF rT2 <= rT1 THEN                           // 时序不成立
        RETURN;                                  // 参数非法
    END_IF;
    rPeriod := rT2 - rT1;                        // 周期=过零间隔
    IF rAmp >= rAmpTh THEN                       // 幅值超门槛
        bOsc := TRUE;                            // 判为自持振荡
    END_IF;
    bOk := TRUE;                                 // 有效
    {F} := rPeriod;                              // 返回主值
""",
    py="0.0 if rT2<=rT1 else (rT2-rT1)",
    ret="REAL",
)

# ---- d18904 零阶保持重构误差上界 e = |dx/dt|max·Ts/2
FM.FAMS["n04"] = dict(
    ins=[('rRateMax', 'REAL', '信号最大变化率 单位/s'), ('rTs', 'REAL', '采样周期 s')],
    outs=[('rErrMax', 'REAL', '重构误差上界'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rErrMax := 0.0;                              // 误差清零
    bOk := FALSE;                                // 默认无效
    IF rRateMax < 0.0 THEN                       // 变化率负值
        RETURN;                                  // 参数非法
    END_IF;
    IF rTs <= 0.0 THEN                           // 采样周期非正
        RETURN;                                  // 参数非法
    END_IF;
    rErrMax := rRateMax * rTs / 2.0;             // ZOH 最大滞后半个周期
    bOk := TRUE;                                 // 有效
    {F} := rErrMax;                              // 返回主值
""",
    py="0.0 if (rRateMax<0.0 or rTs<=0.0) else rRateMax*rTs/2.0",
    ret="REAL",
)

# ---- d18905 标量卡尔曼增益单步更新 K=P/(P+R)，P'=(1-K)P
FM.FAMS["n05"] = dict(
    ins=[('rP', 'REAL', '先验估计方差'), ('rR', 'REAL', '测量噪声方差')],
    outs=[('rK', 'REAL', '卡尔曼增益'), ('rPnew', 'REAL', '后验估计方差'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rK := 0.0;                                   // 增益清零
    rPnew := 0.0;                                // 后验方差清零
    bOk := FALSE;                                // 默认无效
    IF rP <= 0.0 THEN                            // 先验方差非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rR <= 0.0 THEN                            // 测量方差非正
        RETURN;                                  // 参数非法
    END_IF;
    rK := rP / (rP + rR);                        // K=P/(P+R)
    rPnew := (1.0 - rK) * rP;                    // P'=(1-K)P
    bOk := TRUE;                                 // 有效
    {F} := rK;                                   // 返回主值
""",
    py="0.0 if (rP<=0.0 or rR<=0.0) else rP/(rP+rR)",
    ret="REAL",
)

# ---- d18906 串级回路时间分离比判定（主/副回路时间常数比 ≥3 才宜串级）
FM.FAMS["n06"] = dict(
    ins=[('rTout', 'REAL', '主回路时间常数 s'), ('rTin', 'REAL', '副回路时间常数 s'),
         ('rRatioMin', 'REAL', '最小分离比门槛')],
    outs=[('rRatio', 'REAL', '实际时间分离比'), ('bSuit', 'BOOL', '是否适合串级'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rRatio := 0.0;                               // 分离比清零
    bSuit := FALSE;                              // 默认不宜串级
    bOk := FALSE;                                // 默认无效
    IF rTin <= 0.0 THEN                          // 副回路时间常数非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTout <= 0.0 THEN                         // 主回路时间常数非正
        RETURN;                                  // 参数非法
    END_IF;
    rRatio := rTout / rTin;                      // 比=主/副
    IF rRatio >= rRatioMin THEN                  // 达门槛
        bSuit := TRUE;                           // 适合串级
    END_IF;
    bOk := TRUE;                                 // 有效
    {F} := rRatio;                               // 返回主值
""",
    py="0.0 if (rTin<=0.0 or rTout<=0.0) else rTout/rTin",
    ret="REAL",
)

ITEMS = [
    ('n01', 'FC_DL_IntegralSeparationBandChk', 'DL_Algo', 'FC',
     'PID 积分分离：当前偏差 12.0，分离带宽 8.0，偏差超带故本周期冻结积分，返回参与积分的偏差 0.0'
     '（防大偏差时积分饱和）。',
     ['积分分离', '分离带', '冻结积分', '防饱和'], {'rErr': 12.0, 'rBand': 8.0}),

    ('n02', 'FC_DL_ValveRangeabilityFlowChk', 'DL_Algo', 'FC',
     '等百分比调节阀小开度可控性校核：固有可调比 50，当前相对开度 0.30，'
     '求相对流量 0.065，判是否高于 2 % 可控下限（过低需换小阀芯）。',
     ['可调比', '等百分比', '流量特性', '选型'], {'rR': 50.0, 'rX': 0.30}),

    ('n03', 'FC_DL_LoopOscillationPeriodDetect', 'DL_Algo', 'FC',
     '控制回路自持振荡识别：同向过零分别在 3.2 s 与 15.7 s，峰峰值 4.5，振荡幅值门槛 2.0，'
     '周期 12.5 s 且幅值超门槛，判为自持振荡。',
     ['振荡', '周期', '识别', '控制'], {'rT1': 3.2, 'rT2': 15.7, 'rAmp': 4.5, 'rAmpTh': 2.0}),

    ('n04', 'FC_DL_ZohReconstructionErrorCalc', 'DL_Algo', 'FC',
     '零阶保持重构误差上界：信号最大变化率 30.0 单位/s，采样周期 0.02 s，'
     '按 ZOH 半周期滞后求误差上界 0.30 单位。',
     ['零阶保持', '采样', '重构误差', '信号'], {'rRateMax': 30.0, 'rTs': 0.02}),

    ('n05', 'FC_DL_ScalarKalmanGainUpdate', 'DL_Algo', 'FC',
     '标量卡尔曼单步更新：先验估计方差 4.0，测量噪声方差 1.0，求增益 K=0.8 与后验方差 0.8，'
     '用于一维传感器融合。',
     ['卡尔曼', '增益', '滤波', '估计'], {'rP': 4.0, 'rR': 1.0}),

    ('n06', 'FC_DL_CascadeLoopTimeSeparationChk', 'DL_Algo', 'FC',
     '串级回路可串性判定：主回路时间常数 60.0 s，副回路 12.0 s，最小分离比门槛 3.0，'
     '实际比 5.0 ≥ 3.0 判适合串级（否则主副回路相互干扰）。',
     ['串级', '时间分离', '整定', '副回路'], {'rTout': 60.0, 'rTin': 12.0, 'rRatioMin': 3.0}),
]
