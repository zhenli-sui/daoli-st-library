# -*- coding: utf-8 -*-
"""R202 公式族模板库（20 族，全部落在 registry 密度 0~1 的冷门域，探针已验零命中）。

约定：
- body 用 {F} 代函数名；每行必带同行 // 注释（R5）；全分支显式出口（R6）。
- py 与 body 同构闭式；验收向量由 build 回代生成，禁止手写。
- 所有除法前置零闸（R4）；圆周率写字面量 3.14159265。
"""


def F(ins, outs, body, py, locs=(), ret="REAL", deps=None):
    return dict(ins=ins, outs=outs, body=body, py=py, locs=list(locs), ret=ret, deps=deps)


OK = ("bOk", "BOOL", "数据有效")

# ---------------- c01 甘蔗压榨纤维平衡（蔗渣产量反解） ----------------
c01 = F(
    [("rCane", "REAL", "甘蔗榨量 t/h"), ("rFiberCane", "REAL", "甘蔗纤维分 %"),
     ("rFiberBagasse", "REAL", "蔗渣纤维分 %"), ("rFiberLoss", "REAL", "纤维损失率 %")],
    [("rBagasse", "REAL", "蔗渣产量 t/h"), ("rFiberIn", "REAL", "入榨纤维量 t/h"), OK],
    """    rBagasse := 0.0;                            // 蔗渣产量默认清零
    rFiberIn := 0.0;                            // 入榨纤维量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rCane <= 0.0) OR (rFiberBagasse <= 0.0) THEN   // 榨量与非零纤维分必须为正
        RETURN;                                 // 仪表故障直接返回
    END_IF;
    IF (rFiberCane <= 0.0) OR (rFiberLoss < 0.0) THEN  // 甘蔗纤维分非正或损失率为负
        RETURN;                                 // 参数非法返回
    END_IF;
    IF rFiberLoss >= 100.0 THEN                 // 纤维不可能全部损失
        RETURN;                                 // 超界返回，不隐式钳位
    END_IF;
    rFiberIn := rCane * rFiberCane * 0.01;      // 入榨纤维量 = 榨量×纤维分
    rBagasse := rFiberIn * (1.0 - rFiberLoss * 0.01) / (rFiberBagasse * 0.01);  // 纤维守恒反解蔗渣量
    bOk := TRUE;                                // 计算有效
    {F} := rBagasse;                            // 返回蔗渣产量
""",
    "0.0 if (rCane<=0.0 or rFiberBagasse<=0.0 or rFiberCane<=0.0 or rFiberLoss<0.0 or rFiberLoss>=100.0) else rCane*rFiberCane*0.01*(1.0-rFiberLoss*0.01)/(rFiberBagasse*0.01)",
    locs=[],
)

# ---------------- c02 酵母接种量折算（细胞数→商品酵母质量） ----------------
c02 = F(
    [("rWortVolume", "REAL", "冷麦汁体积 hL"), ("rTargetConc", "REAL", "目标接种浓度 1E6/mL"),
     ("rSlurryConc", "REAL", "酵母泥浓度 1E9/g")],
    [("rPitch", "REAL", "接种酵母量 kg"), ("rCells", "REAL", "需接种细胞数 1E12 个"), OK],
    """    rPitch := 0.0;                              // 接种量默认清零
    rCells := 0.0;                              // 细胞数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rWortVolume <= 0.0) OR (rTargetConc <= 0.0) THEN  // 体积与浓度必须为正
        RETURN;                                 // 无麦汁则不加酵母
    END_IF;
    IF rSlurryConc <= 0.0 THEN                   // 酵母泥浓度非正
        RETURN;                                 // 无法折算质量
    END_IF;
    rCells := rTargetConc * rWortVolume * 1.0E-1;      // 1E6/mL × 1E5 mL/hL = 1E11，再折 1E12
    rPitch := rCells * 1.0E12 / (rSlurryConc * 1.0E9) * 1.0E-3;  // 细胞数→克→千克
    bOk := TRUE;                                // 计算有效
    {F} := rPitch;                              // 返回接种量
""",
    "0.0 if (rWortVolume<=0.0 or rTargetConc<=0.0 or rSlurryConc<=0.0) else rTargetConc*rWortVolume*1.0e-1*1.0e12/(rSlurryConc*1.0e9)*1.0e-3",
)

