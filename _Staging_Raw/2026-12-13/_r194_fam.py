# -*- coding: utf-8 -*-
"""R194 公式族（20 族，全部新语义、与历史 126 族零重叠）。

每族：ins / outs / body(ST) / py(闭式双实现，供 emit 回代生成验收向量) / locs / ret。
约定沿用 _r183_fam：body 每行必带同行 // 注释；除法前置零闸；无 PI 常量，写 3.14159265 字面量。
"""
import _r183_fam as FM


def F(ins, outs, body, py, locs=(), ret="REAL", deps=None):
    return dict(ins=ins, outs=outs, body=body, py=py, locs=list(locs), ret=ret, deps=deps)


OK = ("bOk", "BOOL", "数据与工况有效")

# ---------------- c01 合成氨氨冷器分离温度与氨净值 ----------------
c01 = F(
    [("rTc", "REAL", "氨冷器出口温度 C"), ("rP", "REAL", "循环气压力 MPa"),
     ("rY0", "REAL", "入口氨摩尔分率 mol/mol")],
    [("rSep", "REAL", "液氨分离率 %"), ("rNet", "REAL", "氨净值 mol%"), OK],
    """    rSep := 0.0;                                // 分离率默认清零
    rNet := 0.0;                                // 净值默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rY0 <= 0.0) OR (rP <= 0.0) THEN         // 氨分率或压力非正
        RETURN;                                 // 无工况直接返回
    END_IF;
    IF (rTc + 239.5) <= 0.0 THEN                // Antoine 分母非正
        RETURN;                                 // 温度越界返回
    END_IF;
    rPsat := EXP(15.4941 - 2058.19 / (rTc + 239.5));   // 氨饱和蒸汽压 kPa（Antoine）
    rYeq := rPsat / (rP * 1000.0);              // 平衡氨摩尔分率
    IF rYeq >= rY0 THEN                         // 平衡分率不小于入口
        rNet := 0.0;                            // 无可凝析氨
        rSep := 0.0;                            // 分离率为零
        bOk := TRUE;                            // 工况合法
        {F} := rSep;                            // 返回主值
        RETURN;                                 // 提前出口
    END_IF;
    rNet := (rY0 - rYeq) * 100.0;               // 氨净值 = 冷凝掉的摩尔分率
    rSep := (1.0 - rYeq / rY0) * 100.0;         // 分离率按入口分率归一
    bOk := TRUE;                                // 计算有效
    {F} := rSep;                                // 返回主值
""",
    "0.0 if (rY0<=0.0 or rP<=0.0 or rTc+239.5<=0.0) else max(0.0, 100.0*(1.0-math.exp(15.4941-2058.19/(rTc+239.5))/(rP*1000.0)/rY0))",
    locs=[("rPsat", "REAL", "氨饱和蒸汽压 kPa"), ("rYeq", "REAL", "平衡氨摩尔分率")],
)

# ---------------- c02 乙烯裂解炉炉管停留时间 ----------------
c02 = F(
    [("rV", "REAL", "炉管流通容积 L"), ("rP", "REAL", "出口压力 MPa"),
     ("rT", "REAL", "出口温度 K"), ("rM", "REAL", "进料质量流量 kg/h"),
     ("rMw", "REAL", "平均分子量 g/mol")],
    [("rTau", "REAL", "停留时间 ms"), OK],
    """    rTau := 0.0;                                // 停留时间默认清零
    bOk := FALSE;                               // 默认无效
    IF (rV <= 0.0) OR (rP <= 0.0) OR (rT <= 0.0) THEN   // 几何或状态量非正
        RETURN;                                 // 返回零
    END_IF;
    IF (rM <= 0.0) OR (rMw <= 0.0) THEN         // 流量或分子量非正
        RETURN;                                 // 返回零
    END_IF;
    rN := rM * 1000.0 / (3600.0 * rMw);          // 摩尔流 mol/s
    rTau := rV * 1.0E-3 * rP * 1.0E6 / (rN * 8.314 * rT) * 1000.0;  // 理想气体体积流折算
    bOk := TRUE;                                // 计算有效
    {F} := rTau;                                // 返回主值
""",
    "0.0 if (rV<=0.0 or rP<=0.0 or rT<=0.0 or rM<=0.0 or rMw<=0.0) else (rV*1.0e-3*rP*1.0e6/((rM*1000.0/(3600.0*rMw))*8.314*rT))*1000.0",
    locs=[("rN", "REAL", "摩尔流 mol/s")],
)

