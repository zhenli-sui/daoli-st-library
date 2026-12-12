# -*- coding: utf-8 -*-
"""R187 C 段：虚拟场景 14 件（具体设备+工况+可复算公式；族均为此前未用过，
或本轮内联的新族 y07 凝结水闪蒸）。验收向量由 _r180_lib.emit 的 py 侧独立回代。
"""
import sys
sys.path.insert(0, r"C:\Library\_tools")
import _r183_fam as FM

FM.FAMS["y07"] = dict(
    ins=[('rMc', 'REAL', '凝结水量 kg/h'), ('rHf1', 'REAL', '疏水前饱和水焓 kJ/kg'),
         ('rHf2', 'REAL', '闪蒸压力下饱和水焓 kJ/kg'), ('rHfg', 'REAL', '闪蒸压力下汽化潜热 kJ/kg')],
    outs=[('rMf', 'REAL', '闪蒸蒸汽量 kg/h'), ('rRatio', 'REAL', '闪蒸率 %'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rMf := 0.0;                                  // 闪蒸量清零
    rRatio := 0.0;                               // 闪蒸率清零
    bOk := FALSE;                                // 默认无效
    IF (rMc <= 0.0) OR (rHfg <= 0.0) THEN        // 水量/潜热非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rHf1 <= rHf2 THEN                         // 焓差不成立
        RETURN;                                  // 无闪蒸驱动力
    END_IF;
    rMf := rMc * (rHf1 - rHf2) / rHfg;           // m_f=m_c·(h1-h2)/h_fg
    rRatio := rMf / rMc * 100.0;                 // 闪蒸率 %
    bOk := TRUE;                                 // 有效
    {F} := rMf;                                  // 返回主值
""",
    py="0.0 if (rMc<=0.0 or rHfg<=0.0 or rHf1<=rHf2) else rMc*(rHf1-rHf2)/rHfg",
    ret="REAL",
)

# 修正族 y08：进线视在功率（kVA 口径，i04 原族按 kV×A/1000 得 MVA 但声明 kVA，量纲不符）
FM.FAMS["y08"] = dict(
    ins=[('rUkv', 'REAL', '线电压 kV'), ('rI', 'REAL', '进线电流 A'), ('rCos', 'REAL', '功率因数 0~1')],
    outs=[('rS', 'REAL', '视在功率 kVA'), ('rP', 'REAL', '有功功率 kW'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rS := 0.0;                                   // 视在功率清零
    rP := 0.0;                                   // 有功功率清零
    bOk := FALSE;                                // 默认无效
    IF (rUkv <= 0.0) OR (rI <= 0.0) THEN         // 电压/电流非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rCos <= 0.0) OR (rCos > 1.0) THEN        // 功率因数越 (0,1]
        RETURN;                                  // 参数非法
    END_IF;
    rS := 1.7320508 * rUkv * rI;                 // S(kVA)=√3·U(kV)·I(A)
    rP := rS * rCos;                             // P=S·cosφ
    bOk := TRUE;                                 // 有效
    {F} := rS;                                   // 返回主值
""",
    py="0.0 if (rUkv<=0.0 or rI<=0.0 or rCos<=0.0 or rCos>1.0) else 1.7320508*rUkv*rI",
    ret="REAL",
)

# 修正族 y09：筒仓侧压力（标准 Janssen：p=(γR/μ)(1-e^{-μKz/R})，R=D/4；原 h09 多乘一次 K）
FM.FAMS["y09"] = dict(
    ins=[('rGamma', 'REAL', '物料容重 kN/m3'), ('rDia', 'REAL', '仓内径 m'), ('rDepth', 'REAL', '料层深度 m'),
         ('rMu', 'REAL', '仓壁摩擦系数'), ('rKj', 'REAL', '侧压系数 K')],
    outs=[('rPh', 'REAL', '仓壁侧压力 kPa'), ('bOk', 'BOOL', '数据有效')],
    locs=[('rR', 'REAL', '水力半径 m'), ('rMk', 'REAL', 'μ·K 中间量')],
    body="""
    rPh := 0.0;                                  // 侧压力清零
    bOk := FALSE;                                // 默认无效
    IF (rGamma <= 0.0) OR (rDia <= 0.0) OR (rDepth <= 0.0) THEN   // 几何/容重非法
        RETURN;                                  // 参数非法
    END_IF;
    IF (rMu <= 0.0) OR (rKj <= 0.0) THEN         // 摩擦/侧压系数非正
        RETURN;                                  // 参数非法
    END_IF;
    rR := rDia / 4.0;                            // 水力半径 R=D/4
    rMk := rMu * rKj;                            // μ·K
    rPh := rGamma * rR / rMu * (1.0 - EXP(-rMk * rDepth / rR));   // Janssen 侧压
    bOk := TRUE;                                 // 有效
    {F} := rPh;                                  // 返回主值
""",
    py="0.0 if (rGamma<=0.0 or rDia<=0.0 or rDepth<=0.0 or rMu<=0.0 or rKj<=0.0) else rGamma*(rDia/4.0)/rMu*(1.0-math.exp(-(rMu*rKj)*rDepth/(rDia/4.0)))",
    ret="REAL",
)

# 修正族 y10：电机额定转矩（f15 原族漏 √3 与 cosφ，且量纲落在 kN·m）
FM.FAMS["y10"] = dict(
    ins=[('rVolt', 'REAL', '线电压 V'), ('rAmp', 'REAL', '线电流 A'), ('rCos', 'REAL', '功率因数 0~1'),
         ('rSpeed', 'REAL', '额定转速 r/min'), ('rEff', 'REAL', '效率 0~1')],
    outs=[('rTorque', 'REAL', '额定输出转矩 N·m'), ('rPkw', 'REAL', '输入有功功率 kW'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rTorque := 0.0;                              // 转矩清零
    rPkw := 0.0;                                 // 功率清零
    bOk := FALSE;                                // 默认无效
    IF (rVolt <= 0.0) OR (rAmp <= 0.0) OR (rSpeed <= 0.0) THEN   // 电气量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rCos <= 0.0) OR (rCos > 1.0) THEN        // 功率因数越界
        RETURN;                                  // 参数非法
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN        // 效率越界
        RETURN;                                  // 参数非法
    END_IF;
    rPkw := 1.7320508 * rVolt * rAmp * rCos * rEff / 1000.0;   // P=√3·U·I·cosφ·η
    rTorque := 9550.0 * rPkw / rSpeed;                          // T=9550·P/n
    bOk := TRUE;                                 // 有效
    {F} := rTorque;                              // 返回主值
""",
    py="0.0 if (rVolt<=0.0 or rAmp<=0.0 or rSpeed<=0.0 or rCos<=0.0 or rCos>1.0 or rEff<=0.0 or rEff>1.0) else 9550.0*(1.7320508*rVolt*rAmp*rCos*rEff/1000.0)/rSpeed",
    ret="REAL",
)

ITEMS = [
    ('f02', 'FC_DL_ChillerCondenserPumpPowerCalc', 'DL_Process', 'FC',
     '中央空调冷凝器循环冷却水泵，35 ℃ 循环水密度 995 kg/m3，流量 420 m3/h，扬程 32 m，泵组总效率 0.76，求泵轴功率（kW）用于能耗基线核对。',
     ['冷却水泵', '轴功率', '暖通'], {'rRho': 995.0, 'rQv': 420.0, 'rHead': 32.0, 'rEff': 0.76}),

    ('f03', 'FC_DL_NgTransmissionSegmentDropCalc', 'DL_Process', 'FC',
     '天然气长输管段（DN300），达西摩擦因子 0.015，管段长 12 km，管径 0.3 m，工况密度 0.72 kg/m3，流速 8 m/s，求沿程压降（kPa）。',
     ['燃气', '管段', '沿程压降'], {'rFric': 0.015, 'rLen': 12000.0, 'rDia': 0.3, 'rRho': 0.72, 'rVel': 8.0}),

    ('f06', 'FC_DL_TwoStreamBlendConcCalc', 'DL_Process', 'FC',
     '双组分配液槽，母液浓度 32 %、体积 4 m3，加入溶剂 6 m3，求混合后浓度（%），用于判是否低于 10 % 结晶析出线。',
     ['配液槽', '体积配比', '浓度核算'], {'rC1': 32.0, 'rV1': 4.0, 'rV2': 6.0}),

    ('f10', 'FC_DL_AirSourceHeatpumpCopCalc', 'DL_Process', 'FC',
     '空气源热泵机组制热工况，蒸发侧吸热量 86 kW，压缩机输入电功率 24.6 kW，求制热 COP，并按 2.5~6.0 合理区间判机组是否异常。',
     ['热泵', 'COP', '能效'], {'rQevap': 86.0, 'rPel': 24.6}),

    ('f12', 'FC_DL_DesuperheatValveCvCalc', 'DL_Process', 'FC',
     '减温水调节阀选型，设计流量 25 m3/h，介质相对密度 1.0，阀前后压差 1.5 bar，求所需流量系数 Cv，用于对照阀门铭牌。',
     ['调节阀', '流量系数', '减温水'], {'rQ': 25.0, 'rSg': 1.0, 'rDp': 1.5}),

    ('y10', 'FC_DL_VfdMotorRatedTorqueCalc', 'DL_Process', 'FC',
     '变频驱动三相异步电机，线电压 380 V，线电流 42 A，功率因数 0.86，额定转速 1480 r/min，效率 0.91，求额定输出转矩（N·m）用于联轴器选型。',
     ['电机', '额定转矩', '变频'], {'rVolt': 380.0, 'rAmp': 42.0, 'rCos': 0.86, 'rSpeed': 1480.0, 'rEff': 0.91}),

    ('f22', 'FC_DL_OilTransformerTempLoadPctCalc', 'DL_Process', 'FC',
     '油浸式配电变压器，视在负荷 1260 kVA，额定容量 1600 kVA，环境温度 42 ℃，额定环境温度 40 ℃，求温度修正后负载率（%）并判是否超 85 % 重载线。',
     ['变压器', '负载率', '温升修正'], {'rS': 1260.0, 'rSr': 1600.0, 'rTamb': 42.0, 'rRated': 40.0}),

    ('f26', 'FC_DL_AgitatorReynoldsCalc', 'DL_Process', 'FC',
     '反应釜搅拌桨，介质密度 1150 kg/m3，转速 120 r/min，桨叶直径 0.9 m，动力粘度 1.2 Pa·s，求搅拌雷诺数并判流型。',
     ['搅拌', '雷诺数', '流型'], {'rRho': 1150.0, 'rRpm': 120.0, 'rDia': 0.9, 'rMu': 1.2}),

    ('f37', 'FC_DL_TankVocEmissionRateCalc', 'DL_Process', 'FC',
     '有机储罐无组织排放，释放因子 0.002 g/(kg·h)，物料存量 20000 kg，衰减常数 0.05 /h，静置 8 h，求小时呼吸排放量（kg/h）。',
     ['储罐', '无组织排放', 'VOC'], {'rK': 0.05, 'rL0': 0.002, 'rMass': 20000.0, 'rT': 8.0}),

    ('y09', 'FC_DL_GrainSiloLateralPressureCalc', 'DL_Process', 'FC',
     '立筒仓粮层侧压力（Janssen 式），粮食容重 8.34 kN/m3，仓内径 6 m，粮层深度 12 m，仓壁摩擦系数 0.45，侧压系数 0.5，求仓壁侧压力（kPa）。',
     ['筒仓', '侧压力', '粮食'], {'rGamma': 8.34, 'rDia': 6.0, 'rDepth': 12.0, 'rKj': 0.5, 'rMu': 0.45}),

    ('y08', 'FC_DL_HvIncomerLoadCalc', 'DL_Process', 'FC',
     '10 kV 进线柜负荷核算，线电压 10.5 kV，进线电流 320 A，功率因数 0.88，求视在功率（kVA）与有功功率（kW）。',
     ['进线', '视在功率', '功率因数'], {'rUkv': 10.5, 'rI': 320.0, 'rCos': 0.88}),

    ('i10', 'FC_DL_ChilledWaterBranchPipeDiaCalc', 'DL_Process', 'FC',
     '冷冻水支管管径选型，设计流量 120 m3/h，经济流速 1.8 m/s，求计算内径（mm）并对照 DN150 标准管径判是否需放大。',
     ['冷冻水', '管径选型', '暖通'], {'rQ': 120.0, 'rVel': 1.8}),

    ('i13', 'FC_DL_BaghouseCleaningIntervalCalc', 'DL_Process', 'FC',
     '布袋除尘器清灰周期估算，清灰上限压差 1500 Pa，洁净滤袋压差 600 Pa，过滤面积 2400 m2，处理风量 30000 m3/h，入口含尘 0.8 g/m3，求清灰周期（h）。',
     ['布袋除尘', '清灰周期', '积灰'], {'rDpMax': 1500.0, 'rDpClean': 600.0, 'rArea': 2400.0, 'rQ': 30000.0, 'rConc': 0.8}),

    ('y07', 'FC_DL_CondensateFlashSteamCalc', 'DL_Process', 'FC',
     '蒸汽凝结水闪蒸回收，凝结水量 1000 kg/h，疏水前 1.0 MPa 饱和水焓 763 kJ/kg，闪蒸至 0.3 MPa 饱和水焓 505 kJ/kg，汽化潜热 2163 kJ/kg，求闪蒸蒸汽量（kg/h）。',
     ['凝结水', '闪蒸', '余热回收'], {'rMc': 1000.0, 'rHf1': 763.0, 'rHf2': 505.0, 'rHfg': 2163.0}),
]
