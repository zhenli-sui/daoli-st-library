# -*- coding: utf-8 -*-
"""R190 C 段：虚拟场景 14 件（origin=scenario-synth）。
域选在尚未开过的：日化喷雾干燥 / 真空制盐 / 电除尘 Deutsch / 空分氧提取 /
SCR 氨逃逸 / 柴油发电机组比油耗 / 燃机热耗率 / 齿轮接触强度 / 机械密封 PV /
真空吸盘吸附力 / 钢轨温度力 / 电缆热稳定截面 / 冲裁力 / 输液滴速换算。
ST 体与 py 闭式同构；验收向量由 _r180_lib.emit 的 py 侧独立回代，禁手写。
"""
import sys

sys.path.insert(0, r"C:\Library\_tools")
import _r183_fam as FM

# ---- p01 喷雾干燥塔：蒸发水量与热负荷
FM.FAMS["p01"] = dict(
    ins=[('rG', 'REAL', '料液处理量 kg/h'), ('rW1', 'REAL', '进料含水率 质量分数'),
         ('rW2', 'REAL', '出料含水率 质量分数'), ('rHfg', 'REAL', '水汽化潜热 kJ/kg')],
    outs=[('rWevap', 'REAL', '蒸发水量 kg/h'), ('rQ', 'REAL', '干燥塔热负荷 kW'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rWevap := 0.0;                               // 蒸发量清零
    rQ := 0.0;                                   // 热负荷清零
    bOk := FALSE;                                // 默认无效
    IF rG <= 0.0 THEN                            // 处理量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rW2 >= 1.0 THEN                           // 出料全湿无法成粉
        RETURN;                                  // 参数非法
    END_IF;
    IF rW1 <= rW2 THEN                           // 进料不高于出料
        RETURN;                                  // 无蒸发发生
    END_IF;
    IF rHfg <= 0.0 THEN                          // 潜热非正
        RETURN;                                  // 参数非法
    END_IF;
    rWevap := rG * (rW1 - rW2) / (1.0 - rW2);     // 干基守恒 W=G(w1-w2)/(1-w2)
    rQ := rWevap * rHfg / 3600.0;                // kW = kg/h·kJ/kg / 3600
    bOk := TRUE;                                 // 有效
    {F} := rQ;                                   // 返回热负荷
""",
    py="0.0 if (rG<=0.0 or rW2>=1.0 or rW1<=rW2 or rHfg<=0.0) else rG*(rW1-rW2)/(1.0-rW2)*rHfg/3600.0",
    ret="REAL",
)

# ---- p02 真空制盐：多效蒸发单位蒸汽耗与总蒸汽量
FM.FAMS["p02"] = dict(
    ins=[('rW', 'REAL', '总蒸发水量 t/h'), ('rN', 'REAL', '有效效数')],
    outs=[('rE', 'REAL', '单位蒸汽消耗 kg/kg'), ('rS', 'REAL', '生蒸汽耗量 t/h'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rE := 0.0;                                   // 单位汽耗清零
    rS := 0.0;                                   // 总汽量清零
    bOk := FALSE;                                // 默认无效
    IF rW <= 0.0 THEN                            // 蒸发量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rN < 1.0 THEN                             // 效数不足一效
        RETURN;                                  // 参数非法
    END_IF;
    rE := 1.0 / rN;                              // n 效理论汽耗 1/n
    rS := rW * rE;                               // 生蒸汽量 = 蒸发量×单位汽耗
    bOk := TRUE;                                 // 有效
    {F} := rS;                                   // 返回生蒸汽量
""",
    py="0.0 if (rW<=0.0 or rN<1.0) else rW/rN",
    ret="REAL",
)

# ---- p03 电除尘器 Deutsch 效率
FM.FAMS["p03"] = dict(
    ins=[('rA', 'REAL', '收尘极总面积 m2'), ('rW', 'REAL', '驱进速度 m/s'), ('rQ', 'REAL', '烟气量 m3/s')],
    outs=[('rEta', 'REAL', '收尘效率 %'), ('rPen', 'REAL', '逃逸比 %'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rEta := 0.0;                                 // 效率清零
    rPen := 100.0;                               // 默认全逃逸
    bOk := FALSE;                                // 默认无效
    IF rA <= 0.0 THEN                            // 面积非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rW <= 0.0 THEN                            // 驱进速度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rQ <= 0.0 THEN                            // 烟气量非正
        RETURN;                                  // 参数非法
    END_IF;
    rPen := EXP(-rA * rW / rQ) * 100.0;          // Deutsch 逃逸比 exp(-A·w/Q)
    rEta := 100.0 - rPen;                        // 效率 = 100 - 逃逸
    bOk := TRUE;                                 // 有效
    {F} := rEta;                                 // 返回效率
""",
    py="0.0 if (rA<=0.0 or rW<=0.0 or rQ<=0.0) else 100.0-math.exp(-rA*rW/rQ)*100.0",
    ret="REAL",
)

# ---- p04 空分装置氧提取率
FM.FAMS["p04"] = dict(
    ins=[('rVox', 'REAL', '产品氧流量 Nm3/h'), ('rPox', 'REAL', '产品氧纯度 0~1'),
         ('rVair', 'REAL', '加工空气量 Nm3/h')],
    outs=[('rRec', 'REAL', '氧提取率 %'), ('rOxIn', 'REAL', '进塔空气含氧量 Nm3/h'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rRec := 0.0;                                 // 提取率清零
    rOxIn := 0.0;                                // 含氧量清零
    bOk := FALSE;                                // 默认无效
    IF rVox < 0.0 THEN                           // 产品氧量负值
        RETURN;                                  // 参数非法
    END_IF;
    IF rVair <= 0.0 THEN                         // 加工空气量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rPox <= 0.0 THEN                          // 纯度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rPox > 1.0 THEN                           // 纯度越界
        RETURN;                                  // 参数非法
    END_IF;
    rOxIn := rVair * 0.209;                      // 空气含氧 20.9 %
    rRec := rVox * rPox / rOxIn * 100.0;         // 提取率=产品氧/进塔氧
    bOk := TRUE;                                 // 有效
    {F} := rRec;                                 // 返回提取率
""",
    py="0.0 if (rVox<0.0 or rVair<=0.0 or rPox<=0.0 or rPox>1.0) else rVox*rPox/(rVair*0.209)*100.0",
    ret="REAL",
)

# ---- p05 SCR 氨逃逸
FM.FAMS["p05"] = dict(
    ins=[('rNh3', 'REAL', '喷氨摩尔浓度 ppm'), ('rNox', 'REAL', '入口 NOx ppm'),
         ('rEta', 'REAL', '脱硝效率 0~1'), ('rLimit', 'REAL', '逃逸质量浓度限值 mg/Nm3')],
    outs=[('rSlipPpm', 'REAL', '氨逃逸 ppm'), ('rSlipMg', 'REAL', '氨逃逸 mg/Nm3'),
          ('bCompliant', 'BOOL', '是否达标'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rSlipPpm := 0.0;                             // 逃逸浓度清零
    rSlipMg := 0.0;                              // 质量浓度清零
    bCompliant := FALSE;                         // 默认不达标
    bOk := FALSE;                                // 默认无效
    IF rNh3 < 0.0 THEN                           // 喷氨负值
        RETURN;                                  // 参数非法
    END_IF;
    IF rNox < 0.0 THEN                           // NOx 负值
        RETURN;                                  // 参数非法
    END_IF;
    IF (rEta < 0.0) OR (rEta > 1.0) THEN         // 效率越界
        RETURN;                                  // 参数非法
    END_IF;
    rSlipPpm := rNh3 - rNox * rEta;              // 1:1 摩尔消耗后的余量
    IF rSlipPpm < 0.0 THEN                       // 欠氨（负逃逸无物理意义）
        rSlipPpm := 0.0;                         // 归零表示氨不足
    END_IF;
    rSlipMg := rSlipPpm * 17.0 / 22.4;           // ppm→mg/Nm3（NH3 17 g/mol）
    IF rSlipMg <= rLimit THEN                    // 低于限值
        bCompliant := TRUE;                      // 达标
    END_IF;
    bOk := TRUE;                                 // 有效
    {F} := rSlipMg;                              // 返回质量浓度
""",
    py="0.0 if (rNh3<0.0 or rNox<0.0 or rEta<0.0 or rEta>1.0) else max(0.0, rNh3-rNox*rEta)*17.0/22.4",
    ret="REAL",
)

# ---- p06 柴油发电机组燃油消耗率
FM.FAMS["p06"] = dict(
    ins=[('rQf', 'REAL', '燃油体积流量 L/h'), ('rRho', 'REAL', '燃油密度 kg/L'), ('rP', 'REAL', '输出功率 kW')],
    outs=[('rBsfc', 'REAL', '比油耗 g/kWh'), ('rEta', 'REAL', '有效热效率 %'), ('bOk', 'BOOL', '数据有效')],
    locs=[('rMf', 'REAL', '燃油质量流量 kg/h')],
    body="""
    rMf := 0.0;                                  // 质量流量清零
    rBsfc := 0.0;                                // 比油耗清零
    rEta := 0.0;                                 // 效率清零
    bOk := FALSE;                                // 默认无效
    IF rQf <= 0.0 THEN                           // 油量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rRho <= 0.0 THEN                          // 密度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rP <= 0.0 THEN                            // 功率非正
        RETURN;                                  // 参数非法
    END_IF;
    rMf := rQf * rRho;                           // kg/h
    rBsfc := rMf * 1000.0 / rP;                  // g/kWh
    rEta := 3600.0 / (rBsfc * 42.7 / 1000.0) * 100.0;   // 按低热值 42.7 MJ/kg
    bOk := TRUE;                                 // 有效
    {F} := rBsfc;                                // 返回比油耗
""",
    py="0.0 if (rQf<=0.0 or rRho<=0.0 or rP<=0.0) else rQf*rRho*1000.0/rP",
    ret="REAL",
)

# ---- p07 燃气轮机热耗率与效率
FM.FAMS["p07"] = dict(
    ins=[('rMf', 'REAL', '燃料质量流量 kg/s'), ('rLhv', 'REAL', '燃料低位热值 kJ/kg'),
         ('rP', 'REAL', '机组输出功率 kW')],
    outs=[('rHr', 'REAL', '热耗率 kJ/kWh'), ('rEta', 'REAL', '循环效率 %'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rHr := 0.0;                                  // 热耗率清零
    rEta := 0.0;                                 // 效率清零
    bOk := FALSE;                                // 默认无效
    IF rMf <= 0.0 THEN                           // 燃料量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rLhv <= 0.0 THEN                          // 热值非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rP <= 0.0 THEN                            // 功率非正
        RETURN;                                  // 参数非法
    END_IF;
    rHr := rMf * rLhv / rP * 3600.0;             // 燃料热 kW / 功率 ×3600
    rEta := 3600.0 / rHr * 100.0;                // 效率 = 3600/HR
    bOk := TRUE;                                 // 有效
    {F} := rHr;                                  // 返回热耗率
""",
    py="0.0 if (rMf<=0.0 or rLhv<=0.0 or rP<=0.0) else rMf*rLhv/rP*3600.0",
    ret="REAL",
)

# ---- p08 齿轮接触应力（ZE 简化式）
FM.FAMS["p08"] = dict(
    ins=[('rFt', 'REAL', '端面切向力 N'), ('rB', 'REAL', '有效齿宽 mm'),
         ('rD1', 'REAL', '小齿轮分度圆直径 mm'), ('rU', 'REAL', '齿数比 u=z2/z1'),
         ('rHlim', 'REAL', '接触疲劳极限 MPa')],
    outs=[('rSigmaH', 'REAL', '接触应力 MPa'), ('rMargin', 'REAL', '安全裕度 %'), ('bSafe', 'BOOL', '是否安全')],
    locs=[],
    body="""
    rSigmaH := 0.0;                              // 应力清零
    rMargin := -100.0;                           // 默认裕度为负
    bSafe := FALSE;                              // 默认不安全
    IF rFt <= 0.0 THEN                           // 切向力非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rB <= 0.0) OR (rD1 <= 0.0) THEN          // 几何非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rU <= 0.0 THEN                            // 齿数比非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rHlim <= 0.0 THEN                         // 极限非正
        RETURN;                                  // 参数非法
    END_IF;
    rSigmaH := 189.8 * SQRT(rFt * (rU + 1.0) / (rB * rD1 * rU));   // ZE·√(Ft(u+1)/(b·d1·u))
    rMargin := (0.9 * rHlim - rSigmaH) / (0.9 * rHlim) * 100.0;    // 相对 90% 极限的裕度
    IF rSigmaH <= 0.9 * rHlim THEN               // 未超许用
        bSafe := TRUE;                           // 判安全
    END_IF;
    {F} := rSigmaH;                              // 返回接触应力
""",
    py="0.0 if (rFt<=0.0 or rB<=0.0 or rD1<=0.0 or rU<=0.0 or rHlim<=0.0) else 189.8*math.sqrt(rFt*(rU+1.0)/(rB*rD1*rU))",
    ret="REAL",
)

# ---- p09 机械密封 PV 值
FM.FAMS["p09"] = dict(
    ins=[('rP', 'REAL', '密封腔压力 MPa'), ('rD', 'REAL', '密封面平均直径 m'),
         ('rN', 'REAL', '转速 r/min'), ('rPvLim', 'REAL', '材料 PV 许用值 MPa·m/s')],
    outs=[('rV', 'REAL', '密封面线速度 m/s'), ('rPv', 'REAL', 'PV 值 MPa·m/s'), ('bSafe', 'BOOL', '是否允许')],
    locs=[],
    body="""
    rV := 0.0;                                   // 线速度清零
    rPv := 0.0;                                  // PV 清零
    bSafe := FALSE;                              // 默认不允许
    IF rP <= 0.0 THEN                            // 压力非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rD <= 0.0 THEN                            // 直径非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rN <= 0.0 THEN                            // 转速非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rPvLim <= 0.0 THEN                        // 许用值非正
        RETURN;                                  // 参数非法
    END_IF;
    rV := 3.14159265 * rD * rN / 60.0;           // v=π·d·n/60
    rPv := rP * rV;                              // PV=p·v
    IF rPv <= rPvLim THEN                        // 未超材料许用
        bSafe := TRUE;                           // 判允许
    END_IF;
    {F} := rPv;                                  // 返回 PV 值
""",
    py="0.0 if (rP<=0.0 or rD<=0.0 or rN<=0.0 or rPvLim<=0.0) else rP*3.14159265*rD*rN/60.0",
    ret="REAL",
)

# ---- p10 真空吸盘吸附力核算
FM.FAMS["p10"] = dict(
    ins=[('rD', 'REAL', '吸盘有效直径 mm'), ('rDp', 'REAL', '真空度 kPa'),
         ('rM', 'REAL', '工件质量 kg'), ('rFs', 'REAL', '安全系数')],
    outs=[('rF', 'REAL', '理论吸附力 N'), ('rNeed', 'REAL', '所需吸附力 N'), ('bOk', 'BOOL', '是否吸得住')],
    locs=[('rArea', 'REAL', '吸盘有效面积 m2')],
    body="""
    rArea := 0.0;                                // 面积清零
    rF := 0.0;                                   // 吸附力清零
    rNeed := 0.0;                                // 需求力清零
    bOk := FALSE;                                // 默认吸不住
    IF rD <= 0.0 THEN                            // 直径非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rDp <= 0.0 THEN                           // 真空度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rM < 0.0 THEN                             // 质量负值
        RETURN;                                  // 参数非法
    END_IF;
    IF rFs <= 0.0 THEN                           // 安全系数非正
        RETURN;                                  // 参数非法
    END_IF;
    rArea := 3.14159265 / 4.0 * (rD / 1000.0) * (rD / 1000.0);   // 圆面积 m2
    rF := rDp * 1000.0 * rArea;                  // F=Δp·A
    rNeed := rM * 9.81 * rFs;                    // 需求=重力×安全系数
    IF rF >= rNeed THEN                          // 吸力足够
        bOk := TRUE;                             // 判吸得住
    END_IF;
    {F} := rF;                                   // 返回理论吸附力
""",
    py="0.0 if (rD<=0.0 or rDp<=0.0 or rM<0.0 or rFs<=0.0) else rDp*1000.0*(3.14159265/4.0*(rD/1000.0)*(rD/1000.0))",
    ret="REAL",
)

# ---- p11 无缝线路钢轨温度力
FM.FAMS["p11"] = dict(
    ins=[('rE', 'REAL', '钢轨弹性模量 N/mm2'), ('rA', 'REAL', '钢轨截面积 mm2'),
         ('rAlpha', 'REAL', '线膨胀系数 1/℃'), ('rDt', 'REAL', '轨温与锁定轨温差 ℃')],
    outs=[('rPN', 'REAL', '温度力 N'), ('rPKn', 'REAL', '温度力 kN'), ('bTensile', 'BOOL', '是否为拉力')],
    locs=[],
    body="""
    rPN := 0.0;                                  // 温度力清零
    rPKn := 0.0;                                 // kN 清零
    bTensile := FALSE;                           // 默认受压
    IF rE <= 0.0 THEN                            // 模量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rA <= 0.0 THEN                            // 截面非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rAlpha <= 0.0 THEN                        // 系数非正
        RETURN;                                  // 参数非法
    END_IF;
    rPN := rE * rA * rAlpha * rDt;               // P=E·A·α·ΔT（ΔT 可负）
    rPKn := rPN / 1000.0;                        // 换算 kN
    IF rPN < 0.0 THEN                            // 降温为拉
        bTensile := TRUE;                        // 置拉力标志
    END_IF;
    {F} := rPKn;                                 // 返回 kN
""",
    py="0.0 if (rE<=0.0 or rA<=0.0 or rAlpha<=0.0) else rE*rA*rAlpha*rDt/1000.0",
    ret="REAL",
)

# ---- p12 电缆短路热稳定最小截面
FM.FAMS["p12"] = dict(
    ins=[('rIk', 'REAL', '短路电流有效值 kA'), ('rT', 'REAL', '短路持续时间 s'),
         ('rK', 'REAL', '热稳定系数 A·s^0.5/mm2')],
    outs=[('rSmin', 'REAL', '最小允许截面 mm2'), ('rPick', 'REAL', '向上取整截面 mm2'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rSmin := 0.0;                                // 最小截面清零
    rPick := 0.0;                                // 取整截面清零
    bOk := FALSE;                                // 默认无效
    IF rIk <= 0.0 THEN                           // 电流非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rT <= 0.0 THEN                            // 时间非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rK <= 0.0 THEN                            // 系数非正
        RETURN;                                  // 参数非法
    END_IF;
    rSmin := rIk * 1000.0 * SQRT(rT) / rK;       // S=I·√t/K（kA→A）
    rPick := TRUNC(rSmin) + 1.0;                 // 向上取整数截面
    bOk := TRUE;                                 // 有效
    {F} := rSmin;                                // 返回最小截面
""",
    py="0.0 if (rIk<=0.0 or rT<=0.0 or rK<=0.0) else rIk*1000.0*math.sqrt(rT)/rK",
    ret="REAL",
)

# ---- p13 冲裁力与压机能力匹配
FM.FAMS["p13"] = dict(
    ins=[('rL', 'REAL', '冲裁轮廓周长 mm'), ('rT', 'REAL', '板厚 mm'),
         ('rTau', 'REAL', '材料抗剪强度 MPa'), ('rPress', 'REAL', '压机公称力 kN')],
    outs=[('rF', 'REAL', '冲裁力 kN'), ('rLoad', 'REAL', '占压机能力 %'), ('bFit', 'BOOL', '是否匹配')],
    locs=[],
    body="""
    rF := 0.0;                                   // 冲裁力清零
    rLoad := 0.0;                                // 负载率清零
    bFit := FALSE;                               // 默认不匹配
    IF rL <= 0.0 THEN                            // 周长非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rT <= 0.0 THEN                            // 板厚非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTau <= 0.0 THEN                          // 抗剪强度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rPress <= 0.0 THEN                        // 压机能力非正
        RETURN;                                  // 参数非法
    END_IF;
    rF := rL * rT * rTau / 1000.0;               // F=L·t·τ（N→kN）
    rLoad := rF / rPress * 100.0;                // 占公称力百分比
    IF rF <= 0.8 * rPress THEN                   // 留 20% 余量
        bFit := TRUE;                            // 判匹配
    END_IF;
    {F} := rF;                                   // 返回冲裁力
""",
    py="0.0 if (rL<=0.0 or rT<=0.0 or rTau<=0.0 or rPress<=0.0) else rL*rT*rTau/1000.0",
    ret="REAL",
)

# ---- p14 输液滴速换算（mL/h ↔ gtt/min）
FM.FAMS["p14"] = dict(
    ins=[('rV', 'REAL', '输液泵设定流量 mL/h'), ('rDf', 'REAL', '滴系数 gtt/mL')],
    outs=[('rGtt', 'REAL', '重力滴速 gtt/min'), ('rPerMin', 'REAL', '每分钟毫升数 mL/min'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rGtt := 0.0;                                 // 滴速清零
    rPerMin := 0.0;                              // 分钟流量清零
    bOk := FALSE;                                // 默认无效
    IF rV <= 0.0 THEN                            // 流量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rDf <= 0.0 THEN                           // 滴系数非正
        RETURN;                                  // 参数非法
    END_IF;
    rPerMin := rV / 60.0;                        // mL/h → mL/min
    rGtt := rPerMin * rDf;                       // 滴速 = 分钟流量×滴系数
    bOk := TRUE;                                 // 有效
    {F} := rGtt;                                 // 返回滴速
""",
    py="0.0 if (rV<=0.0 or rDf<=0.0) else rV/60.0*rDf",
    ret="REAL",
)

ITEMS = [
    ('p01', 'FC_DL_SprayDryerHeatDutyCalc', 'DL_Process', 'FC',
     '日化洗衣粉喷雾干燥塔热负荷：料液 1000 kg/h、进料含水 40 %、出料含水 3 %，'
     '按干基守恒蒸发 381.44 kg/h，汽化潜热 2400 kJ/kg 对应热负荷 254.30 kW。',
     ['洗涤剂', '喷雾干燥', '热负荷', '蒸发量'], {'rG': 1000.0, 'rW1': 0.40, 'rW2': 0.03, 'rHfg': 2400.0}),

    ('p02', 'FC_DL_VacuumSaltSteamDemandCalc', 'DL_Process', 'FC',
     '真空制盐四效蒸发蒸汽耗量：总蒸发水量 50 t/h、有效四效，单位汽耗 0.25 kg/kg，'
     '生蒸汽需求 12.50 t/h（多效效数不足则按效数倒数折算）。',
     ['制盐', '多效蒸发', '蒸汽耗量', '盐化工'], {'rW': 50.0, 'rN': 4.0}),

    ('p03', 'FC_DL_EspDeutschEfficiencyCalc', 'DL_Process', 'FC',
     '电除尘器 Deutsch 效率核算：收尘面积 4000 m2、驱进速度 0.08 m/s、烟气量 100 m3/s，'
     '指数项 3.2 对应逃逸 4.08 %，收尘效率 95.92 %。',
     ['电除尘', 'Deutsch', '收尘效率', '环保'], {'rA': 4000.0, 'rW': 0.08, 'rQ': 100.0}),

    ('p04', 'FC_DL_AsuOxygenRecoveryCalc', 'DL_Process', 'FC',
     '空分装置氧提取率：产品氧 10000 Nm3/h、纯度 99.5 %、加工空气 55000 Nm3/h，'
     '进塔含氧 11495 Nm3/h，提取率 86.56 %（低于 90 % 提示膨胀机与精馏工况需复核）。',
     ['提取率', '精馏', '深冷', '物料平衡'], {'rVox': 10000.0, 'rPox': 0.995, 'rVair': 55000.0}),

    ('p05', 'FC_DL_ScrAmmoniaSlipCalc', 'DL_Process', 'FC',
     'SCR 脱硝氨逃逸核算：喷氨 90 ppm、入口 NOx 100 ppm、效率 85 %，余量 5 ppm，'
     '折 3.79 mg/Nm3 低于 8 mg/Nm3 限值判达标（欠氨时逃逸归零）。',
     ['SCR', '氨逃逸', '脱硝', '环保'], {'rNh3': 90.0, 'rNox': 100.0, 'rEta': 0.85, 'rLimit': 8.0}),

    ('p06', 'FC_DL_GensetFuelSpecificCalc', 'DL_Process', 'FC',
     '柴油发电机组比油耗：油耗 200 L/h、密度 0.84 kg/L、输出 800 kW，'
     '燃油质量流量 168 kg/h，比油耗 210 g/kWh，按低热值 42.7 MJ/kg 折有效效率 40.6 %。',
     ['柴油机', '发电机组', '比油耗', '内燃机'], {'rQf': 200.0, 'rRho': 0.84, 'rP': 800.0}),

    ('p07', 'FC_DL_GasTurbineHeatRateCalc', 'DL_Process', 'FC',
     '燃气轮机热耗率：燃料 3 kg/s、低位热值 50000 kJ/kg、出力 50000 kW，'
     '热耗率 10800 kJ/kWh，循环效率 33.33 %。',
     ['燃气轮机', '热耗率', '循环效率', '能源'], {'rMf': 3.0, 'rLhv': 50000.0, 'rP': 50000.0}),

    ('p08', 'FC_DL_GearContactStressCalc', 'DL_Process', 'FC',
     '齿轮接触应力核算：切向力 5000 N、齿宽 40 mm、小齿轮 d1=80 mm、齿数比 3，'
     'ZE 简化式得接触应力 273.95 MPa，未超 600 MPa 极限的 90 % 判安全。',
     ['齿轮', '接触应力', '赫兹', '许用值'], {'rFt': 5000.0, 'rB': 40.0, 'rD1': 80.0,
                                             'rU': 3.0, 'rHlim': 600.0}),

    ('p09', 'FC_DL_MechSealPvCalc', 'DL_Process', 'FC',
     '机械密封 PV 值核算：密封腔 2.0 MPa、密封面平均直径 0.05 m、3000 r/min，'
     '线速度 7.854 m/s，PV 15.71 MPa·m/s 低于 20 许用值判允许。',
     ['机械密封', 'PV值', '线速度', '机械'], {'rP': 2.0, 'rD': 0.05, 'rN': 3000.0, 'rPvLim': 20.0}),

    ('p10', 'FC_DL_VacuumGripperHoldingForceCalc', 'DL_Process', 'FC',
     '真空吸盘吸附力核算：吸盘直径 50 mm、真空度 60 kPa 得理论吸力 117.81 N，'
     '5 kg 工件按 2 倍安全系数需 98.1 N，吸力足够判可抓取。',
     ['真空吸盘', '吸附力', '抓取', '气动'], {'rD': 50.0, 'rDp': 60.0, 'rM': 5.0, 'rFs': 2.0}),

    ('p11', 'FC_DL_RailThermalForceCalc', 'DL_Process', 'FC',
     '无缝线路钢轨温度力：E=206000 N/mm2、60 kg/m 轨截面 7745 mm2、线膨胀 1.18e-5/℃，'
     '轨温差 30 ℃ 得温度力 564.80 kN（升温受压、降温受拉由符号判别）。',
     ['钢轨', '温度力', '无缝线路', '轨道交通'], {'rE': 206000.0, 'rA': 7745.0,
                                             'rAlpha': 0.0000118, 'rDt': 30.0}),

    ('p12', 'FC_DL_CableThermalStabilitySectionCalc', 'DL_Comm', 'FC',
     '电缆短路热稳定最小截面：短路电流 25 kA、持续 0.5 s、热稳定系数 143，'
     '最小截面 123.62 mm2，向上取整 124 mm2 供选型。',
     ['电缆', '热稳定', '短路', '配电'], {'rIk': 25.0, 'rT': 0.5, 'rK': 143.0}),

    ('p13', 'FC_DL_BlankShearForceCalc', 'DL_Process', 'FC',
     '冲裁力与压机能力匹配：轮廓周长 300 mm、板厚 2 mm、抗剪强度 350 MPa，'
     '冲裁力 210 kN 占 400 kN 压机 52.5 %，留 20 % 余量判匹配。',
     ['冲裁', '剪切力', '吨位', '压机'], {'rL': 300.0, 'rT': 2.0, 'rTau': 350.0, 'rPress': 400.0}),

    ('p14', 'FC_DL_InfusionDripRateConvertCalc', 'DL_Process', 'FC',
     '输液滴速换算：泵设定 250 mL/h、滴系数 20 gtt/mL，折算 4.167 mL/min 与 '
     '83.33 gtt/min，供重力输液与泵控双通道核对（换算偏差 >10 % 判需复核）。',
     ['输液', '滴速', '换算', '医疗'], {'rV': 250.0, 'rDf': 20.0}),
]
