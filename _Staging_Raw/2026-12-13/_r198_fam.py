# -*- coding: utf-8 -*-
"""R198 公式族（20 族，全新语义；与 R188~R197 已开域零重叠）。

沿用 _r197_fam 约定：body 每行必带同行 // 注释；除法一律前置零闸；
π 写字面量 3.14159265；py 为闭式第二实现，供 emit 回代验收向量，禁手写数字。
编译器已踩坑规避：不用 MOD() 函数式前缀；不用 ** 运算符；REAL/DINT 显式转换；
不使用 ACOS/ASIN（stub 未声明）；EXPT 指数保持 REAL；比较链用 ELSIF。

撞名处置（R198 首轮 L3 命中 8 处，逐条处理）：
  c01 铝电解阳极效应域已被 FC_DL_AluCellAnodeEffectVolt 占 → 改「直流/交流电耗」量纲；
  c03 二冷比水量已被 FC_DL_ContinuousCastSecWaterCalc 占 → 改「凝固终点/冶金长度」；
  c06 浮选回收率已被 FC_DL_KclFlotationRecoveryCalc 占 → 改「浮选时间/药剂单耗」；
  c09 膜通量已被 FC_DL_MembraneFluxTmpChk 占 → 改「反渗透回收率/浓水含盐」；
  c14 堆垛机能力已被 FC_DL_AsrsStackerCapacityCalc 占 → 改「AGV 台数配置」；
  d02 移动回归斜率已被 FC_DL_MovingRegressionSlopeCalc 占 → 改「CUSUM 累积和」；
  d03 与 FC_DL_SilPfdAvgCalc 仅标签重叠，SFF 与 PFDavg 为不同量 → 换具体标签保留；
  d06 描述函数已被 FC_DL_ValveStictionDescribingFn 占 → 改「离散化极点比较」。
"""
import _r183_fam as FM


def F(ins, outs, body, py, locs=(), ret="REAL", deps=None):
    return dict(ins=ins, outs=outs, body=body, py=py, locs=list(locs), ret=ret, deps=deps)


OK = ("bOk", "BOOL", "计算有效（FALSE = 输入越界或工况不成立）")

# ================= c01 铝电解槽直流与交流电耗 =================
c01 = F(
    [("rV", "REAL", "槽电压 V"), ("rCe", "REAL", "电流效率 %"),
     ("rRect", "REAL", "整流效率 %"), ("rLine", "REAL", "系列电流 kA"),
     ("rCells", "REAL", "系列槽数")],
    [("rDc", "REAL", "吨铝直流电耗 kWh/t"), ("rAc", "REAL", "吨铝交流电耗 kWh/t"),
     ("rPtot", "REAL", "系列直流功率 MW"), OK],
    """    rDc := 0.0;                                 // 直流电耗默认清零
    rAc := 0.0;                                 // 交流电耗默认清零
    rPtot := 0.0;                               // 系列功率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rV <= 0.0) OR (rCe <= 0.0) THEN         // 槽电压与电流效率须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF rCe > 100.0 THEN                         // 电流效率不可能超过 100%
        RETURN;                                 // 效率越界出口
    END_IF;
    IF (rRect <= 0.0) OR (rRect > 100.0) THEN   // 整流效率须落在 (0,100]
        RETURN;                                 // 整流参数异常出口
    END_IF;
    IF (rLine <= 0.0) OR (rCells <= 0.0) THEN   // 系列电流与槽数须为正
        RETURN;                                 // 系列参数异常出口
    END_IF;
    rAlEq := 2979.7;                            // 1 t 铝理论电量 kA·h（电化当量折算）
    rDc := rAlEq * rV / (rCe / 100.0);          // 直流电耗＝理论电量×槽电压/电流效率
    rAc := rDc / (rRect / 100.0);               // 交流电耗＝直流电耗/整流效率
    rPtot := rLine * rV * rCells / 1000.0;      // 系列功率＝kA×V×槽数折 MW
    bOk := TRUE;                                // 计算有效
    {F} := rDc;                                 // 返回主值：直流电耗
""",
    "0.0 if (rV<=0.0 or rCe<=0.0 or rCe>100.0 or rRect<=0.0 or rRect>100.0 or rLine<=0.0 or rCells<=0.0) else (2979.7*rV/(rCe/100.0))",
    locs=[("rAlEq", "REAL", "1 t 铝理论电量 kA·h")],
)

# ================= c02 高炉焦比燃料比与风耗 =================
c02 = F(
    [("rCoke", "REAL", "焦炭消耗 t/d"), ("rCoal", "REAL", "喷吹煤粉 t/d"),
     ("rIron", "REAL", "日产铁水 t/d"), ("rHot", "REAL", "热风量 Nm3/min"),
     ("rO2", "REAL", "鼓风富氧率 %")],
    [("rCokeRate", "REAL", "焦比 kg/t"), ("rFuelRate", "REAL", "燃料比 kg/t"),
     ("rBlast", "REAL", "风耗 Nm3/t"), OK],
    """    rCokeRate := 0.0;                           // 焦比默认清零
    rFuelRate := 0.0;                           // 燃料比默认清零
    rBlast := 0.0;                              // 风耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rCoke < 0.0) OR (rCoal < 0.0) THEN      // 燃料消耗不可为负
        RETURN;                                 // 燃料计量异常出口
    END_IF;
    IF rIron <= 0.0 THEN                        // 产铁量须为正
        RETURN;                                 // 产量异常出口
    END_IF;
    IF (rHot < 0.0) OR (rO2 < 0.0) THEN         // 风量与富氧率不可为负
        RETURN;                                 // 鼓风参数异常出口
    END_IF;
    rCokeRate := rCoke * 1000.0 / rIron;        // 焦比＝焦炭 kg/铁 t
    rFuelRate := (rCoke + rCoal) * 1000.0 / rIron;   // 燃料比＝(焦+煤) kg/铁 t
    rBlast := rHot * 1440.0 / rIron;            // 风耗＝分钟风量×1440/日产铁
    bOk := TRUE;                                // 计算有效
    {F} := rCokeRate;                           // 返回主值：焦比
""",
    "0.0 if (rCoke<0.0 or rCoal<0.0 or rIron<=0.0 or rHot<0.0 or rO2<0.0) else (rCoke*1000.0/rIron)",
)