# ---------------- c03 变压吸附制氧回收率 ----------------
c03 = F(
    [("rFeedFlow", "REAL", "原料空气量 Nm3/h"), ("rProductFlow", "REAL", "产品氧气量 Nm3/h"),
     ("rPurity", "REAL", "产品氧纯度 %")],
    [("rRecovery", "REAL", "氧回收率 %"), ("rO2Product", "REAL", "产品氧中纯氧量 Nm3/h"), OK],
    """    rRecovery := 0.0;                           // 回收率默认清零
    rO2Product := 0.0;                          // 纯氧量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rFeedFlow <= 0.0) OR (rProductFlow <= 0.0) THEN   // 进气与产气必须为正
        RETURN;                                 // 流量计故障返回
    END_IF;
    IF (rPurity <= 0.0) OR (rPurity > 100.0) THEN         // 纯度超界
        RETURN;                                 // 分析仪故障返回
    END_IF;
    IF rProductFlow > rFeedFlow THEN             // 产气大于进气属质量不守恒
        RETURN;                                 // 拒绝出 >100% 回收率
    END_IF;
    rO2Product := rProductFlow * rPurity * 0.01;          // 产品中纯氧量
    rRecovery := rO2Product / (rFeedFlow * 0.21) * 100.0; // 空气含氧 21% 作基准
    bOk := TRUE;                                // 计算有效
    {F} := rRecovery;                           // 返回回收率
""",
    "0.0 if (rFeedFlow<=0.0 or rProductFlow<=0.0 or rPurity<=0.0 or rPurity>100.0 or rProductFlow>rFeedFlow) else (rProductFlow*rPurity*0.01)/(rFeedFlow*0.21)*100.0",
)

# ---------------- c04 加氢站储氢瓶组可用氢量与加注次数 ----------------
c04 = F(
    [("rBankVolume", "REAL", "储氢瓶组水容积 L"), ("rPStart", "REAL", "起始压力 MPa"),
     ("rPEnd", "REAL", "最低可用压力 MPa"), ("rTempK", "REAL", "气体温度 K"),
     ("rFillPerVehicle", "REAL", "单车加注量 kg")],
    [("rUsableKg", "REAL", "可用氢量 kg"), ("rFillCount", "REAL", "可加注车次"), OK],
    """    rUsableKg := 0.0;                           // 可用氢量默认清零
    rFillCount := 0.0;                          // 加注车次默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rBankVolume <= 0.0) OR (rTempK <= 0.0) THEN       // 容积与温度必须为正
        RETURN;                                 // 无容积不可算
    END_IF;
    IF (rPStart <= rPEnd) OR (rPEnd < 0.0) THEN           // 压力窗口必须为正差
        RETURN;                                 // 压差为零则无可用氢
    END_IF;
    IF rFillPerVehicle <= 0.0 THEN               // 单车加注量非正
        RETURN;                                 // 无法折算车次
    END_IF;
    rUsableKg := rBankVolume * 1.0E-3 * (rPStart - rPEnd) * 1.0E6 * 2.016E-3 / (8.314 * rTempK);  // 理想气体 pV M/(RT)
    rFillCount := rUsableKg / rFillPerVehicle;  // 折单车加注量
    bOk := TRUE;                                // 计算有效
    {F} := rUsableKg;                           // 返回可用氢量
""",
    "0.0 if (rBankVolume<=0.0 or rTempK<=0.0 or rPStart<=rPEnd or rPEnd<0.0 or rFillPerVehicle<=0.0) else rBankVolume*1.0e-3*(rPStart-rPEnd)*1.0e6*2.016e-3/(8.314*rTempK)",
)