# ---------------- c03 PVC 引发剂半衰期温度依赖 ----------------
c03 = F(
    [("rTh", "REAL", "参考温度半衰期 h"), ("rTref", "REAL", "参考温度 K"),
     ("rT", "REAL", "实际聚合温度 K"), ("rEa", "REAL", "活化能 kJ/mol")],
    [("rHalf", "REAL", "实际温度半衰期 h"), OK],
    """    rHalf := 0.0;                               // 半衰期默认清零
    bOk := FALSE;                               // 默认无效
    IF (rTh <= 0.0) OR (rTref <= 0.0) OR (rT <= 0.0) THEN   // 温度或半衰期非正
        RETURN;                                 // 返回零
    END_IF;
    IF rEa <= 0.0 THEN                          // 活化能非正
        RETURN;                                 // 无 Arrhenius 意义
    END_IF;
    rHalf := rTh * EXP(rEa * 1000.0 / 8.314 * (1.0 / rT - 1.0 / rTref));  // Arrhenius 温移
    bOk := TRUE;                                // 计算有效
    {F} := rHalf;                               // 返回主值
""",
    "0.0 if (rTh<=0.0 or rTref<=0.0 or rT<=0.0 or rEa<=0.0) else rTh*math.exp(rEa*1000.0/8.314*(1.0/rT-1.0/rTref))",
)

# ---------------- c04 冻干升华速率（传热控制段） ----------------
c04 = F(
    [("rA", "REAL", "有效升华面积 m2"), ("rTsh", "REAL", "搁板温度 C"),
     ("rTp", "REAL", "产品温度 C"), ("rK", "REAL", "总传热系数 W/(m2·K)"),
     ("rDh", "REAL", "冰升华潜热 kJ/kg")],
    [("rRate", "REAL", "升华速率 kg/h"), OK],
    """    rRate := 0.0;                               // 速率默认清零
    bOk := FALSE;                               // 默认无效
    IF (rA <= 0.0) OR (rK <= 0.0) OR (rDh <= 0.0) THEN   // 面积/传热/潜热非正
        RETURN;                                 // 返回零
    END_IF;
    IF rTsh <= rTp THEN                         // 无传热温差
        RETURN;                                 // 不开车返回零
    END_IF;
    rRate := rK * rA * (rTsh - rTp) / (rDh * 1000.0) * 3600.0;  // 热量除以潜热折 kg/h
    bOk := TRUE;                                // 计算有效
    {F} := rRate;                               // 返回主值
""",
    "0.0 if (rA<=0.0 or rK<=0.0 or rDh<=0.0 or rTsh<=rTp) else rK*rA*(rTsh-rTp)/(rDh*1000.0)*3600.0",
)

# ---------------- c05 洗涤剂漂洗残留次数 ----------------
c05 = F(
    [("rC0", "REAL", "初始残留浓度 mg/L"), ("rClim", "REAL", "允许残留限值 mg/L"),
     ("rVb", "REAL", "织物带液量 L"), ("rVr", "REAL", "每次漂洗水量 L")],
    [("iN", "INT", "所需漂洗次数"), OK],
    """    iN := 0;                                    // 次数默认清零
    bOk := FALSE;                               // 默认无效
    IF (rC0 <= 0.0) OR (rClim <= 0.0) THEN      // 浓度非正
        RETURN;                                 // 返回零次
    END_IF;
    IF (rVb <= 0.0) OR (rVr <= 0.0) THEN        // 带液或水量非正
        RETURN;                                 // 返回零次
    END_IF;
    IF rClim >= rC0 THEN                        // 已达标
        bOk := TRUE;                            // 无需漂洗
        {F} := iN;                              // 返回零次
        RETURN;                                 // 提前出口
    END_IF;
    rK := rVr / (rVr + rVb);                     // 单次稀释比
    rX := LN(rClim / rC0) / LN(rK);              // 指数稀释所需次数
    iN := REAL_TO_INT(rX + 0.999);               // 向上取整为整次
    bOk := TRUE;                                // 计算有效
    {F} := iN;                                  // 返回主值
""",
    "0 if rClim>=rC0 else (0 if (rC0<=0.0 or rClim<=0.0 or rVb<=0.0 or rVr<=0.0) else int(math.log(rClim/rC0)/math.log(rVr/(rVr+rVb))+0.999))",
    locs=[("rK", "REAL", "单次稀释比"), ("rX", "REAL", "理论漂洗次数")],
    ret="INT",
)