# ================= c03 连铸坯凝固终点与坯壳厚度 =================
c03 = F(
    [("rThick", "REAL", "铸坯厚度 mm"), ("rV", "REAL", "拉速 m/min"),
     ("rK", "REAL", "凝固系数 mm/min^0.5"), ("rTm", "REAL", "结晶器停留时间 min")],
    [("rTime", "REAL", "完全凝固时间 min"), ("rLen", "REAL", "冶金长度 m"),
     ("rShell", "REAL", "结晶器出口坯壳厚度 mm"), OK],
    """    rTime := 0.0;                               // 凝固时间默认清零
    rLen := 0.0;                                // 冶金长度默认清零
    rShell := 0.0;                              // 坯壳厚度默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rThick <= 0.0) OR (rV <= 0.0) THEN      // 坯厚与拉速须为正
        RETURN;                                 // 工况异常出口
    END_IF;
    IF rK <= 0.0 THEN                           // 凝固系数须为正
        RETURN;                                 // 物性异常出口
    END_IF;
    IF rTm <= 0.0 THEN                          // 结晶器停留时间须为正
        RETURN;                                 // 时间异常出口
    END_IF;
    rHalf := rThick / 2.0;                      // 坯壳需生长至半厚
    rTime := (rHalf / rK) * (rHalf / rK);       // 由 d=K√t 反解完全凝固时间
    rLen := rV * rTime;                         // 冶金长度＝拉速×凝固时间
    rShell := rK * SQRT(rTm);                   // 结晶器出口坯壳厚度
    bOk := TRUE;                                // 计算有效
    {F} := rLen;                                // 返回主值：冶金长度
""",
    "0.0 if (rThick<=0.0 or rV<=0.0 or rK<=0.0 or rTm<=0.0) else (rV*((rThick/2.0/rK)*(rThick/2.0/rK)))",
    locs=[("rHalf", "REAL", "坯壳目标生长厚度 mm")],
)

# ================= c04 转炉供氧强度与吹炼时间 =================
c04 = F(
    [("rHeat", "REAL", "铁水装入量 t"), ("rO2", "REAL", "供氧流量 Nm3/h"),
     ("rC", "REAL", "铁水含碳 %"), ("rTarget", "REAL", "终点碳 %")],
    [("rIntensity", "REAL", "供氧强度 Nm3/(t·min)"), ("rTime", "REAL", "吹炼时间 min"),
     ("rO2Tot", "REAL", "脱碳氧耗 Nm3"), OK],
    """    rIntensity := 0.0;                          // 供氧强度默认清零
    rTime := 0.0;                               // 吹炼时间默认清零
    rO2Tot := 0.0;                              // 氧耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rHeat <= 0.0) OR (rO2 <= 0.0) THEN      // 装入量与氧流量须为正
        RETURN;                                 // 工况异常出口
    END_IF;
    IF (rC >= 100.0) OR (rTarget < 0.0) THEN    // 含碳量须在合理区间
        RETURN;                                 // 成分异常出口
    END_IF;
    IF rTarget >= rC THEN                       // 终点碳必须低于初始碳
        RETURN;                                 // 无脱碳任务出口
    END_IF;
    rO2Tot := rHeat * (rC - rTarget) / 100.0 * 1000.0 * 0.933;   // 脱碳量×0.933 Nm3 O2/kg C
    rTime := rO2Tot / rO2 * 60.0;               // 吹炼时间＝氧耗/流量折分钟
    rIntensity := rO2 / 60.0 / rHeat;           // 供氧强度＝Nm3/min 对 t
    bOk := TRUE;                                // 计算有效
    {F} := rIntensity;                          // 返回主值：供氧强度
""",
    "0.0 if (rHeat<=0.0 or rO2<=0.0 or rC>=100.0 or rTarget<0.0 or rTarget>=rC) else (rO2/60.0/rHeat)",
)