# ---------------- c05 电渣重熔熔化速率（电功率→熔速） ----------------
c05 = F(
    [("rCurrent", "REAL", "重熔电流 kA"), ("rVoltage", "REAL", "重熔电压 V"),
     ("rEff", "REAL", "电热效率 %"), ("rMeltHeat", "REAL", "单位熔化热 kJ/kg")],
    [("rMeltRate", "REAL", "熔化速率 kg/h"), ("rPowerKW", "REAL", "有效输入电功率 kW"), OK],
    """    rMeltRate := 0.0;                           // 熔速默认清零
    rPowerKW := 0.0;                            // 电功率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rCurrent <= 0.0) OR (rVoltage <= 0.0) THEN        // 电流电压必须为正
        RETURN;                                 // 断电状态返回零
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 100.0) THEN      // 效率超界
        RETURN;                                 // 不允许 >100% 产出
    END_IF;
    IF rMeltHeat <= 0.0 THEN                     // 熔化热非正
        RETURN;                                 // 无法反解熔速
    END_IF;
    rPowerKW := rVoltage * rCurrent;             // V×kA = kW
    rMeltRate := rPowerKW * rEff * 0.01 * 3600.0 / rMeltHeat;  // kW→kJ/h，除单位熔化热
    bOk := TRUE;                                // 计算有效
    {F} := rMeltRate;                           // 返回熔化速率
""",
    "0.0 if (rCurrent<=0.0 or rVoltage<=0.0 or rEff<=0.0 or rEff>100.0 or rMeltHeat<=0.0) else rVoltage*rCurrent*rEff*0.01*3600.0/rMeltHeat",
)

# ---------------- c06 RH 真空脱碳达目标碳所需时间 ----------------
c06 = F(
    [("rC0", "REAL", "初始碳含量 ppm"), ("rCt", "REAL", "目标碳含量 ppm"),
     ("rCeq", "REAL", "平衡碳含量 ppm"), ("rVol", "REAL", "钢水重量 t"),
     ("rCirc", "REAL", "循环流量 t/min")],
    [("rTime", "REAL", "所需处理时间 min"), ("rPasses", "REAL", "循环遍数"), OK],
    """    rTime := 0.0;                               // 时间默认清零
    rPasses := 0.0;                             // 遍数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rVol <= 0.0) OR (rCirc <= 0.0) THEN      // 钢水量与循环流量必须为正
        RETURN;                                 // 泵故障返回
    END_IF;
    IF (rC0 <= rCt) OR (rCt <= rCeq) THEN        // 目标必须高于平衡且低于初始
        RETURN;                                 // 无可脱除区间
    END_IF;
    rPasses := LN((rC0 - rCeq) / (rCt - rCeq));  // 一阶混合指数反解
    rTime := (rVol / rCirc) * rPasses;           // 停留时间×遍数
    bOk := TRUE;                                // 计算有效
    {F} := rTime;                               // 返回处理时间
""",
    "0.0 if (rVol<=0.0 or rCirc<=0.0 or rC0<=rCt or rCt<=rCeq) else (rVol/rCirc)*math.log((rC0-rCeq)/(rCt-rCeq))",
)

# ---------------- c07 汽轮机回热抽汽量（给水加热热平衡） ----------------
c07 = F(
    [("rFwFlow", "REAL", "给水流量 t/h"), ("rHfwIn", "REAL", "给水进口焓 kJ/kg"),
     ("rHfwOut", "REAL", "给水出口焓 kJ/kg"), ("rHstm", "REAL", "抽汽焓 kJ/kg"),
     ("rHdrn", "REAL", "疏水焓 kJ/kg")],
    [("rExtract", "REAL", "抽汽量 t/h"), ("rHeatKW", "REAL", "加热热负荷 kW"), OK],
    """    rExtract := 0.0;                            // 抽汽量默认清零
    rHeatKW := 0.0;                             // 热负荷默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rFwFlow <= 0.0) THEN                     // 给水流量非正
        RETURN;                                 // 无给水不加热
    END_IF;
    IF rHfwOut <= rHfwIn THEN                    // 给水未被加热
        RETURN;                                 // 不出负抽汽量
    END_IF;
    IF rHstm <= rHdrn THEN                       // 抽汽放热区间非正
        RETURN;                                 // 参数非法返回
    END_IF;
    rHeatKW := rFwFlow * 1000.0 / 3600.0 * (rHfwOut - rHfwIn);   // kg/s × kJ/kg = kW
    rExtract := rFwFlow * (rHfwOut - rHfwIn) / (rHstm - rHdrn);  // 热平衡反解抽汽量
    bOk := TRUE;                                // 计算有效
    {F} := rExtract;                            // 返回抽汽量
""",
    "0.0 if (rFwFlow<=0.0 or rHfwOut<=rHfwIn or rHstm<=rHdrn) else rFwFlow*(rHfwOut-rHfwIn)/(rHstm-rHdrn)",
)

