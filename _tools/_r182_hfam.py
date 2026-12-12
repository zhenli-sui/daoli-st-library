# -*- coding: utf-8 -*-
"""R182 班2 新增物理族（h 系）：机械传动、流体汽蚀、电气、仓储计量、暖通。


"""
def F(ins, outs, body, py, locs=(), ret="REAL", deps=None):
    return dict(ins=ins, outs=outs, body=body, py=py, locs=list(locs), ret=ret, deps=deps)


OK = ("bOk", "BOOL", "数据有效")

# h01 泵汽蚀余量 NPSHa
h01 = F(
    [("rPabs", "REAL", "吸入侧绝对压力 kPa"), ("rPv", "REAL", "介质饱和蒸气压 kPa"),
     ("rHs", "REAL", "吸入几何高度 m"), ("rHf", "REAL", "吸入管损 m")],
    [("rNpsha", "REAL", "有效汽蚀余量 m"), OK],
    """    rNpsha := 0.0;                                // NPSHa 清零
    bOk := FALSE;                                 // 默认无效
    IF (rPabs <= 0.0) OR (rPv < 0.0) THEN         // 压力非法
        RETURN;                                   // 无法判定
    END_IF;
    IF rPabs <= rPv THEN                          // 吸入压力已低于汽化压
        RETURN;                                   // 必然汽蚀，返回零
    END_IF;
    rNpsha := (rPabs - rPv) * 1000.0 / (998.0 * 9.81) + rHs - rHf;   // NPSHa=(p-pv)/ρg+Hs-Hf
    IF rNpsha <= 0.0 THEN                         // 负汽蚀余量
        rNpsha := 0.0;                            // 钳位到零
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rNpsha;                                // 返回主值
""",
    "0.0 if (rPabs<=0.0 or rPv<0.0 or rPabs<=rPv) else (0.0 if ((rPabs-rPv)*1000.0/(998.0*9.81)+rHs-rHf)<=0.0 else (rPabs-rPv)*1000.0/(998.0*9.81)+rHs-rHf)",
)

# h02 皮带欧拉张力
h02 = F(
    [("rTe", "REAL", "有效圆周力 N"), ("rMu", "REAL", "摩擦系数"), ("rWrap", "REAL", "包角 rad")],
    [("rT1", "REAL", "紧边张力 N"), ("rT2", "REAL", "松边张力 N"), OK],
    """    rT1 := 0.0;                                   // 紧边清零
    rT2 := 0.0;                                   // 松边清零
    bOk := FALSE;                                 // 默认无效
    IF (rTe <= 0.0) OR (rMu <= 0.0) THEN          // 圆周力/摩擦非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rWrap <= 0.0) OR (rWrap > 6.2832) THEN    // 包角越 (0,2π]
        RETURN;                                   // 包角非法
    END_IF;
    rK := EXP(rMu * rWrap);                       // 欧拉系数 e^(μθ)
    rT2 := rTe / (rK - 1.0);                      // 松边=Te/(e^μθ-1)
    rT1 := rT2 + rTe;                             // 紧边=松边+Te
    IF rT1 > 2000000.0 THEN                       // 超 2000 kN 不合理
        rT1 := 0.0;                               // 判参数异常
        rT2 := 0.0;                               // 一并清零
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rT1;                                   // 返回紧边主值
""",
    "0.0 if (rTe<=0.0 or rMu<=0.0 or rWrap<=0.0 or rWrap>6.2832) else (rTe/(math.exp(rMu*rWrap)-1.0)+rTe)",
    locs=[("rK", "REAL", "欧拉系数")],
)

# h03 电机转差率
h03 = F(
    [("rNs", "REAL", "同步转速 r/min"), ("rN", "REAL", "实测转速 r/min")],
    [("rSlip", "REAL", "转差率 %"), OK],
    """    rSlip := 0.0;                                 // 转差率清零
    bOk := FALSE;                                 // 默认无效
    IF rNs <= 0.0 THEN                            // 同步转速非正
        RETURN;                                   // 无法计算
    END_IF;
    IF (rN < 0.0) OR (rN > rNs) THEN              // 转速越界（发电态另算）
        RETURN;                                   // 返回零
    END_IF;
    rSlip := (rNs - rN) / rNs * 100.0;            // s=(ns-n)/ns
    IF rSlip > 15.0 THEN                          // 超 15% 判堵转或失步
        bOk := FALSE;                             // 明确无效
        {F} := rSlip;                             // 仍回真实值
        RETURN;                                   // 提前出口
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rSlip;                                 // 返回主值
""",
    "0.0 if (rNs<=0.0 or rN<0.0 or rN>rNs) else (rNs-rN)/rNs*100.0",
)