# ================= c05 球磨机充填率与临界转速比 =================
c05 = F(
    [("rD", "REAL", "磨机有效内径 m"), ("rL", "REAL", "磨机有效长度 m"),
     ("rBall", "REAL", "装球量 t"), ("rRhoB", "REAL", "钢球堆密度 t/m3"),
     ("rN", "REAL", "工作转速 r/min")],
    [("rFill", "REAL", "充填率 %"), ("rNc", "REAL", "临界转速 r/min"),
     ("rRatio", "REAL", "工作转速比 %"), OK],
    """    rFill := 0.0;                               // 充填率默认清零
    rNc := 0.0;                                 // 临界转速默认清零
    rRatio := 0.0;                              // 转速比默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rD <= 0.0) OR (rL <= 0.0) THEN          // 几何尺寸须为正
        RETURN;                                 // 几何异常出口
    END_IF;
    IF (rBall < 0.0) OR (rRhoB <= 0.0) THEN     // 装球量与堆密度须合理
        RETURN;                                 // 装球异常出口
    END_IF;
    IF rN <= 0.0 THEN                           // 工作转速须为正
        RETURN;                                 // 转速异常出口
    END_IF;
    rNc := 42.3 / SQRT(rD);                     // 临界转速经验式 42.3/√D
    rVol := 3.14159265 * (rD / 2.0) * (rD / 2.0) * rL;   // 磨机有效容积 m3
    IF rVol <= 0.0 THEN                         // 容积非正无法求充填率
        RETURN;                                 // 除零保护出口
    END_IF;
    rFill := rBall / rRhoB / rVol * 100.0;      // 充填率＝钢球体积/磨机容积
    rRatio := rN / rNc * 100.0;                 // 转速比＝工作转速/临界转速
    bOk := TRUE;                                // 计算有效
    {F} := rFill;                               // 返回主值：充填率
""",
    "0.0 if (rD<=0.0 or rL<=0.0 or rBall<0.0 or rRhoB<=0.0 or rN<=0.0) else (rBall/rRhoB/(3.14159265*(rD/2.0)*(rD/2.0)*rL)*100.0)",
    locs=[("rVol", "REAL", "磨机有效容积 m3")],
)

# ================= c06 浮选时间与药剂单耗 =================
c06 = F(
    [("rV", "REAL", "浮选机总有效容积 m3"), ("rQ", "REAL", "给矿量 t/h"),
     ("rRho", "REAL", "矿浆密度 t/m3"), ("rReag", "REAL", "药剂添加量 kg/h")],
    [("rTime", "REAL", "浮选时间 min"), ("rDose", "REAL", "药剂单耗 g/t"),
     ("rPulp", "REAL", "矿浆体积流量 m3/h"), OK],
    """    rTime := 0.0;                               // 浮选时间默认清零
    rDose := 0.0;                               // 药剂单耗默认清零
    rPulp := 0.0;                               // 矿浆流量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rV <= 0.0) OR (rQ <= 0.0) THEN          // 容积与给矿量须为正
        RETURN;                                 // 工况异常出口
    END_IF;
    IF (rRho <= 0.0) OR (rReag < 0.0) THEN      // 矿浆密度须正、药量不可负
        RETURN;                                 // 物性异常出口
    END_IF;
    rPulp := rQ / rRho;                         // 矿浆体积流量＝质量流量/密度
    IF rPulp <= 0.0 THEN                        // 流量非正无法求时间
        RETURN;                                 // 除零保护出口
    END_IF;
    rTime := rV / rPulp * 60.0;                 // 浮选时间＝有效容积/流量折分钟
    rDose := rReag * 1000.0 / rQ;               // 药剂单耗＝kg/h 折 g 对给矿 t
    bOk := TRUE;                                // 计算有效
    {F} := rTime;                               // 返回主值：浮选时间
""",
    "0.0 if (rV<=0.0 or rQ<=0.0 or rRho<=0.0 or rReag<0.0 or (rQ/rRho)<=0.0) else (rV/(rQ/rRho)*60.0)",
)

# ================= c07 陶瓷辊道窑烧成热耗 =================
c07 = F(
    [("rProd", "REAL", "日产量 m2/d"), ("rThick", "REAL", "坯体厚度 mm"),
     ("rRho", "REAL", "坯体体积密度 kg/m3"), ("rGas", "REAL", "燃气耗量 Nm3/h"),
     ("rLhv", "REAL", "燃气低位热值 MJ/Nm3")],
    [("rMass", "REAL", "小时出窑质量 kg/h"), ("rHeat", "REAL", "单位热耗 kJ/kg"),
     ("rPerM2", "REAL", "单位面积热耗 MJ/m2"), OK],
    """    rMass := 0.0;                               // 小时出窑质量默认清零
    rHeat := 0.0;                               // 单位热耗默认清零
    rPerM2 := 0.0;                              // 面积热耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rProd <= 0.0) OR (rThick <= 0.0) THEN   // 产量与厚度须为正
        RETURN;                                 // 产量异常出口
    END_IF;
    IF rRho <= 0.0 THEN                         // 密度须为正
        RETURN;                                 // 物性异常出口
    END_IF;
    IF (rGas <= 0.0) OR (rLhv <= 0.0) THEN      // 燃气量与热值须为正
        RETURN;                                 // 燃气异常出口
    END_IF;
    rMass := rProd / 24.0 * rThick / 1000.0 * rRho;   // 小时出窑质量 kg/h
    IF rMass <= 0.0 THEN                        // 质量非正无法求热耗
        RETURN;                                 // 除零保护出口
    END_IF;
    rHeat := rGas * rLhv * 1000.0 / rMass;      // 单位热耗＝MJ/h×1000/mass
    rPerM2 := rGas * rLhv * 24.0 / rProd;       // 单位面积热耗＝日燃气热量/日产量
    bOk := TRUE;                                // 计算有效
    {F} := rHeat;                               // 返回主值：单位热耗
""",
    "0.0 if (rProd<=0.0 or rThick<=0.0 or rRho<=0.0 or rGas<=0.0 or rLhv<=0.0 or (rProd/24.0*rThick/1000.0*rRho)<=0.0) else (rGas*rLhv*1000.0/(rProd/24.0*rThick/1000.0*rRho))",
)