# ---------------- c08 消弧线圈补偿度（电容电流与电感电流） ----------------
c08 = F(
    [("rIC", "REAL", "系统电容电流 A"), ("rUPhase", "REAL", "相电压 kV"),
     ("rFreq", "REAL", "系统频率 Hz"), ("rInduct", "REAL", "消弧线圈电感 H")],
    [("rCompPct", "REAL", "补偿度 %"), ("rCoilCurrent", "REAL", "电感电流 A"), OK],
    """    rCompPct := 0.0;                            // 补偿度默认清零
    rCoilCurrent := 0.0;                        // 电感电流默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rIC <= 0.0) OR (rUPhase <= 0.0) THEN     // 电容电流与相电压必须为正
        RETURN;                                 // 无接地电流不补偿
    END_IF;
    IF (rFreq <= 0.0) OR (rInduct <= 0.0) THEN   // 频率与电感必须为正
        RETURN;                                 // 参数非法返回
    END_IF;
    rCoilCurrent := rUPhase * 1000.0 / (2.0 * 3.14159265 * rFreq * rInduct);  // 中性点电感电流
    rCompPct := (rCoilCurrent - rIC) / rIC * 100.0;   // 过补偿为正、欠补偿为负
    bOk := TRUE;                                // 计算有效
    {F} := rCompPct;                            // 返回补偿度
""",
    "0.0 if (rIC<=0.0 or rUPhase<=0.0 or rFreq<=0.0 or rInduct<=0.0) else (rUPhase*1000.0/(2.0*3.14159265*rFreq*rInduct)-rIC)/rIC*100.0",
)

# ---------------- c09 接地网接地电阻（Schwarz 简化式） ----------------
c09 = F(
    [("rRho", "REAL", "土壤电阻率 ohm.m"), ("rArea", "REAL", "接地网面积 m2"),
     ("rCondLen", "REAL", "水平导体总长 m")],
    [("rRes", "REAL", "接地电阻 ohm"), ("rEquivDia", "REAL", "等效圆直径 m"), OK],
    """    rRes := 0.0;                                // 接地电阻默认清零
    rEquivDia := 0.0;                           // 等效直径默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rRho <= 0.0) OR (rArea <= 0.0) THEN      // 电阻率与面积必须为正
        RETURN;                                 // 参数缺失返回
    END_IF;
    IF rCondLen <= 0.0 THEN                      // 导体总长非正
        RETURN;                                 // 无法形成接地体
    END_IF;
    rEquivDia := SQRT(4.0 * rArea / 3.14159265); // 等面积圆直径
    rRes := rRho / 4.0 * SQRT(3.14159265 / rArea) + rRho / rCondLen;  // Schwarz 两面项
    bOk := TRUE;                                // 计算有效
    {F} := rRes;                                // 返回接地电阻
""",
    "0.0 if (rRho<=0.0 or rArea<=0.0 or rCondLen<=0.0) else rRho/4.0*(3.14159265/rArea)**0.5+rRho/rCondLen",
)

# ---------------- c10 二次供水加压设定压力（最不利点反推） ----------------
c10 = F(
    [("rDemandKPa", "REAL", "最不利点需求压力 kPa"), ("rStaticHeight", "REAL", "最不利点高差 m"),
     ("rPipeLossKPa", "REAL", "管路沿程与局部损失 kPa"), ("rMarginKPa", "REAL", "调节余量 kPa")],
    [("rSetKPa", "REAL", "泵出口设定压力 kPa"), ("rSetMPa", "REAL", "泵出口设定压力 MPa"), OK],
    """    rSetKPa := 0.0;                             // 设定压力默认清零
    rSetMPa := 0.0;                             // MPa 值默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rDemandKPa <= 0.0 THEN                    // 最不利点需求必须为正
        RETURN;                                 // 无需求不建压
    END_IF;
    IF (rStaticHeight < 0.0) OR (rPipeLossKPa < 0.0) THEN // 高差与损失不得为负
        RETURN;                                 // 参数非法返回
    END_IF;
    IF rMarginKPa < 0.0 THEN                     // 余量不得为负
        RETURN;                                 // 负余量会把设定压低
    END_IF;
    rSetKPa := rDemandKPa + 9.80665 * rStaticHeight + rPipeLossKPa + rMarginKPa;  // 需求+静压+损失+余量
    rSetMPa := rSetKPa * 0.001;                  // kPa→MPa
    bOk := TRUE;                                // 计算有效
    {F} := rSetKPa;                             // 返回设定压力
""",
    "0.0 if (rDemandKPa<=0.0 or rStaticHeight<0.0 or rPipeLossKPa<0.0 or rMarginKPa<0.0) else rDemandKPa+9.80665*rStaticHeight+rPipeLossKPa+rMarginKPa",
)