# ---------------- c06 酶催化速率（含底物抑制） ----------------
c06 = F(
    [("rVmax", "REAL", "最大反应速率 U/mL"), ("rKm", "REAL", "米氏常数 mM"),
     ("rKi", "REAL", "底物抑制常数 mM"), ("rS", "REAL", "底物浓度 mM")],
    [("rV", "REAL", "实际反应速率 U/mL"), OK],
    """    rV := 0.0;                                  // 速率默认清零
    bOk := FALSE;                               // 默认无效
    IF (rVmax <= 0.0) OR (rKm <= 0.0) OR (rKi <= 0.0) THEN   // 动力学常数非正
        RETURN;                                 // 返回零
    END_IF;
    IF rS <= 0.0 THEN                           // 无底物
        RETURN;                                 // 速率零
    END_IF;
    rDen := rKm + rS + rS * rS / rKi;            // 含底物抑制的分母
    IF rDen <= 0.0 THEN                         // 分母非正
        RETURN;                                 // 不取非物理解
    END_IF;
    rV := rVmax * rS / rDen;                     // 米氏-抑制速率式
    bOk := TRUE;                                // 计算有效
    {F} := rV;                                  // 返回主值
""",
    "0.0 if (rVmax<=0.0 or rKm<=0.0 or rKi<=0.0 or rS<=0.0) else rVmax*rS/(rKm+rS+rS*rS/rKi)",
    locs=[("rDen", "REAL", "速率式分母")],
)

# ---------------- c07 轨道车辆制动距离（含空走） ----------------
c07 = F(
    [("rV", "REAL", "制动初速 km/h"), ("rTr", "REAL", "空走时间 s"),
     ("rMu", "REAL", "黏着系数"), ("rGam", "REAL", "旋转质量系数")],
    [("rS", "REAL", "制动总距离 m"), OK],
    """    rS := 0.0;                                  // 距离默认清零
    bOk := FALSE;                               // 默认无效
    IF (rV <= 0.0) OR (rTr < 0.0) THEN          // 初速非正或空走时间为负
        RETURN;                                 // 返回零
    END_IF;
    IF (rMu <= 0.0) OR (rGam < 0.0) THEN        // 黏着或旋转质量非法
        RETURN;                                 // 返回零
    END_IF;
    rA := rMu * 9.81 / (1.0 + rGam);             // 等效减速度 m/s2
    IF rA <= 0.0 THEN                           // 减速度非正
        RETURN;                                 // 无法停车
    END_IF;
    rVf := rV / 3.6;                             // 折算 m/s
    rS := rVf * rTr + rVf * rVf / (2.0 * rA);    // 空走距离 + 制动距离
    bOk := TRUE;                                // 计算有效
    {F} := rS;                                  // 返回主值
""",
    "0.0 if (rV<=0.0 or rTr<0.0 or rMu<=0.0 or rGam<0.0) else (rV/3.6)*rTr+(rV/3.6)**2/(2.0*(rMu*9.81/(1.0+rGam)))",
    locs=[("rA", "REAL", "等效减速度 m/s2"), ("rVf", "REAL", "速度 m/s")],
)