# ================= c08 硫酸盐法蒸煮 H 因子与反算保温时间 =================
c08 = F(
    [("rT", "REAL", "蒸煮温度 ℃"), ("rTime", "REAL", "保温时间 min"),
     ("rT0", "REAL", "参考温度 ℃"), ("rK", "REAL", "温度系数 ℃"),
     ("rHtgt", "REAL", "目标 H 因子")],
    [("rRate", "REAL", "相对反应速率"), ("rH", "REAL", "实际 H 因子"),
     ("rTimeNeed", "REAL", "达目标所需保温时间 min"), OK],
    """    rRate := 0.0;                               // 相对速率默认清零
    rH := 0.0;                                  // H 因子默认清零
    rTimeNeed := 0.0;                           // 目标时间默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rT <= 0.0 THEN                           // 蒸煮温度须为正
        RETURN;                                 // 温度异常出口
    END_IF;
    IF rTime <= 0.0 THEN                        // 保温时间须为正
        RETURN;                                 // 时间异常出口
    END_IF;
    IF rK <= 0.0 THEN                           // 温度系数须为正
        RETURN;                                 // 系数异常出口
    END_IF;
    IF rHtgt <= 0.0 THEN                        // 目标 H 因子须为正
        RETURN;                                 // 目标异常出口
    END_IF;
    rRate := EXP((rT - rT0) / rK);              // Vroom 式相对反应速率
    rH := rRate * rTime;                        // H 因子＝速率×保温时间（恒温近似）
    rTimeNeed := rHtgt / rRate;                 // 反算达目标所需保温时间
    bOk := TRUE;                                // 计算有效
    {F} := rH;                                  // 返回主值：H 因子
""",
    "0.0 if (rT<=0.0 or rTime<=0.0 or rK<=0.0 or rHtgt<=0.0) else (math.exp((rT-rT0)/rK)*rTime)",
)

# ================= c09 反渗透回收率与浓水含盐 =================
c09 = F(
    [("rQf", "REAL", "进水流量 m3/h"), ("rQp", "REAL", "产水流量 m3/h"),
     ("rCf", "REAL", "进水含盐量 mg/L"), ("rA", "REAL", "膜总面积 m2"),
     ("rP", "REAL", "平均操作压力 bar")],
    [("rRec", "REAL", "回收率 %"), ("rCc", "REAL", "浓水含盐量 mg/L"),
     ("rFlux", "REAL", "平均通量 L/(m2·h)"), OK],
    """    rRec := 0.0;                                // 回收率默认清零
    rCc := 0.0;                                 // 浓水含盐默认清零
    rFlux := 0.0;                               // 通量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQf <= 0.0) OR (rQp <= 0.0) THEN        // 进水与产水量须为正
        RETURN;                                 // 水量异常出口
    END_IF;
    IF rQp >= rQf THEN                          // 产水量必须小于进水
        RETURN;                                 // 物料守恒不成立出口
    END_IF;
    IF (rCf <= 0.0) OR (rA <= 0.0) THEN         // 含盐量与面积须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF rP <= 0.0 THEN                           // 操作压力须为正
        RETURN;                                 // 压差异常出口
    END_IF;
    rQc := rQf - rQp;                           // 浓水流量 m3/h
    rRec := rQp / rQf * 100.0;                  // 回收率＝产水/进水
    rCc := rCf * rQf / rQc;                     // 盐量守恒反算浓水含盐
    rFlux := rQp * 1000.0 / rA;                 // 通量＝产水 m3/h 折 L 对面积
    bOk := TRUE;                                // 计算有效
    {F} := rRec;                                // 返回主值：回收率
""",
    "0.0 if (rQf<=0.0 or rQp<=0.0 or rQp>=rQf or rCf<=0.0 or rA<=0.0 or rP<=0.0) else (rQp/rQf*100.0)",
    locs=[("rQc", "REAL", "浓水流量 m3/h")],
)

# ================= c10 天然气节流温降与水合物裕度 =================
c10 = F(
    [("rP1", "REAL", "节流前压力 MPa"), ("rP2", "REAL", "节流后压力 MPa"),
     ("rT1", "REAL", "节流前温度 ℃"), ("rMu", "REAL", "焦耳-汤姆逊系数 K/MPa"),
     ("rHyd", "REAL", "水合物生成温度 ℃")],
    [("rDrop", "REAL", "节流温降 K"), ("rT2", "REAL", "节流后温度 ℃"),
     ("rMargin", "REAL", "距水合物温度裕度 K"), OK],
    """    rDrop := 0.0;                               // 温降默认清零
    rT2 := 0.0;                                 // 节流后温度默认清零
    rMargin := 0.0;                             // 裕度默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rP1 <= 0.0) OR (rP2 <= 0.0) THEN        // 压力须为正
        RETURN;                                 // 压力异常出口
    END_IF;
    IF rP2 > rP1 THEN                           // 节流必须降压
        RETURN;                                 // 压升不属节流出口
    END_IF;
    IF rMu <= 0.0 THEN                          // 节流系数须为正
        RETURN;                                 // 系数异常出口
    END_IF;
    rDrop := rMu * (rP1 - rP2);                 // 温降＝系数×压差
    rT2 := rT1 - rDrop;                         // 节流后温度
    rMargin := rT2 - rHyd;                      // 距水合物生成温度裕度
    bOk := TRUE;                                // 计算有效
    {F} := rDrop;                               // 返回主值：节流温降
""",
    "0.0 if (rP1<=0.0 or rP2<=0.0 or rP2>rP1 or rMu<=0.0) else (rMu*(rP1-rP2))",
)