# ---------------- c11 管网漏损率与 ILI 指数 ----------------
c11 = F(
    [("rSupply", "REAL", "供水量 1E4 m3"), ("rBilled", "REAL", "计费用水量 1E4 m3"),
     ("rUARL", "REAL", "不可避免漏损率 %")],
    [("rLossPct", "REAL", "实际漏损率 %"), ("rILI", "REAL", "漏损指数 ILI"), OK],
    """    rLossPct := 0.0;                            // 漏损率默认清零
    rILI := 0.0;                                // ILI 默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rSupply <= 0.0 THEN                       // 供水量必须为正
        RETURN;                                 // 无供水不可算漏损
    END_IF;
    IF rBilled < 0.0 THEN                        // 售水量不得为负
        RETURN;                                 // 计量异常返回
    END_IF;
    IF rBilled > rSupply THEN                    // 售水大于供水属计量错
        RETURN;                                 // 不出负漏损率
    END_IF;
    IF rUARL <= 0.0 THEN                         // 不可避免漏损率非正
        RETURN;                                 // ILI 分母为零
    END_IF;
    rLossPct := (rSupply - rBilled) / rSupply * 100.0;   // 产销差漏损率
    rILI := rLossPct / rUARL;                    // 归一化漏损指数
    bOk := TRUE;                                // 计算有效
    {F} := rLossPct;                            // 返回漏损率
""",
    "0.0 if (rSupply<=0.0 or rBilled<0.0 or rBilled>rSupply or rUARL<=0.0) else (rSupply-rBilled)/rSupply*100.0",
)

# ---------------- c12 CMP 抛光 Preston 去除速率 ----------------
c12 = F(
    [("rK", "REAL", "Preston 系数 nm/min per Pa.m/s"), ("rPressure", "REAL", "抛光压力 kPa"),
     ("rVelocity", "REAL", "相对线速度 m/s"), ("rTimeMin", "REAL", "抛光时间 min")],
    [("rMrr", "REAL", "去除速率 nm/min"), ("rRemoved", "REAL", "累计去除厚度 nm"), OK],
    """    rMrr := 0.0;                                // 去除速率默认清零
    rRemoved := 0.0;                            // 累计去除默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rK <= 0.0) OR (rPressure <= 0.0) THEN    // 系数与压力必须为正
        RETURN;                                 // 无压力无去除
    END_IF;
    IF rVelocity <= 0.0 THEN                     // 线速度非正
        RETURN;                                 // 抛光盘停转返回零
    END_IF;
    IF rTimeMin < 0.0 THEN                       // 时间为负
        RETURN;                                 // 参数非法返回
    END_IF;
    rMrr := rK * (rPressure * 1000.0) * rVelocity;        // Preston 式：k×P(Pa)×v
    rRemoved := rMrr * rTimeMin;                 // 速率×时间
    bOk := TRUE;                                // 计算有效
    {F} := rMrr;                                // 返回去除速率
""",
    "0.0 if (rK<=0.0 or rPressure<=0.0 or rVelocity<=0.0 or rTimeMin<0.0) else rK*(rPressure*1000.0)*rVelocity",
)