# ---------------- c08 生物质含水率对低位热值修正 ----------------
c08 = F(
    [("rLhvDry", "REAL", "干基低位热值 MJ/kg"), ("rM", "REAL", "湿基含水率 %")],
    [("rLhv", "REAL", "湿基低位热值 MJ/kg"), OK],
    """    rLhv := 0.0;                                // 热值默认清零
    bOk := FALSE;                               // 默认无效
    IF (rLhvDry <= 0.0) OR (rM < 0.0) OR (rM >= 100.0) THEN   // 热值非正或含水率越界
        RETURN;                                 // 返回零
    END_IF;
    rMw := rM / 100.0;                           // 含水率转质量分数
    rLhv := rLhvDry * (1.0 - rMw) - 2.443 * rMw; // 扣除水汽化潜热 2.443 MJ/kg
    IF rLhv <= 0.0 THEN                          // 含水过高无可燃值
        rLhv := 0.0;                             // 钳到零
        bOk := TRUE;                             // 工况仍合法
        {F} := rLhv;                             // 返回零
        RETURN;                                 // 提前出口
    END_IF;
    bOk := TRUE;                                 // 计算有效
    {F} := rLhv;                                 // 返回主值
""",
    "0.0 if (rLhvDry<=0.0 or rM<0.0 or rM>=100.0) else max(0.0, rLhvDry*(1.0-rM/100.0)-2.443*(rM/100.0))",
    locs=[("rMw", "REAL", "含水质量分数")],
)

# ---------------- c09 填埋气发电机组气耗 ----------------
c09 = F(
    [("rY", "REAL", "甲烷体积分数 %"), ("rEta", "REAL", "发电效率 %"),
     ("rLhv", "REAL", "甲烷低位热值 MJ/Nm3")],
    [("rRate", "REAL", "单位电量气耗 Nm3/kWh"), OK],
    """    rRate := 0.0;                               // 气耗默认清零
    bOk := FALSE;                               // 默认无效
    IF (rY <= 0.0) OR (rY > 100.0) THEN         // 甲烷含量越界
        RETURN;                                 // 返回零
    END_IF;
    IF (rEta <= 0.0) OR (rEta >= 100.0) THEN    // 效率越界
        RETURN;                                 // 返回零
    END_IF;
    IF rLhv <= 0.0 THEN                         // 热值非正
        RETURN;                                 // 返回零
    END_IF;
    rRate := 3.6 / (rEta / 100.0 * rLhv * rY / 100.0);  // 3.6 MJ/kWh 除以甲烷有效热
    bOk := TRUE;                                // 计算有效
    {F} := rRate;                               // 返回主值
""",
    "0.0 if (rY<=0.0 or rY>100.0 or rEta<=0.0 or rEta>=100.0 or rLhv<=0.0) else 3.6/(rEta/100.0*rLhv*rY/100.0)",
)

# ---------------- c10 特高压并联电抗器容量（按补偿度） ----------------
c10 = F(
    [("rU", "REAL", "线路额定线电压 kV"), ("rLen", "REAL", "线路长度 km"),
     ("rC", "REAL", "单位长度电容 uF/km"), ("rF", "REAL", "系统频率 Hz"),
     ("rDeg", "REAL", "目标补偿度 %")],
    [("rQ", "REAL", "并联电抗器容量 Mvar"), ("rQc", "REAL", "线路充电功率 Mvar"), OK],
    """    rQ := 0.0;                                  // 容量默认清零
    rQc := 0.0;                                 // 充电功率默认清零
    bOk := FALSE;                               // 默认无效
    IF (rU <= 0.0) OR (rLen <= 0.0) OR (rC <= 0.0) THEN   // 电压/长度/电容非正
        RETURN;                                 // 返回零
    END_IF;
    IF (rF <= 0.0) OR (rDeg < 0.0) OR (rDeg > 100.0) THEN  // 频率或补偿度越界
        RETURN;                                 // 返回零
    END_IF;
    rQc := rU * rU * 2.0 * 3.14159265 * rF * rC * 1.0E-6 * rLen;  // U2·ω·C·L（kV2 直接得 Mvar）
    rQ := rQc * rDeg / 100.0;                    // 按补偿度折电抗器容量
    bOk := TRUE;                                // 计算有效
    {F} := rQ;                                  // 返回主值
""",
    "0.0 if (rU<=0.0 or rLen<=0.0 or rC<=0.0 or rF<=0.0 or rDeg<0.0 or rDeg>100.0) else rU*rU*2.0*3.14159265*rF*rC*1.0e-6*rLen*rDeg/100.0",
)