# ================= c11 抽油机理论排量与泵效 =================
c11 = F(
    [("rD", "REAL", "抽油泵径 mm"), ("rS", "REAL", "冲程 m"),
     ("rN", "REAL", "冲次 1/min"), ("rQ", "REAL", "实际产液 m3/d"),
     ("rFill", "REAL", "充满系数 %")],
    [("rQt", "REAL", "理论排量 m3/d"), ("rEff", "REAL", "泵效 %"),
     ("rQfill", "REAL", "充满条件排量 m3/d"), OK],
    """    rQt := 0.0;                                 // 理论排量默认清零
    rEff := 0.0;                                // 泵效默认清零
    rQfill := 0.0;                              // 充满排量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rD <= 0.0) OR (rS <= 0.0) OR (rN <= 0.0) THEN   // 泵径/冲程/冲次须为正
        RETURN;                                 // 机采参数异常出口
    END_IF;
    IF rQ < 0.0 THEN                            // 实际产液不可为负
        RETURN;                                 // 计量异常出口
    END_IF;
    IF (rFill < 0.0) OR (rFill > 100.0) THEN    // 充满系数须在 [0,100]
        RETURN;                                 // 系数异常出口
    END_IF;
    rAr := 3.14159265 / 4.0 * (rD / 1000.0) * (rD / 1000.0);   // 泵截面积 m2
    rQt := rAr * rS * rN * 1440.0;              // 理论排量＝面积×冲程×冲次×1440
    IF rQt <= 0.0 THEN                          // 理论排量非正无法求泵效
        RETURN;                                 // 除零保护出口
    END_IF;
    rEff := rQ / rQt * 100.0;                   // 泵效＝实际/理论
    rQfill := rQt * rFill / 100.0;              // 充满条件下的排量
    bOk := TRUE;                                // 计算有效
    {F} := rQt;                                 // 返回主值：理论排量
""",
    "0.0 if (rD<=0.0 or rS<=0.0 or rN<=0.0 or rQ<0.0 or rFill<0.0 or rFill>100.0) else (3.14159265/4.0*(rD/1000.0)*(rD/1000.0)*rS*rN*1440.0)",
    locs=[("rAr", "REAL", "泵截面积 m2")],
)

# ================= c12 矿井通风等积孔与风阻 =================
c12 = F(
    [("rQ", "REAL", "矿井总风量 m3/s"), ("rH", "REAL", "通风负压 Pa"),
     ("rEta", "REAL", "风机静压效率 %")],
    [("rA", "REAL", "等积孔 m2"), ("rR", "REAL", "风阻 N·s2/m8"),
     ("rPow", "REAL", "通风轴功率 kW"), OK],
    """    rA := 0.0;                                  // 等积孔默认清零
    rR := 0.0;                                  // 风阻默认清零
    rPow := 0.0;                                // 功率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rH <= 0.0) THEN          // 风量与负压须为正
        RETURN;                                 // 通风参数异常出口
    END_IF;
    IF (rEta <= 0.0) OR (rEta > 100.0) THEN     // 效率须在 (0,100]
        RETURN;                                 // 效率异常出口
    END_IF;
    rA := 1.19 * rQ / SQRT(rH);                 // 等积孔＝1.19Q/√H
    rR := rH / (rQ * rQ);                       // 风阻＝负压/风量平方
    rPow := rH * rQ / 1000.0 / (rEta / 100.0);  // 轴功率＝负压×风量/效率
    bOk := TRUE;                                // 计算有效
    {F} := rA;                                  // 返回主值：等积孔
""",
    "0.0 if (rQ<=0.0 or rH<=0.0 or rEta<=0.0 or rEta>100.0) else (1.19*rQ/math.sqrt(rH))",
)

# ================= c13 电梯平衡系数与不平衡载荷 =================
c13 = F(
    [("rQ", "REAL", "额定载重 kg"), ("rCar", "REAL", "轿厢自重 kg"),
     ("rCw", "REAL", "对重总质量 kg"), ("rRope", "REAL", "随行电缆与补偿链折算 kg")],
    [("rBal", "REAL", "平衡系数"), ("rMax", "REAL", "最大不平衡载荷 kg"),
     ("rRated", "REAL", "额定载荷下不平衡 kg"), OK],
    """    rBal := 0.0;                                // 平衡系数默认清零
    rMax := 0.0;                                // 最大不平衡默认清零
    rRated := 0.0;                              // 额定不平衡默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rCar <= 0.0) THEN        // 载重与轿厢自重须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF (rCw <= 0.0) OR (rRope < 0.0) THEN       // 对重质量须为正
        RETURN;                                 // 对重异常出口
    END_IF;
    rBal := (rCw - rCar) / rQ;                  // 平衡系数＝(对重-轿厢)/额定载重
    rUp := rCar + rQ + rRope - rCw;             // 满载上行侧不平衡
    rDn := rCw - rCar - rRope;                  // 空载下行侧不平衡
    rRated := rCar + rQ - rCw;                  // 额定载荷不平衡（补偿链对称抵消）
    rMax := MAX(ABS(rUp), ABS(rDn));            // 两侧取绝对值最大
    bOk := TRUE;                                // 计算有效
    {F} := rBal;                                // 返回主值：平衡系数
""",
    "0.0 if (rQ<=0.0 or rCar<=0.0 or rCw<=0.0 or rRope<0.0) else ((rCw-rCar)/rQ)",
    locs=[("rUp", "REAL", "满载上行不平衡 kg"), ("rDn", "REAL", "空载下行不平衡 kg")],
)