# h04 UPS 后备时间
h04 = F(
    [("rCapAh", "REAL", "电池组容量 Ah"), ("rLoadKw", "REAL", "负载功率 kW"),
     ("rVdc", "REAL", "直流母线电压 V"), ("rK", "REAL", "放电效率与老化系数 0~1")],
    [("rMin", "REAL", "后备时间 min"), OK],
    """    rMin := 0.0;                                  // 后备时间清零
    bOk := FALSE;                                 // 默认无效
    IF (rCapAh <= 0.0) OR (rLoadKw <= 0.0) THEN   // 容量/负载非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rVdc <= 0.0) OR (rK <= 0.0) OR (rK > 1.0) THEN   // 电压/系数越界
        RETURN;                                   // 不得放大
    END_IF;
    rMin := rCapAh * rVdc * rK / (rLoadKw * 1000.0) * 60.0;   // t=Q·U·k/P
    bOk := TRUE;                                  // 有效
    {F} := rMin;                                  // 返回主值
""",
    "0.0 if (rCapAh<=0.0 or rLoadKw<=0.0 or rVdc<=0.0 or rK<=0.0 or rK>1.0) else rCapAh*rVdc*rK/(rLoadKw*1000.0)*60.0",
)

# h05 冷库冷负荷
h05 = F(
    [("rVolM3", "REAL", "库体容积 m3"), ("rRho", "REAL", "货物装载密度 kg/m3"),
     ("rCp", "REAL", "比热 kJ/(kg·K)"), ("rDt", "REAL", "入库温差 K"),
     ("rHours", "REAL", "降温小时数 h")],
    [("rKw", "REAL", "货物冷负荷 kW"), OK],
    """    rKw := 0.0;                                   // 冷负荷清零
    bOk := FALSE;                                 // 默认无效
    IF (rVolM3 <= 0.0) OR (rDt <= 0.0) THEN       // 容积/温差非正
        RETURN;                                   // 无负荷
    END_IF;
    IF (rRho <= 0.0) OR (rCp <= 0.0) OR (rHours <= 0.0) THEN   // 参数非正
        RETURN;                                   // 无法计算
    END_IF;
    rKw := rVolM3 * rRho * rCp * rDt / (rHours * 3600.0);   // Q=m·cp·ΔT/t
    bOk := TRUE;                                  // 有效
    {F} := rKw;                                   // 返回主值
""",
    "0.0 if (rVolM3<=0.0 or rDt<=0.0 or rRho<=0.0 or rCp<=0.0 or rHours<=0.0) else rVolM3*rRho*rCp*rDt/(rHours*3600.0)",
)

# h06 除湿转轮除湿量
h06 = F(
    [("rAir", "REAL", "处理风量 m3/h"), ("rDin", "REAL", "进口含湿量 g/kg"),
     ("rDout", "REAL", "出口含湿量 g/kg"), ("rRho", "REAL", "空气密度 kg/m3")],
    [("rKgH", "REAL", "除湿量 kg/h"), OK],
    """    rKgH := 0.0;                                  // 除湿量清零
    bOk := FALSE;                                 // 默认无效
    IF (rAir <= 0.0) OR (rRho <= 0.0) THEN        // 风量/密度非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rDin <= rDout) OR (rDout < 0.0) THEN      // 出口不低进口
        RETURN;                                   // 无除湿量
    END_IF;
    rKgH := rAir * rRho * (rDin - rDout) / 1000.0;   // m=Q·ρ·Δd/1000
    bOk := TRUE;                                  // 有效
    {F} := rKgH;                                  // 返回主值
""",
    "0.0 if (rAir<=0.0 or rRho<=0.0 or rDin<=rDout or rDout<0.0) else rAir*rRho*(rDin-rDout)/1000.0",
)