# ---------------- c11 燃机进气冷却增出力 ----------------
c11 = F(
    [("rP", "REAL", "额定出力 MW"), ("rTref", "REAL", "设计进气温度 K"),
     ("rTair", "REAL", "冷却后进气温度 K")],
    [("rDp", "REAL", "出力增量 MW"), OK],
    """    rDp := 0.0;                                 // 增量默认清零
    bOk := FALSE;                               // 默认无效
    IF (rP <= 0.0) OR (rTref <= 0.0) OR (rTair <= 0.0) THEN   // 出力或温度非正
        RETURN;                                 // 返回零
    END_IF;
    rDp := rP * (SQRT(rTref / rTair) - 1.0);     // 质量流量按 1/sqrt(T) 修正
    bOk := TRUE;                                // 计算有效
    {F} := rDp;                                 // 返回主值
""",
    "0.0 if (rP<=0.0 or rTref<=0.0 or rTair<=0.0) else rP*(math.sqrt(rTref/rTair)-1.0)",
)

# ---------------- c12 电火花单脉冲能量与表面粗糙度 ----------------
c12 = F(
    [("rC", "REAL", "放电电容 uF"), ("rU", "REAL", "开路电压 V"),
     ("rL", "REAL", "回路电感 uH"), ("rK", "REAL", "粗糙度经验系数 um/J^0.25")],
    [("rRa", "REAL", "表面粗糙度 Ra um"), ("rE", "REAL", "单脉冲能量 mJ"),
     ("rIpk", "REAL", "峰值电流 A"), OK],
    """    rRa := 0.0;                                 // 粗糙度默认清零
    rE := 0.0;                                  // 能量默认清零
    rIpk := 0.0;                                // 峰值电流默认清零
    bOk := FALSE;                               // 默认无效
    IF (rC <= 0.0) OR (rU <= 0.0) OR (rL <= 0.0) THEN   // 电气参数非正
        RETURN;                                 // 返回零
    END_IF;
    IF rK <= 0.0 THEN                           // 经验系数非正
        RETURN;                                 // 返回零
    END_IF;
    rE := 0.5 * rC * 1.0E-6 * rU * rU;           // 储能 0.5CU2（J）
    rIpk := rU * SQRT(rC * 1.0E-6 / (rL * 1.0E-6));   // 欠阻尼峰值电流
    rRa := rK * EXPT(rE, 0.25);                  // 经验式：Ra 与 E 的四次方根成正比
    rEmj := rE * 1000.0;                         // 转 mJ 供显示
    bOk := TRUE;                                // 计算有效
    {F} := rRa;                                 // 返回主值
""",
    "0.0 if (rC<=0.0 or rU<=0.0 or rL<=0.0 or rK<=0.0) else rK*(0.5*rC*1.0e-6*rU*rU)**0.25",
    locs=[("rEmj", "REAL", "单脉冲能量 mJ")],
)

# ---------------- c13 复合材料固化放热峰温 ----------------
c13 = F(
    [("rH", "REAL", "固化反应热 J/g"), ("rDa", "REAL", "本次固化度增量"),
     ("rCp", "REAL", "比热容 J/(g·K)"), ("rT", "REAL", "模具温度 C")],
    [("rTpk", "REAL", "绝热放热峰温 C"), ("rDtd", "REAL", "绝热温升 K"), OK],
    """    rTpk := 0.0;                                // 峰温默认清零
    rDtd := 0.0;                                // 温升默认清零
    bOk := FALSE;                               // 默认无效
    IF (rH <= 0.0) OR (rCp <= 0.0) THEN         // 反应热或比热非正
        RETURN;                                 // 返回零
    END_IF;
    IF (rDa < 0.0) OR (rDa > 1.0) THEN          // 固化度越界
        RETURN;                                 // 返回零
    END_IF;
    rDtd := rH * rDa / rCp;                      // 绝热温升 = 反应热×转化率/比热
    rTpk := rT + rDtd;                           // 峰温取绝热上界
    bOk := TRUE;                                // 计算有效
    {F} := rTpk;                                // 返回主值
""",
    "0.0 if (rH<=0.0 or rCp<=0.0 or rDa<0.0 or rDa>1.0) else rT+rH*rDa/rCp",
)