# ================= c14 AGV 台数配置与节拍负荷 =================
c14 = F(
    [("rTrips", "REAL", "日搬运任务数"), ("rCycle", "REAL", "单次搬运循环时间 min"),
     ("rAvail", "REAL", "单台日可用时间 min"), ("rEff", "REAL", "单台有效作业率 %"),
     ("rCharge", "REAL", "充电占用比 %")],
    [("rNeed", "REAL", "所需 AGV 台数 台"), ("rCap", "REAL", "单台日能力 任务/台"),
     ("rUtil", "REAL", "实际负荷率 %"), OK],
    """    rNeed := 0.0;                               // 台数默认清零
    rCap := 0.0;                                // 单台能力默认清零
    rUtil := 0.0;                               // 负荷率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rTrips <= 0.0) OR (rCycle <= 0.0) THEN  // 任务数与循环时间须为正
        RETURN;                                 // 任务参数异常出口
    END_IF;
    IF rAvail <= 0.0 THEN                       // 日可用时间须为正
        RETURN;                                 // 时间参数异常出口
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 100.0) THEN     // 作业率须在 (0,100]
        RETURN;                                 // 作业率异常出口
    END_IF;
    IF (rCharge < 0.0) OR (rCharge >= 100.0) THEN   // 充电占用比须在 [0,100)
        RETURN;                                 // 占用比异常出口
    END_IF;
    rCap := rAvail / rCycle * rEff / 100.0 * (1.0 - rCharge / 100.0);   // 单台日能力
    IF rCap <= 0.0 THEN                         // 能力非正无法配置
        RETURN;                                 // 除零保护出口
    END_IF;
    rRaw := rTrips / rCap;                      // 连续台数需求
    rNeed := ROUND(rRaw);                       // 先四舍五入
    IF rNeed < rRaw THEN                        // 不足一台也须配一台
        rNeed := rNeed + 1.0;                   // 向上取整
    END_IF;
    IF rNeed < 1.0 THEN                         // 至少配一台
        rNeed := 1.0;                           // 下限钳位
    END_IF;
    rUtil := rTrips / (rNeed * rCap) * 100.0;   // 负荷率＝任务/配置能力
    bOk := TRUE;                                // 计算有效
    {F} := rNeed;                               // 返回主值：所需台数
""",
    "0.0 if (rTrips<=0.0 or rCycle<=0.0 or rAvail<=0.0 or rEff<=0.0 or rEff>100.0 or rCharge<0.0 or rCharge>=100.0 or (rAvail/rCycle*rEff/100.0*(1.0-rCharge/100.0))<=0.0) else (float(math.ceil(rTrips/(rAvail/rCycle*rEff/100.0*(1.0-rCharge/100.0)))))",
    locs=[("rRaw", "REAL", "连续台数需求")],
)

# ================= d01 二阶系统超调与调节时间 =================
d01 = F(
    [("rWn", "REAL", "自然频率 rad/s"), ("rZeta", "REAL", "阻尼比 0~1")],
    [("rMp", "REAL", "超调量 %"), ("rTp", "REAL", "峰值时间 s"),
     ("rTs", "REAL", "2% 调节时间 s"), OK],
    """    rMp := 0.0;                                 // 超调量默认清零
    rTp := 0.0;                                 // 峰值时间默认清零
    rTs := 0.0;                                 // 调节时间默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rWn <= 0.0 THEN                          // 自然频率须为正
        RETURN;                                 // 频率异常出口
    END_IF;
    IF (rZeta <= 0.0) OR (rZeta >= 1.0) THEN    // 欠阻尼条件 0<ζ<1
        RETURN;                                 // 阻尼异常出口
    END_IF;
    rRoot := SQRT(1.0 - rZeta * rZeta);         // √(1-ζ²) 阻尼振荡因子
    IF rRoot <= 0.0 THEN                        // 开方结果非正无法继续
        RETURN;                                 // 除零保护出口
    END_IF;
    rMp := EXP(-3.14159265 * rZeta / rRoot) * 100.0;   // 超调量＝100e^(-πζ/√(1-ζ²))
    rTp := 3.14159265 / (rWn * rRoot);          // 峰值时间＝π/(ωn√(1-ζ²))
    rTs := 4.0 / (rZeta * rWn);                 // 2% 调节时间≈4/(ζωn)
    bOk := TRUE;                                // 计算有效
    {F} := rMp;                                 // 返回主值：超调量
""",
    "0.0 if (rWn<=0.0 or rZeta<=0.0 or rZeta>=1.0 or math.sqrt(1.0-rZeta*rZeta)<=0.0) else (math.exp(-3.14159265*rZeta/math.sqrt(1.0-rZeta*rZeta))*100.0)",
    locs=[("rRoot", "REAL", "√(1-ζ²) 振荡因子")],
)