# ---------------- c13 岩棉熔制单位能耗 ----------------
c13 = F(
    [("rCp", "REAL", "熔体比热 kJ/(kg.K)"), ("rTin", "REAL", "入炉料温 C"),
     ("rTmelt", "REAL", "熔化温度 C"), ("rLatent", "REAL", "熔化潜热 kJ/kg"),
     ("rEff", "REAL", "炉窑热效率 %")],
    [("rEnergyKWh", "REAL", "单位熔化能耗 kWh/t"), ("rGasPerT", "REAL", "折天然气 Nm3/t"), OK],
    """    rEnergyKWh := 0.0;                          // 单位能耗默认清零
    rGasPerT := 0.0;                            // 折气量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rCp <= 0.0) OR (rLatent < 0.0) THEN      // 比热为正、潜热非负
        RETURN;                                 // 物性缺失返回
    END_IF;
    IF rTmelt <= rTin THEN                       // 熔化温度必须高于料温
        RETURN;                                 // 无升温区间返回
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 100.0) THEN      // 热效率超界
        RETURN;                                 // 不允许无损耗
    END_IF;
    rHeat := rCp * (rTmelt - rTin) + rLatent;    // 显热+潜热 kJ/kg
    rNet := rHeat / (rEff * 0.01);               // 折算炉窑输入热
    rEnergyKWh := rNet * 1000.0 / 3600.0;        // kJ/t → kWh/t
    rGasPerT := rNet * 1000.0 / 35600.0;         // 天然气低热值 35.6 MJ/Nm3
    bOk := TRUE;                                // 计算有效
    {F} := rEnergyKWh;                          // 返回单位能耗
""",
    "0.0 if (rCp<=0.0 or rLatent<0.0 or rTmelt<=rTin or rEff<=0.0 or rEff>100.0) else (rCp*(rTmelt-rTin)+rLatent)/(rEff*0.01)*1000.0/3600.0",
    locs=[("rHeat", "REAL", "显热与潜热 kJ/kg"), ("rNet", "REAL", "折算输入热 kJ/kg")],
)

# ---------------- c14 联合收割机籽粒损失率 ----------------
c14 = F(
    [("rFeedRate", "REAL", "籽粒喂入量 kg/s"), ("rThreshLoss", "REAL", "脱粒清选损失 kg/s"),
     ("rHeaderLoss", "REAL", "割台损失 kg/s")],
    [("rLossTotalPct", "REAL", "总损失率 %"), ("rThreshPct", "REAL", "脱粒清选损失率 %"), OK],
    """    rLossTotalPct := 0.0;                       // 总损失率默认清零
    rThreshPct := 0.0;                          // 脱粒损失率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rFeedRate <= 0.0 THEN                     // 喂入量必须为正
        RETURN;                                 // 空机不计损失率
    END_IF;
    IF (rThreshLoss < 0.0) OR (rHeaderLoss < 0.0) THEN    // 损失量不得为负
        RETURN;                                 // 传感器异常返回
    END_IF;
    IF (rThreshLoss + rHeaderLoss) > rFeedRate THEN       // 损失大于喂入属不可能
        RETURN;                                 // 拒绝 >100% 损失率
    END_IF;
    rThreshPct := rThreshLoss / rFeedRate * 100.0;        // 脱粒清选段损失率
    rLossTotalPct := (rThreshLoss + rHeaderLoss) / rFeedRate * 100.0;  // 含割台总损失率
    bOk := TRUE;                                // 计算有效
    {F} := rLossTotalPct;                       // 返回总损失率
""",
    "0.0 if (rFeedRate<=0.0 or rThreshLoss<0.0 or rHeaderLoss<0.0 or (rThreshLoss+rHeaderLoss)>rFeedRate) else (rThreshLoss+rHeaderLoss)/rFeedRate*100.0",
)

# ---------------- d01 在线最小二乘斜率（n/Σx/Σy/Σxx/Σxy → 斜率） ----------------
d01 = F(
    [("rN", "REAL", "样本点数"), ("rSx", "REAL", "sum(x)"), ("rSy", "REAL", "sum(y)"),
     ("rSxx", "REAL", "sum(x*x)"), ("rSxy", "REAL", "sum(x*y)")],
    [("rSlope", "REAL", "最小二乘斜率"), ("rIntercept", "REAL", "最小二乘截距"), OK],
    """    rSlope := 0.0;                              // 斜率默认清零
    rIntercept := 0.0;                          // 截距默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rN < 2.0 THEN                             // 至少两点才可拟合
        RETURN;                                 // 样本不足返回
    END_IF;
    rDen := rN * rSxx - rSx * rSx;               // 正规方程分母
    IF ABS(rDen) < 1.0E-12 THEN                  // 分母近零即 x 全同
        RETURN;                                 // 不出无穷斜率
    END_IF;
    rSlope := (rN * rSxy - rSx * rSy) / rDen;    // 正规方程解
    rIntercept := (rSy - rSlope * rSx) / rN;     // 过均值点反解截距
    bOk := TRUE;                                // 计算有效
    {F} := rSlope;                              // 返回斜率
""",
    "0.0 if (rN<2.0 or abs(rN*rSxx-rSx*rSx)<1.0e-12) else (rN*rSxy-rSx*rSy)/(rN*rSxx-rSx*rSx)",
    locs=[("rDen", "REAL", "正规方程分母")],
)