# h07 蒸发冷却饱和效率
h07 = F(
    [("rTdbIn", "REAL", "进风干球 ℃"), ("rTwb", "REAL", "湿球温度 ℃"),
     ("rTdbOut", "REAL", "出风干球 ℃")],
    [("rEff", "REAL", "饱和效率 %"), OK],
    """    rEff := 0.0;                                  // 效率清零
    bOk := FALSE;                                 // 默认无效
    IF (rTdbIn <= rTwb) OR (rTwb < -40.0) THEN    // 干湿球关系非法
        RETURN;                                   // 无法判定
    END_IF;
    IF (rTdbOut > rTdbIn) OR (rTdbOut < rTwb) THEN   // 出风温度越界
        RETURN;                                   // 不得低于湿球
    END_IF;
    rEff := (rTdbIn - rTdbOut) / (rTdbIn - rTwb) * 100.0;   // η=(t1-t2)/(t1-tw)
    bOk := TRUE;                                  // 有效
    {F} := rEff;                                  // 返回主值
""",
    "0.0 if (rTdbIn<=rTwb or rTwb<-40.0 or rTdbOut>rTdbIn or rTdbOut<rTwb) else (rTdbIn-rTdbOut)/(rTdbIn-rTwb)*100.0",
)

# h08 气力输送最小输送气速
h08 = F(
    [("rRhoS", "REAL", "颗粒密度 kg/m3"), ("rDp", "REAL", "颗粒粒径 mm"),
     ("rPipe", "REAL", "管径 mm"), ("rK", "REAL", "经验系数 15~25")],
    [("rVmin", "REAL", "最小输送气速 m/s"), OK],
    """    rVmin := 0.0;                                 // 气速清零
    bOk := FALSE;                                 // 默认无效
    IF (rRhoS <= 0.0) OR (rDp <= 0.0) THEN        // 颗粒参数非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rPipe <= 0.0) OR (rK < 5.0) OR (rK > 40.0) THEN   // 管径/系数越界
        RETURN;                                   // 不得外推
    END_IF;
    rVmin := rK * SQRT(rRhoS * rDp / 1000.0) * EXPT(0.15 / (rPipe / 1000.0), 0.1);   // v=K·√(ρs·dp)·(0.15/D)^0.1
    bOk := TRUE;                                  // 有效
    {F} := rVmin;                                 // 返回主值
""",
    "0.0 if (rRhoS<=0.0 or rDp<=0.0 or rPipe<=0.0 or rK<5.0 or rK>40.0) else rK*(rRhoS*rDp/1000.0)**0.5*(0.15/(rPipe/1000.0))**0.1",
)

# h09 料仓卸料口压力（Janssen 侧压）
h09 = F(
    [("rRho", "REAL", "散料堆密度 kg/m3"), ("rDia", "REAL", "水力直径 m"),
     ("rDepth", "REAL", "料层深度 m"), ("rKj", "REAL", "侧压系数 0.3~0.6"),
     ("rMu", "REAL", "壁面摩擦系数")],
    [("rPress", "REAL", "仓壁侧压 kPa"), OK],
    """    rPress := 0.0;                                // 侧压清零
    bOk := FALSE;                                 // 默认无效
    IF (rRho <= 0.0) OR (rDia <= 0.0) THEN        // 密度/直径非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rDepth <= 0.0) OR (rKj <= 0.0) OR (rMu <= 0.0) THEN   // 深度/系数非正
        RETURN;                                   // 无法计算
    END_IF;
    rR := rDia / (4.0 * rMu * rKj);               // Janssen 特征长度
    rPress := rRho * 9.81 * rR * (1.0 - EXP(-rDepth / rR)) * rKj / 1000.0;   // 侧压渐近饱和
    bOk := TRUE;                                  // 有效
    {F} := rPress;                                // 返回主值
""",
    "0.0 if (rRho<=0.0 or rDia<=0.0 or rDepth<=0.0 or rKj<=0.0 or rMu<=0.0) else rRho*9.81*(rDia/(4.0*rMu*rKj))*(1.0-math.exp(-rDepth/(rDia/(4.0*rMu*rKj))))*rKj/1000.0",
    locs=[("rR", "REAL", "Janssen 特征长度")],
)