# ================= d02 CUSUM 累积和漂移报警 =================
d02 = F(
    [("rSp", "REAL", "上周期正向累积和"), ("rSm", "REAL", "上周期负向累积和"),
     ("rX", "REAL", "本周期测量值"), ("rMu0", "REAL", "目标均值"),
     ("rSigma", "REAL", "过程标准差"), ("rK", "REAL", "参考值系数（半偏移量）"),
     ("rH", "REAL", "决策界限系数")],
    [("rSpNew", "REAL", "本周期正向累积和"), ("rSmNew", "REAL", "本周期负向累积和"),
     ("bAlarm", "BOOL", "是否越过决策界限"), OK],
    """    rSpNew := 0.0;                              // 正向累积和默认清零
    rSmNew := 0.0;                              // 负向累积和默认清零
    bAlarm := FALSE;                            // 报警标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rSigma <= 0.0 THEN                       // 标准差须为正
        RETURN;                                 // 统计参数异常出口
    END_IF;
    IF (rK <= 0.0) OR (rH <= 0.0) THEN          // 参考值与界限系数须为正
        RETURN;                                 // 判据异常出口
    END_IF;
    IF (rSp < 0.0) OR (rSm < 0.0) THEN          // 累积和不可为负（单侧）
        RETURN;                                 // 状态异常出口
    END_IF;
    rDev := rX - rMu0;                          // 本周期对目标的偏差
    rSpNew := MAX(0.0, rSp + rDev - rK * rSigma);       // 正偏移累积，负值截零
    rSmNew := MAX(0.0, rSm - rDev - rK * rSigma);       // 负偏移累积，负值截零
    bAlarm := (rSpNew > rH * rSigma) OR (rSmNew > rH * rSigma);   // 越界即报警
    bOk := TRUE;                                // 计算有效
    {F} := rSpNew;                              // 返回主值：正向累积和
""",
    "0.0 if (rSigma<=0.0 or rK<=0.0 or rH<=0.0 or rSp<0.0 or rSm<0.0) else (max(0.0, rSp+(rX-rMu0)-rK*rSigma))",
    locs=[("rDev", "REAL", "对目标偏差")],
)

# ================= d03 安全失效分数与 SIL 可达等级 =================
d03 = F(
    [("rLs", "REAL", "安全失效 λS FIT"), ("rLdd", "REAL", "危险可测 λDD FIT"),
     ("rLdu", "REAL", "危险不可测 λDU FIT")],
    [("rSff", "REAL", "安全失效分数 %"), ("iSil", "INT", "可达 SIL 等级（Ⅰ型子系统 HFT=0）"),
     ("rLt", "REAL", "总失效率 FIT"), OK],
    """    rSff := 0.0;                                // 安全失效分数默认清零
    iSil := 0;                                  // SIL 等级默认无法评定
    rLt := 0.0;                                 // 总失效率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rLs < 0.0) OR (rLdd < 0.0) OR (rLdu < 0.0) THEN   // 失效率不可为负
        RETURN;                                 // 计量异常出口
    END_IF;
    rLt := rLs + rLdd + rLdu;                   // 总失效率求和
    IF rLt <= 0.0 THEN                          // 总失效率非正无法归一
        RETURN;                                 // 除零保护出口
    END_IF;
    rSff := (rLs + rLdd) / rLt * 100.0;         // 安全失效分数＝(λS+λDD)/λtotal
    IF rSff >= 99.0 THEN                        // ≥99% 满足 SIL4 门槛
        iSil := 4;                              // 判 SIL4
    ELSIF rSff >= 90.0 THEN                     // ≥90% 满足 SIL3 门槛
        iSil := 3;                              // 判 SIL3
    ELSIF rSff >= 60.0 THEN                     // ≥60% 满足 SIL2 门槛
        iSil := 2;                              // 判 SIL2
    ELSE                                        // 低于 60% 仅达 SIL1
        iSil := 1;                              // 判 SIL1
    END_IF;
    bOk := TRUE;                                // 计算有效
    {F} := rSff;                                // 返回主值：安全失效分数
""",
    "0.0 if (rLs<0.0 or rLdd<0.0 or rLdu<0.0 or (rLs+rLdd+rLdu)<=0.0) else ((rLs+rLdd)/(rLs+rLdd+rLdu)*100.0)",
)