# ---------------- d02 数字输入去抖到达阈值所需时间（一阶 RC 反解） ----------------
d02 = F(
    [("rTauMs", "REAL", "滤波时间常数 ms"), ("rThreshPct", "REAL", "判定阈值占终值 %")],
    [("rStableMs", "REAL", "到达阈值所需时间 ms"), ("rScanCount", "DINT", "10ms 扫描下所需扫描数"), OK],
    """    rStableMs := 0.0;                           // 稳定时间默认清零
    rScanCount := 0;                            // 扫描数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rTauMs <= 0.0 THEN                        // 时间常数必须为正
        RETURN;                                 // 无滤波则无延迟
    END_IF;
    IF (rThreshPct <= 0.0) OR (rThreshPct >= 100.0) THEN  // 阈值须在 (0,100)
        RETURN;                                 // 端点无有限解
    END_IF;
    rStableMs := -rTauMs * LN(1.0 - rThreshPct * 0.01);   // 一阶响应反解 -tau*ln(1-y/x)
    rScanCount := CEIL(rStableMs / 10.0);        // 折 10 ms 扫描周期向上取整
    bOk := TRUE;                                // 计算有效
    {F} := rStableMs;                           // 返回稳定时间
""",
    "0.0 if (rTauMs<=0.0 or rThreshPct<=0.0 or rThreshPct>=100.0) else -rTauMs*math.log(1.0-rThreshPct*0.01)",
)

# ---------------- d03 看门狗心跳超时阈值（含抖动裕度） ----------------
d03 = F(
    [("rPeriodMs", "REAL", "心跳标称周期 ms"), ("rMissAllowed", "REAL", "允许丢失帧数"),
     ("rJitterPct", "REAL", "周期抖动 %")],
    [("rTimeoutMs", "REAL", "超时判定阈值 ms"), ("rMarginMs", "REAL", "抖动裕度 ms"), OK],
    """    rTimeoutMs := 0.0;                          // 超时阈值默认清零
    rMarginMs := 0.0;                           // 抖动裕度默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rPeriodMs <= 0.0 THEN                     // 周期必须为正
        RETURN;                                 // 无周期不可判超时
    END_IF;
    IF (rMissAllowed < 0.0) OR (rJitterPct < 0.0) THEN    // 丢帧数与抖动不得为负
        RETURN;                                 // 参数非法返回
    END_IF;
    IF rJitterPct >= 100.0 THEN                  // 抖动超过一倍周期属异常配置
        RETURN;                                 // 拒绝配置错误
    END_IF;
    rMarginMs := rPeriodMs * rJitterPct * 0.01;   // 单周期最大抖动
    rTimeoutMs := rPeriodMs * (rMissAllowed + 1.0) + rMarginMs;  // 丢帧窗口加裕度
    bOk := TRUE;                                // 计算有效
    {F} := rTimeoutMs;                          // 返回超时阈值
""",
    "0.0 if (rPeriodMs<=0.0 or rMissAllowed<0.0 or rJitterPct<0.0 or rJitterPct>=100.0) else rPeriodMs*(rMissAllowed+1.0)+rPeriodMs*rJitterPct*0.01",
)

# ---------------- d04 峰值保持器单步衰减与回落时间 ----------------
d04 = F(
    [("rPeak", "REAL", "当前保持峰值"), ("rNow", "REAL", "当前实际值"),
     ("rTauS", "REAL", "释放时间常数 s"), ("rDtMs", "REAL", "扫描周期 ms")],
    [("rStepDrop", "REAL", "单扫描衰减量"), ("rSettleS", "REAL", "回落至 2% 带内时间 s"), OK],
    """    rStepDrop := 0.0;                           // 单步衰减默认清零
    rSettleS := 0.0;                            // 回落时间默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rPeak <= 0.0) OR (rTauS <= 0.0) THEN     // 峰值与时间常数必须为正
        RETURN;                                 // 无保持量可释放
    END_IF;
    IF rDtMs <= 0.0 THEN                         // 扫描周期非正
        RETURN;                                 // 无法离散化
    END_IF;
    IF rNow >= rPeak THEN                        // 实际值已达峰值
        RETURN;                                 // 无需释放，保持不动
    END_IF;
    rGap := rPeak - rNow;                        // 待释放差量
    rStepDrop := rGap * rDtMs * 0.001 / rTauS;   // 一阶释放单步差分
    rSettleS := rTauS * LN(rGap / (0.02 * rPeak));  // 指数衰减到 2% 峰值带
    bOk := TRUE;                                // 计算有效
    {F} := rStepDrop;                           // 返回单步衰减
""",
    "0.0 if (rPeak<=0.0 or rTauS<=0.0 or rDtMs<=0.0 or rNow>=rPeak) else (rPeak-rNow)*rDtMs*0.001/rTauS",
    locs=[("rGap", "REAL", "待释放差量")],
)