# h10 称重传感器蠕变补偿
h10 = F(
    [("rRated", "REAL", "额定输出 mV/V"), ("rLoadPct", "REAL", "加载率 %"),
     ("rCreepPct", "REAL", "30 min 蠕变 %"), ("rElapsed", "REAL", "加载时长 min")],
    [("rDrift", "REAL", "蠕变漂移 %FS"), OK],
    """    rDrift := 0.0;                                // 漂移清零
    bOk := FALSE;                                 // 默认无效
    IF (rRated <= 0.0) OR (rLoadPct <= 0.0) THEN  // 额定/载荷非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rCreepPct < 0.0) OR (rElapsed < 0.0) THEN // 蠕变/时长非法
        RETURN;                                   // 参数非法
    END_IF;
    rDrift := rCreepPct * rLoadPct / 100.0 * (1.0 - EXP(-rElapsed / 30.0));   // 按 30 min 时间常数饱和
    bOk := TRUE;                                  // 有效
    {F} := rDrift;                                // 返回主值
""",
    "0.0 if (rRated<=0.0 or rLoadPct<=0.0 or rCreepPct<0.0 or rElapsed<0.0) else rCreepPct*rLoadPct/100.0*(1.0-math.exp(-rElapsed/30.0))",
)

# h11 编码器脉冲当量
h11 = F(
    [("rPpr", "REAL", "编码器每转脉冲数"), ("rGear", "REAL", "减速比 i≥1"),
     ("rPitch", "REAL", "丝杠导程 mm"), ("rMul", "REAL", "倍频系数 ≥1")],
    [("rRes", "REAL", "脉冲当量 um"), OK],
    """    rRes := 0.0;                                  // 当量清零
    bOk := FALSE;                                 // 默认无效
    IF (rPpr <= 0.0) OR (rPitch <= 0.0) THEN      // 分辨率/导程非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rGear < 1.0) OR (rMul < 1.0) THEN         // 速比/倍频不得小于 1
        RETURN;                                   // 参数非法
    END_IF;
    rRes := rPitch * 1000.0 * rGear / (rPpr * rMul);   // 当量=导程·i/(ppr·倍频)
    bOk := TRUE;                                  // 有效
    {F} := rRes;                                  // 返回主值
""",
    "0.0 if (rPpr<=0.0 or rPitch<=0.0 or rGear<1.0 or rMul<1.0) else rPitch*1000.0*rGear/(rPpr*rMul)",
)

# h12 链传动功率
h12 = F(
    [("rTorque", "REAL", "主动链轮扭矩 N·m"), ("rRpm", "REAL", "转速 r/min"),
     ("rEff", "REAL", "链传动效率 0~1")],
    [("rKw", "REAL", "传递功率 kW"), OK],
    """    rKw := 0.0;                                   // 功率清零
    bOk := FALSE;                                 // 默认无效
    IF (rTorque <= 0.0) OR (rRpm <= 0.0) THEN     // 扭矩/转速非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN         // 效率越界
        RETURN;                                   // 不得放大
    END_IF;
    rKw := rTorque * rRpm * 6.2832 / 60.0 / 1000.0 * rEff;   // P=T·2πn/60
    bOk := TRUE;                                  // 有效
    {F} := rKw;                                   // 返回主值
""",
    "0.0 if (rTorque<=0.0 or rRpm<=0.0 or rEff<=0.0 or rEff>1.0) else rTorque*rRpm*6.2832/60.0/1000.0*rEff",
)

# h13 齿轮箱热功率
h13 = F(
    [("rPin", "REAL", "输入功率 kW"), ("rEff", "REAL", "传动效率 0~1"),
     ("rKth", "REAL", "散热系数 kW/(m2·K)"), ("rArea", "REAL", "箱体散热面积 m2"),
     ("rDt", "REAL", "允许温升 K")],
    [("rMargin", "REAL", "热功率裕度 %"), OK],
    """    rMargin := 0.0;                               // 裕度清零
    bOk := FALSE;                                 // 默认无效
    IF (rPin <= 0.0) OR (rEff <= 0.0) OR (rEff > 1.0) THEN   // 功率/效率非法
        RETURN;                                   // 返回零
    END_IF;
    IF (rKth <= 0.0) OR (rArea <= 0.0) OR (rDt <= 0.0) THEN  // 散热参数非正
        RETURN;                                   // 无法评估
    END_IF;
    rLoss := rPin * (1.0 - rEff);                 // 发热损耗 kW
    rCap := rKth * rArea * rDt;                   // 可散热量 kW
    rMargin := (rCap - rLoss) / rLoss * 100.0;    // 裕度
    bOk := TRUE;                                  // 有效
    {F} := rMargin;                               // 返回主值
""",
    "0.0 if (rPin<=0.0 or rEff<=0.0 or rEff>1.0 or rKth<=0.0 or rArea<=0.0 or rDt<=0.0) else (rKth*rArea*rDt-rPin*(1.0-rEff))/(rPin*(1.0-rEff))*100.0",
    locs=[("rLoss", "REAL", "发热损耗 kW"), ("rCap", "REAL", "散热能力 kW")],
)