# ---------------- c14 网箱养殖溶氧平衡所需换水流量 ----------------
c14 = F(
    [("rBio", "REAL", "存箱鱼体总重 kg"), ("rFeed", "REAL", "日摄食率 %体重"),
     ("rOx", "REAL", "耗氧系数 kgO2/kg饲料"), ("rDin", "REAL", "进水溶解氧 mg/L"),
     ("rDout", "REAL", "出水溶解氧控制值 mg/L")],
    [("rQ", "REAL", "所需换水流量 m3/h"), ("rW", "REAL", "耗氧速率 kgO2/h"), OK],
    """    rQ := 0.0;                                  // 流量默认清零
    rW := 0.0;                                  // 耗氧默认清零
    bOk := FALSE;                               // 默认无效
    IF (rBio <= 0.0) OR (rFeed <= 0.0) OR (rOx <= 0.0) THEN   // 生物量/摄食/耗氧系数非正
        RETURN;                                 // 返回零
    END_IF;
    IF rDin <= rDout THEN                       // 进水氧不高于控制值
        RETURN;                                 // 换水无法补氧
    END_IF;
    rW := rBio * rFeed / 100.0 * rOx / 24.0;     // 日耗氧折小时
    rQ := rW * 1000.0 / (rDin - rDout);          // kg/h→g/h 除以氧浓度差 g/m3
    bOk := TRUE;                                // 计算有效
    {F} := rQ;                                  // 返回主值
""",
    "0.0 if (rBio<=0.0 or rFeed<=0.0 or rOx<=0.0 or rDin<=rDout) else rBio*rFeed/100.0*rOx/24.0*1000.0/(rDin-rDout)",
)

# ---------------- d01 IMC λ 整定（PID 三参数） ----------------
d01 = F(
    [("rK", "REAL", "对象增益"), ("rTau", "REAL", "对象时间常数 s"),
     ("rTheta", "REAL", "纯滞后 s"), ("rLam", "REAL", "期望闭环时间常数 s")],
    [("rKc", "REAL", "比例增益"), ("rTi", "REAL", "积分时间 s"), ("rTf", "REAL", "微分滤波时间 s"), OK],
    """    rKc := 0.0;                                 // 增益默认清零
    rTi := 0.0;                                 // 积分时间默认清零
    rTf := 0.0;                                 // 滤波时间默认清零
    bOk := FALSE;                               // 默认无效
    IF (rK <= 0.0) OR (rTau <= 0.0) OR (rTheta < 0.0) THEN   // 对象参数非法
        RETURN;                                 // 返回零
    END_IF;
    IF rLam <= 0.0 THEN                         // 闭环时间常数非正
        RETURN;                                 // 返回零
    END_IF;
    rKc := rTau / (rK * (rLam + rTheta));        // IMC-PID 比例增益
    rTi := rTau;                                 // 积分时间取对象时间常数
    rTf := rTheta / 2.0;                         // 微分滤波取半个滞后
    bOk := TRUE;                                // 计算有效
    {F} := rKc;                                  // 返回主值
""",
    "0.0 if (rK<=0.0 or rTau<=0.0 or rTheta<0.0 or rLam<=0.0) else rTau/(rK*(rLam+rTheta))",
)

# ---------------- d02 积分饱和外部复位反算增益 ----------------
d02 = F(
    [("rTi", "REAL", "积分时间 s"), ("rTd", "REAL", "微分时间 s")],
    [("rKb", "REAL", "反算增益 1/s"), ("rTt", "REAL", "跟踪时间常数 s"), OK],
    """    rKb := 0.0;                                 // 反算增益默认清零
    rTt := 0.0;                                 // 跟踪时间常数默认清零
    bOk := FALSE;                               // 默认无效
    IF (rTi <= 0.0) OR (rTd <= 0.0) THEN        // 积分/微分时间非正
        RETURN;                                 // 返回零
    END_IF;
    rTt := SQRT(rTi * rTd);                      // 跟踪时间常数取几何平均
    rKb := 1.0 / rTt;                            // 外部复位反算增益
    bOk := TRUE;                                // 计算有效
    {F} := rKb;                                  // 返回主值
""",
    "0.0 if (rTi<=0.0 or rTd<=0.0) else 1.0/math.sqrt(rTi*rTd)",
)