# ---------------- d05 3x3 行列式（矩阵法判可逆） ----------------
d05 = F(
    [("rA11", "REAL", "a11"), ("rA12", "REAL", "a12"), ("rA13", "REAL", "a13"),
     ("rA21", "REAL", "a21"), ("rA22", "REAL", "a22"), ("rA23", "REAL", "a23"),
     ("rA31", "REAL", "a31"), ("rA32", "REAL", "a32"), ("rA33", "REAL", "a33")],
    [("rDet", "REAL", "行列式值"), ("rScale", "REAL", "元素绝对值和（量级参照）"), OK],
    """    rDet := 0.0;                                // 行列式默认清零
    rScale := 0.0;                              // 量级参照默认清零
    bOk := FALSE;                               // 默认数据无效
    rScale := ABS(rA11) + ABS(rA12) + ABS(rA13) + ABS(rA21) + ABS(rA22)
        + ABS(rA23) + ABS(rA31) + ABS(rA32) + ABS(rA33);   // 九元素绝对值之和
    IF rScale <= 0.0 THEN                        // 全零矩阵
        RETURN;                                 // 行列式必为零
    END_IF;
    rDet := rA11 * (rA22 * rA33 - rA23 * rA32)
        - rA12 * (rA21 * rA33 - rA23 * rA31)
        + rA13 * (rA21 * rA32 - rA22 * rA31);    // 对角线展开
    bOk := TRUE;                                // 计算有效
    {F} := rDet;                                // 返回行列式
""",
    "0.0 if (abs(rA11)+abs(rA12)+abs(rA13)+abs(rA21)+abs(rA22)+abs(rA23)+abs(rA31)+abs(rA32)+abs(rA33))<=0.0 else rA11*(rA22*rA33-rA23*rA32)-rA12*(rA21*rA33-rA23*rA31)+rA13*(rA21*rA32-rA22*rA31)",
)

# ---------------- d06 RK4 单步推进（动态仿真积分核） ----------------
d06 = F(
    [("rX0", "REAL", "本步起点状态"), ("rDt", "REAL", "积分步长 s"),
     ("rK1", "REAL", "段首斜率 1/s"), ("rK2", "REAL", "半步斜率 1/s"),
     ("rK3", "REAL", "半步斜率（二） 1/s"), ("rK4", "REAL", "段末斜率 1/s")],
    [("rX1", "REAL", "本步终点状态"), ("rGain", "REAL", "步长增益 s"), OK],
    """    rX1 := 0.0;                                 // 终点状态默认清零
    rGain := 0.0;                               // 步长增益默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rDt <= 0.0 THEN                           // 步长必须为正
        RETURN;                                 // 零步长不推进
    END_IF;
    IF rDt > 3600.0 THEN                         // 步长超一小时属配置错误
        RETURN;                                 // 拒绝粗步长积分
    END_IF;
    rGain := rDt / 6.0;                          // RK4 加权系数
    rX1 := rX0 + rGain * (rK1 + 2.0 * rK2 + 2.0 * rK3 + rK4);   // 四阶加权推进
    bOk := TRUE;                                // 计算有效
    {F} := rX1;                                 // 返回终点状态
""",
    "0.0 if (rDt<=0.0 or rDt>3600.0) else rX0+rDt/6.0*(rK1+2.0*rK2+2.0*rK3+rK4)",
)

FAMS = dict(c01=c01, c02=c02, c03=c03, c04=c04, c05=c05, c06=c06, c07=c07,
            c08=c08, c09=c09, c10=c10, c11=c11, c12=c12, c13=c13, c14=c14,
            d01=d01, d02=d02, d03=d03, d04=d04, d05=d05, d06=d06)