# ================= d04 反应釜夹套换热面积校核 =================
d04 = F(
    [("rM", "REAL", "投料质量 kg"), ("rCp", "REAL", "物料比热 kJ/(kg·K)"),
     ("rT1", "REAL", "初温 ℃"), ("rT2", "REAL", "终温 ℃"),
     ("rTime", "REAL", "升温时间 min"), ("rK", "REAL", "总传热系数 W/(m2·K)"),
     ("rLMTD", "REAL", "对数平均温差 K")],
    [("rQ", "REAL", "平均热负荷 kW"), ("rArea", "REAL", "所需换热面积 m2"),
     ("rFlux", "REAL", "热流密度 W/m2"), OK],
    """    rQ := 0.0;                                  // 热负荷默认清零
    rArea := 0.0;                               // 换热面积默认清零
    rFlux := 0.0;                               // 热流密度默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rM <= 0.0) OR (rCp <= 0.0) THEN         // 投料质量与比热须为正
        RETURN;                                 // 物料参数异常出口
    END_IF;
    IF rTime <= 0.0 THEN                        // 升温时间须为正
        RETURN;                                 // 时间异常出口
    END_IF;
    IF rT2 <= rT1 THEN                          // 仅升温工况有正热负荷
        RETURN;                                 // 温升不成立出口
    END_IF;
    IF (rK <= 0.0) OR (rLMTD <= 0.0) THEN       // 传热系数与温差须为正
        RETURN;                                 // 传热参数异常出口
    END_IF;
    rQ := rM * rCp * (rT2 - rT1) / (rTime * 60.0);   // 热负荷 kJ/s 即 kW
    rArea := rQ * 1000.0 / (rK * rLMTD);        // 面积＝Q/(K·ΔT)，Q 折 W
    rFlux := rK * rLMTD;                        // 热流密度＝K·ΔT
    bOk := TRUE;                                // 计算有效
    {F} := rQ;                                  // 返回主值：热负荷
""",
    "0.0 if (rM<=0.0 or rCp<=0.0 or rTime<=0.0 or rT2<=rT1 or rK<=0.0 or rLMTD<=0.0) else (rM*rCp*(rT2-rT1)/(rTime*60.0))",
)

# ================= d05 布隆过滤器误判率与位数组规模 =================
d05 = F(
    [("rN", "REAL", "预期元素个数"), ("rM", "REAL", "位数组位数"),
     ("rK", "REAL", "哈希函数个数")],
    [("rFpr", "REAL", "误判率 %"), ("rBits", "REAL", "每元素占用位数"),
     ("rOptK", "REAL", "最优哈希函数个数"), OK],
    """    rFpr := 0.0;                                // 误判率默认清零
    rBits := 0.0;                               // 每元素位数默认清零
    rOptK := 0.0;                               // 最优哈希数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rN <= 0.0) OR (rM <= 0.0) OR (rK <= 0.0) THEN   // 三个规模参数须为正
        RETURN;                                 // 规模异常出口
    END_IF;
    rE := EXP(-(rK * rN) / rM);                 // 单比特仍为 0 的概率 e^(-kn/m)
    IF rE >= 1.0 THEN                           // 位数组过小则公式退化
        RETURN;                                 // 退化出口
    END_IF;
    rFpr := EXPT(1.0 - rE, rK) * 100.0;         // 误判率＝(1-e^(-kn/m))^k
    rBits := rM / rN;                           // 每元素位数 m/n
    rOptK := rM / rN * 0.6931472;               // 最优 k＝(m/n)·ln2
    bOk := TRUE;                                // 计算有效
    {F} := rFpr;                                // 返回主值：误判率
""",
    "0.0 if (rN<=0.0 or rM<=0.0 or rK<=0.0 or math.exp(-(rK*rN)/rM)>=1.0) else ((1.0-math.exp(-(rK*rN)/rM))**rK*100.0)",
    locs=[("rE", "REAL", "单比特为空概率")],
)

# ================= d06 离散化极点比较与稳定性判据 =================
d06 = F(
    [("rTau", "REAL", "一阶惯性时间常数 s"), ("rTs", "REAL", "采样周期 s")],
    [("rPE", "REAL", "精确离散极点"), ("rPF", "REAL", "前向欧拉极点"),
     ("rPT", "REAL", "双线性变换极点"), ("bFwdStable", "BOOL", "前向欧拉是否稳定"), OK],
    """    rPE := 0.0;                                 // 精确极点默认清零
    rPF := 0.0;                                 // 前向欧拉极点默认清零
    rPT := 0.0;                                 // 双线性极点默认清零
    bFwdStable := FALSE;                        // 稳定标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rTau <= 0.0) OR (rTs <= 0.0) THEN       // 时间常数与采样周期须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    rPE := EXP(-rTs / rTau);                    // 精确离散极点 e^(-Ts/τ)
    rPF := 1.0 - rTs / rTau;                    // 前向欧拉极点 1-Ts/τ
    rDen := 1.0 + rTs / (2.0 * rTau);           // 双线性分母 1+Ts/(2τ)
    IF rDen <= 0.0 THEN                         // 分母非正无法折算
        RETURN;                                 // 除零保护出口
    END_IF;
    rPT := (1.0 - rTs / (2.0 * rTau)) / rDen;   // 双线性极点（恒在单位圆内）
    bFwdStable := rPF > 0.0;                    // 前向欧拉稳定条件 Ts<2τ
    bOk := TRUE;                                // 计算有效
    {F} := rPE;                                 // 返回主值：精确极点
""",
    "0.0 if (rTau<=0.0 or rTs<=0.0 or (1.0+rTs/(2.0*rTau))<=0.0) else (math.exp(-rTs/rTau))",
    locs=[("rDen", "REAL", "双线性分母")],
)

FAMS_LOCAL = dict(c01=c01, c02=c02, c03=c03, c04=c04, c05=c05, c06=c06, c07=c07,
                  c08=c08, c09=c09, c10=c10, c11=c11, c12=c12, c13=c13, c14=c14,
                  d01=d01, d02=d02, d03=d03, d04=d04, d05=d05, d06=d06)
FM.FAMS.update(FAMS_LOCAL)