# h14 排风罩排风量
h14 = F(
    [("rFace", "REAL", "罩口面积 m2"), ("rDist", "REAL", "污染源距罩口 m"),
     ("rCtrl", "REAL", "控制风速 m/s")],
    [("rQ", "REAL", "排风量 m3/h"), OK],
    """    rQ := 0.0;                                    // 排风量清零
    bOk := FALSE;                                 // 默认无效
    IF (rFace <= 0.0) OR (rCtrl <= 0.0) THEN      // 罩口/控制风速非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rDist < 0.0) OR (rDist > 3.0) THEN        // 距离越 [0,3]
        RETURN;                                   // 超 3 m 罩口形式失效
    END_IF;
    rQ := (10.0 * rDist * rDist + rFace) * rCtrl * 3600.0;   // 侧吸罩 Q=(10x²+A)·v
    bOk := TRUE;                                  // 有效
    {F} := rQ;                                    // 返回主值
""",
    "0.0 if (rFace<=0.0 or rCtrl<=0.0 or rDist<0.0 or rDist>3.0) else (10.0*rDist*rDist+rFace)*rCtrl*3600.0",
)

# h15 风机全压效率
h15 = F(
    [("rQv", "REAL", "风量 m3/s"), ("rPt", "REAL", "全压 Pa"), ("rPs", "REAL", "轴功率 kW")],
    [("rEff", "REAL", "全压效率 %"), OK],
    """    rEff := 0.0;                                  // 效率清零
    bOk := FALSE;                                 // 默认无效
    IF (rQv <= 0.0) OR (rPt <= 0.0) OR (rPs <= 0.0) THEN   // 参数非正
        RETURN;                                   // 返回零
    END_IF;
    rEff := rQv * rPt / (rPs * 1000.0) * 100.0;   // η=Q·pt/(1000·P)
    IF rEff > 100.0 THEN                          // 超 100% 不成立
        rEff := 0.0;                              // 判测量错误
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rEff;                                  // 返回主值
""",
    "0.0 if (rQv<=0.0 or rPt<=0.0 or rPs<=0.0) else (0.0 if rQv*rPt/(rPs*1000.0)*100.0>100.0 else rQv*rPt/(rPs*1000.0)*100.0)",
)

# h16 变频器直流母线纹波
h16 = F(
    [("rUdc", "REAL", "母线平均电压 V"), ("rRipple", "REAL", "纹波峰峰值 V"),
     ("rCapUf", "REAL", "母线电容 uF"), ("rFreq", "REAL", "电网频率 Hz")],
    [("rPct", "REAL", "纹波率 %"), ("rDv", "REAL", "理论纹波幅值 V"), OK],
    """    rPct := 0.0;                                  // 纹波率清零
    rDv := 0.0;                                   // 理论幅值清零
    bOk := FALSE;                                 // 默认无效
    IF (rUdc <= 0.0) OR (rRipple < 0.0) THEN      // 电压/纹波非法
        RETURN;                                   // 返回零
    END_IF;
    IF (rCapUf <= 0.0) OR (rFreq <= 0.0) THEN     // 电容/频率非正
        RETURN;                                   // 无法评估
    END_IF;
    rPct := rRipple / rUdc * 100.0;               // 纹波率
    rDv := 1000.0 / (2.0 * rFreq * rCapUf);       // ΔU≈I/(2fC)，按 1 A 基准归一
    bOk := TRUE;                                  // 有效
    {F} := rPct;                                  // 返回纹波率主值
""",
    "0.0 if (rUdc<=0.0 or rRipple<0.0 or rCapUf<=0.0 or rFreq<=0.0) else rRipple/rUdc*100.0",
)

FAMS = dict(h01=h01, h02=h02, h03=h03, h04=h04, h05=h05, h06=h06, h07=h07, h08=h08,
            h09=h09, h10=h10, h11=h11, h12=h12, h13=h13, h14=h14, h15=h15, h16=h16)