# ---------------- d03 变送器量程迁移与满度偏差校正 ----------------
d03 = F(
    [("rMa", "REAL", "实测电流 mA"), ("rZ", "REAL", "量程下限 kPa"),
     ("rSpan", "REAL", "量程跨度 kPa"), ("rE0", "REAL", "零点偏差 %Span"),
     ("rF", "REAL", "满度偏差 %")],
    [("rPv", "REAL", "校正后工程值 kPa"), ("rRaw", "REAL", "未校正值 kPa"), OK],
    """    rPv := 0.0;                                 // 工程值默认清零
    rRaw := 0.0;                                // 未校正值默认清零
    bOk := FALSE;                               // 默认无效
    IF (rMa < 0.0) OR (rMa > 25.0) THEN         // 电流越界（含断线超量程）
        RETURN;                                 // 判无效
    END_IF;
    IF (rSpan <= 0.0) THEN                      // 跨度非正
        RETURN;                                 // 返回零
    END_IF;
    rRaw := rZ + (rMa - 4.0) / 16.0 * rSpan;     // 4~20 mA 线性折算
    rCor := rRaw - rE0 / 100.0 * rSpan;          // 先扣零点偏差（kPa）
    rPv := rZ + (rCor - rZ) / (1.0 + rF / 100.0); // 再按满度偏差缩放
    bOk := TRUE;                                // 计算有效
    {F} := rPv;                                 // 返回主值
""",
    "0.0 if (rMa<0.0 or rMa>25.0 or rSpan<=0.0) else rZ+((rZ+(rMa-4.0)/16.0*rSpan-rE0/100.0*rSpan)-rZ)/(1.0+rF/100.0)",
    locs=[("rCor", "REAL", "零点校正后的原始值 kPa")],
)

# ---------------- d04 SIL 验证测试覆盖率反算验证间隔 ----------------
d04 = F(
    [("rLam", "REAL", "未检出危险失效率 1/h"), ("rPtc", "REAL", "验证测试覆盖率 %"),
     ("rMt", "REAL", "平均修复时间 h"), ("rPfd", "REAL", "目标 PFDavg")],
    [("rTi", "REAL", "允许验证测试间隔 h"), ("rPfdPt", "REAL", "覆盖率贡献的 PFD 分量"), OK],
    """    rTi := 0.0;                                 // 间隔默认清零
    rPfdPt := 0.0;                              // 分量默认清零
    bOk := FALSE;                               // 默认无效
    IF (rLam <= 0.0) OR (rPfd <= 0.0) THEN      // 失效率或目标 PFD 非正
        RETURN;                                 // 返回零
    END_IF;
    IF (rPtc < 0.0) OR (rPtc > 100.0) THEN      // 覆盖率越界
        RETURN;                                 // 返回零
    END_IF;
    IF rMt < 0.0 THEN                           // 修复时间为负
        RETURN;                                 // 返回零
    END_IF;
    rPfdPt := rLam * rPtc / 100.0 * rMt;         // 覆盖率侧（检出后按 MTTR 暴露）
    rRest := rPfd - rPfdPt;                      // 留给未检出侧的风险预算
    IF rRest <= 0.0 THEN                        // 预算已耗尽
        rTi := 0.0;                             // 须立即测试
        bOk := TRUE;                            // 结论合法
        {F} := rTi;                             // 返回零
        RETURN;                                 // 提前出口
    END_IF;
    rDen := rLam * (1.0 - rPtc / 100.0);         // 未检出失效率
    IF rDen <= 0.0 THEN                         // 全检出则无间隔上限
        rTi := 87600.0;                         // 按 10 年封顶
        bOk := TRUE;                            // 结论合法
        {F} := rTi;                             // 返回封顶值
        RETURN;                                 // 提前出口
    END_IF;
    rTi := 2.0 * rRest / rDen;                   // PFDavg = λ·TI/2 反解
    bOk := TRUE;                                // 计算有效
    {F} := rTi;                                 // 返回主值
""",
    "0.0 if (rLam<=0.0 or rPfd<=0.0 or rPtc<0.0 or rPtc>100.0 or rMt<0.0) else (0.0 if rPfd-rLam*rPtc/100.0*rMt<=0.0 else (87600.0 if rLam*(1.0-rPtc/100.0)<=0.0 else 2.0*(rPfd-rLam*rPtc/100.0*rMt)/(rLam*(1.0-rPtc/100.0))))",
    locs=[("rRest", "REAL", "剩余风险预算"), ("rDen", "REAL", "未检出失效率 1/h")],
)

# ---------------- d05 位域掩码与字节偏移 ----------------
d05 = F(
    [("iStart", "INT", "字段起始位（自 0）"), ("iWidth", "INT", "字段宽度 bit")],
    [("iByte", "INT", "起始字节序号"), ("iBit", "INT", "字节内位偏移"),
     ("dwMask", "DWORD", "字段掩码"), OK],
    """    iByte := 0;                                 // 字节序号默认清零
    iBit := 0;                                  // 位偏移默认清零
    dwMask := DWORD#0;                          // 掩码默认清零
    bOk := FALSE;                               // 默认无效
    IF (iStart < 0) OR (iWidth <= 0) OR (iWidth > 32) THEN   // 位置或宽度非法
        RETURN;                                 // 返回零
    END_IF;
    iByte := iStart / 8;                         // 整除得字节序号
    iBit := iStart MOD 8;                        // 取模得字节内位偏移
    dwTmp := SHL(DWORD#1, iWidth) - DWORD#1;     // 宽度个 1
    dwMask := SHL(dwTmp, iBit);                  // 左移到目标位置
    bOk := TRUE;                                // 计算有效
    {F} := iByte;                                // 返回主值
""",
    "0 if (iStart<0 or iWidth<=0 or iWidth>32) else int(iStart/8)",
    locs=[("dwTmp", "DWORD", "宽度掩码中间量")],
    ret="INT",
)

# ---------------- d06 批次序列号校验位 ----------------
d06 = F(
    [("diSerial", "DINT", "六位批次序列号")],
    [("iChk", "INT", "校验位 0~10"), ("iSum", "INT", "加权和"), OK],
    """    iChk := 0;                                  // 校验位默认清零
    iSum := 0;                                  // 加权和默认清零
    bOk := FALSE;                               // 默认无效
    IF (diSerial < 0) OR (diSerial > 999999) THEN   // 序列号越界
        RETURN;                                 // 返回零
    END_IF;
    di1 := diSerial MOD 10;                      // 个位
    di2 := (diSerial / 10) MOD 10;               // 十位
    di3 := (diSerial / 100) MOD 10;              // 百位
    di4 := (diSerial / 1000) MOD 10;             // 千位
    di5 := (diSerial / 10000) MOD 10;            // 万位
    di6 := (diSerial / 100000) MOD 10;           // 十万位
    diSum := di1 * 2 + di2 * 3 + di3 * 4 + di4 * 5 + di5 * 6 + di6 * 7;  // 权 2~7 加权
    iSum := DINT_TO_INT(diSum);                  // 上界 441 不溢出，安全降位
    iChk := iSum MOD 11;                         // 模 11 校验位
    bOk := TRUE;                                // 计算有效
    {F} := iChk;                                // 返回主值
""",
    "0 if (diSerial<0 or diSerial>999999) else int((diSerial%10)*2+((diSerial//10)%10)*3+((diSerial//100)%10)*4+((diSerial//1000)%10)*5+((diSerial//10000)%10)*6+((diSerial//100000)%10)*7)%11",
    locs=[("di1", "DINT", "个位"), ("di2", "DINT", "十位"), ("di3", "DINT", "百位"),
          ("di4", "DINT", "千位"), ("di5", "DINT", "万位"), ("di6", "DINT", "十万位"),
          ("diSum", "DINT", "加权和 DINT 中间量")],
    ret="INT",
)

FAMS = dict(c01=c01, c02=c02, c03=c03, c04=c04, c05=c05, c06=c06, c07=c07,
            c08=c08, c09=c09, c10=c10, c11=c11, c12=c12, c13=c13, c14=c14,
            d01=d01, d02=d02, d03=d03, d04=d04, d05=d05, d06=d06)

FM.FAMS.update(FAMS)
