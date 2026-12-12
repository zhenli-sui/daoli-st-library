# -*- coding: utf-8 -*-
"""R188 C 段：虚拟场景 14 件。族 z01~z14 全部为本轮新写（ST 体与 py 闭式同构，
验收向量由 _r180_lib.emit 的 py 侧回代，禁手写）。域：PCB电镀/金属增材/复合材料/
钢管承压/飞轮/超级电容/抽蓄/烧结/冲压/热处理/无纺布/尿素/复合肥/化妆品。
"""
import sys
sys.path.insert(0, r"C:\Library\_tools")
import _r183_fam as FM


def F(ins, outs, *rest, ret="REAL"):
    """兼容两种调用序：F(ins,outs,body,py) 与 F(ins,outs,locs,body,py)。"""
    locs, body, py = (), "", ""
    if isinstance(rest[0], list):
        locs, body, py = rest[0], rest[1], rest[2]
    else:
        body, py = rest[0], rest[1]
    if len(rest) >= 4:
        ret = rest[3]
    return dict(ins=ins, outs=outs, locs=list(locs), body=body, py=py, ret=ret)


# z01 电镀层厚：δ(μm)=j·t·η·k/(0.6ρ)（法拉第定律展开；k 电化当量 g/(A·h)）
FM.FAMS["z01"] = F(
    [('rJ', 'REAL', '阴极电流密度 A/dm2'), ('rT', 'REAL', '电镀时间 min'),
     ('rEff', 'REAL', '电流效率 0~1'), ('rEq', 'REAL', '电化当量 g/(A·h)'),
     ('rRho', 'REAL', '镀层金属密度 g/cm3')],
    [('rThk', 'REAL', '镀层厚度 μm'), ('rRate', 'REAL', '沉积速率 μm/min'), ('bOk', 'BOOL', '数据有效')],
    """
    rThk := 0.0;                                 // 厚度清零
    rRate := 0.0;                                // 速率清零
    bOk := FALSE;                                // 默认无效
    IF (rJ <= 0.0) OR (rT <= 0.0) OR (rRho <= 0.0) OR (rEq <= 0.0) THEN   // 主参数非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN        // 电流效率越 (0,1]
        RETURN;                                  // 参数非法
    END_IF;
    rThk := rJ * rT * rEff * rEq / (0.6 * rRho); // δ=j·t·η·k/(0.6ρ)
    rRate := rThk / rT;                          // 单位时间沉积量
    bOk := TRUE;                                 // 有效
    {F} := rThk;                                 // 返回主值
""",
    "rJ*rT*rEff*rEq/(0.6*rRho)")

# z02 激光增材体能量密度：Ev=P/(v·h·d)
FM.FAMS["z02"] = F(
    [('rP', 'REAL', '激光功率 W'), ('rV', 'REAL', '扫描速度 mm/s'),
     ('rHatch', 'REAL', '扫描间距 mm'), ('rLayer', 'REAL', '铺粉层厚 mm')],
    [('rEv', 'REAL', '体能量密度 J/mm3'), ('rEl', 'REAL', '线能量 J/mm'), ('bOk', 'BOOL', '数据有效')],
    """
    rEv := 0.0;                                  // 体能量清零
    rEl := 0.0;                                  // 线能量清零
    bOk := FALSE;                                // 默认无效
    IF (rP <= 0.0) OR (rV <= 0.0) THEN           // 功率/速度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rHatch <= 0.0) OR (rLayer <= 0.0) THEN   // 间距/层厚非正
        RETURN;                                  // 参数非法
    END_IF;
    rEl := rP / rV;                              // 线能量=P/v
    rEv := rP / (rV * rHatch * rLayer);          // 体能量=P/(v·h·d)
    bOk := TRUE;                                 // 有效
    {F} := rEv;                                  // 返回主值
""",
    "rP/(rV*rHatch*rLayer)")

# z03 复合材料纤维体积分数：Vf=(wf/ρf)/(wf/ρf+wm/ρm)
FM.FAMS["z03"] = F(
    [('rWf', 'REAL', '纤维质量分数 %'), ('rRhoF', 'REAL', '纤维密度 g/cm3'),
     ('rRhoM', 'REAL', '基体密度 g/cm3')],
    [('rVf', 'REAL', '纤维体积分数 %'), ('rRatio', 'REAL', '纤维/基体体积比'), ('bOk', 'BOOL', '数据有效')],
    [('rA', 'REAL', '纤维体积项'), ('rB', 'REAL', '基体体积项')],
    """
    rVf := 0.0;                                  // 体积分数清零
    rRatio := 0.0;                               // 体积比清零
    bOk := FALSE;                                // 默认无效
    IF (rWf <= 0.0) OR (rWf >= 100.0) THEN       // 质量分数越 (0,100)
        RETURN;                                  // 参数非法
    END_IF;
    IF (rRhoF <= 0.0) OR (rRhoM <= 0.0) THEN     // 密度非正
        RETURN;                                  // 参数非法
    END_IF;
    rA := rWf / rRhoF;                           // wf/ρf
    rB := (100.0 - rWf) / rRhoM;                 // wm/ρm
    rVf := rA / (rA + rB) * 100.0;               // 体积分数 %
    rRatio := rA / rB;                           // 体积比
    bOk := TRUE;                                 // 有效
    {F} := rVf;                                  // 返回主值
""",
    "0.0 if (rWf<=0.0 or rWf>=100.0 or rRhoF<=0.0 or rRhoM<=0.0) else (rWf/rRhoF)/((rWf/rRhoF)+((100.0-rWf)/rRhoM))*100.0")

# z04 钢管承压：P(MPa)=2·S·t_eff/D（Barlow 式，计入腐蚀裕量）
FM.FAMS["z04"] = F(
    [('rS', 'REAL', '许用应力 MPa'), ('rT', 'REAL', '公称壁厚 mm'),
     ('rD', 'REAL', '钢管外径 mm'), ('rCorr', 'REAL', '腐蚀裕量 mm')],
    [('rP', 'REAL', '允许工作压力 MPa'), ('rTeff', 'REAL', '有效壁厚 mm'), ('bOk', 'BOOL', '数据有效')],
    """
    rP := 0.0;                                   // 压力清零
    rTeff := 0.0;                                // 有效壁厚清零
    bOk := FALSE;                                // 默认无效
    IF (rS <= 0.0) OR (rT <= 0.0) OR (rD <= 0.0) THEN   // 主参数非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rCorr < 0.0 THEN                          // 腐蚀裕量不得为负
        RETURN;                                  // 参数非法
    END_IF;
    rTeff := rT - rCorr;                         // 有效壁厚
    IF rTeff <= 0.0 THEN                         // 裕量吃掉全壁厚
        RETURN;                                  // 参数非法
    END_IF;
    rP := 2.0 * rS * rTeff / rD;                 // P=2·S·t/D
    bOk := TRUE;                                 // 有效
    {F} := rP;                                   // 返回主值
""",
    "0.0 if (rS<=0.0 or rT<=0.0 or rD<=0.0 or rCorr<0.0 or (rT-rCorr)<=0.0) else 2.0*rS*(rT-rCorr)/rD")

# z05 飞轮储能：E=0.5·J·ω²/3.6e6（kWh）
FM.FAMS["z05"] = F(
    [('rJm', 'REAL', '转动惯量 kg·m2'), ('rRpm', 'REAL', '最高转速 r/min'),
     ('rRpmMin', 'REAL', '最低可用转速 r/min')],
    [('rE', 'REAL', '可用能量 kWh'), ('rW', 'REAL', '最高角速度 rad/s'), ('bOk', 'BOOL', '数据有效')],
    [('rW2', 'REAL', '最低角速度')],
    """
    rE := 0.0;                                   // 能量清零
    rW := 0.0;                                   // 角速度清零
    rW2 := 0.0;                                  // 最低角速度清零
    bOk := FALSE;                                // 默认无效
    IF (rJm <= 0.0) OR (rRpm <= 0.0) THEN        // 惯量/转速非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rRpmMin < 0.0) OR (rRpmMin >= rRpm) THEN // 最低转速越界
        RETURN;                                  // 参数非法
    END_IF;
    rW := 6.2831853 * rRpm / 60.0;               // ω=2πn/60
    rW2 := 6.2831853 * rRpmMin / 60.0;           // 最低 ω
    rE := 0.5 * rJm * (rW * rW - rW2 * rW2) / 3600000.0;   // ΔE=0.5J(ω1²-ω2²)
    bOk := TRUE;                                 // 有效
    {F} := rE;                                   // 返回主值
""",
    "0.0 if (rJm<=0.0 or rRpm<=0.0 or rRpmMin<0.0 or rRpmMin>=rRpm) else 0.5*rJm*((6.2831853*rRpm/60.0)**2-(6.2831853*rRpmMin/60.0)**2)/3600000.0")

# z06 超级电容组可用能量：E=0.5·C·(U1²-U2²)·η/3.6e6
FM.FAMS["z06"] = F(
    [('rC', 'REAL', '模组电容 F'), ('rU1', 'REAL', '最高电压 V'),
     ('rU2', 'REAL', '放电终止电压 V'), ('rEff', 'REAL', '变换效率 0~1')],
    [('rE', 'REAL', '可用能量 kWh'), ('rDod', 'REAL', '放电深度 %'), ('bOk', 'BOOL', '数据有效')],
    """
    rE := 0.0;                                   // 能量清零
    rDod := 0.0;                                 // 深度清零
    bOk := FALSE;                                // 默认无效
    IF (rC <= 0.0) OR (rU1 <= 0.0) THEN          // 电容/电压非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rU2 < 0.0) OR (rU2 >= rU1) THEN          // 终止电压越界
        RETURN;                                  // 参数非法
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN        // 效率越 (0,1]
        RETURN;                                  // 参数非法
    END_IF;
    rE := 0.5 * rC * (rU1 * rU1 - rU2 * rU2) * rEff / 3600000.0;   // E=0.5CΔ(U²)η
    rDod := (1.0 - (rU2 / rU1) * (rU2 / rU1)) * 100.0;             // DoD=(1-(U2/U1)²)
    bOk := TRUE;                                 // 有效
    {F} := rE;                                   // 返回主值
""",
    "0.0 if (rC<=0.0 or rU1<=0.0 or rU2<0.0 or rU2>=rU1 or rEff<=0.0 or rEff>1.0) else 0.5*rC*(rU1*rU1-rU2*rU2)*rEff/3600000.0")

# z07 抽水蓄能综合效率：η=Eg/Ep（MWh 口径）
FM.FAMS["z07"] = F(
    [('rEg', 'REAL', '发电量 MWh'), ('rEp', 'REAL', '抽水电量 MWh'),
     ('rH', 'REAL', '平均扬程 m')],
    [('rEff', 'REAL', '综合效率 %'), ('rLoss', 'REAL', '循环损失 MWh'), ('rKwh', 'REAL', '度电耗 kWh/kWh'), ('bOk', 'BOOL', '数据有效')],
    """
    rEff := 0.0;                                 // 效率清零
    rLoss := 0.0;                                // 损失清零
    rKwh := 0.0;                                 // 度电耗清零
    bOk := FALSE;                                // 默认无效
    IF (rEg <= 0.0) OR (rEp <= 0.0) THEN         // 电量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rH <= 0.0 THEN                            // 扬程非正
        RETURN;                                  // 参数非法
    END_IF;
    rEff := rEg / rEp * 100.0;                   // η=Eg/Ep
    rLoss := rEp - rEg;                          // 循环损失电量
    rKwh := rEp / rEg;                           // 每发 1 kWh 耗抽水电
    bOk := TRUE;                                 // 有效
    {F} := rEff;                                 // 返回主值
""",
    "0.0 if (rEg<=0.0 or rEp<=0.0 or rH<=0.0) else rEg/rEp*100.0")

# z08 烧结矿石灰石配比：x=100(R·s-c)/(a-R·b)
FM.FAMS["z08"] = F(
    [('rR', 'REAL', '目标碱度 CaO/SiO2'), ('rSio2', 'REAL', '基准混合料 SiO2 kg/100kg'),
     ('rCao', 'REAL', '基准混合料 CaO kg/100kg'), ('rCaoL', 'REAL', '石灰石 CaO 品位 %'),
     ('rSio2L', 'REAL', '石灰石 SiO2 品位 %')],
    [('rX', 'REAL', '石灰石配加量 kg/100kg'), ('rRnow', 'REAL', '当前碱度'), ('bOk', 'BOOL', '数据有效')],
    [('rNum', 'REAL', '碱度差分子'), ('rDen', 'REAL', '品位差分母')],
    """
    rX := 0.0;                                   // 配比清零
    rRnow := 0.0;                                // 当前碱度清零
    bOk := FALSE;                                // 默认无效
    IF (rR <= 0.0) OR (rSio2 <= 0.0) THEN        // 碱度/硅非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rCaoL <= 0.0) OR (rCaoL > 100.0) THEN    // 石灰石品位越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rSio2L < 0.0 THEN                         // 硅品位不得为负
        RETURN;                                  // 参数非法
    END_IF;
    rRnow := rCao / rSio2;                       // 当前碱度
    rNum := rR * rSio2 - rCao;                   // 需补 CaO 折碱度差
    rDen := (rCaoL - rR * rSio2L) / 100.0;       // 每 kg 石灰石有效 CaO
    IF rDen <= 0.0 THEN                          // 品位不足以提碱度
        RETURN;                                  // 参数非法
    END_IF;
    rX := rNum / rDen;                           // 配加量 x
    bOk := TRUE;                                 // 有效
    {F} := rX;                                   // 返回主值
""",
    "0.0 if (rR<=0.0 or rSio2<=0.0 or rCaoL<=0.0 or rCaoL>100.0 or rSio2L<0.0 or ((rCaoL-rR*rSio2L)/100.0)<=0.0) else (rR*rSio2-rCao)/((rCaoL-rR*rSio2L)/100.0)")

# z09 冲压拉深系数与所需次数：m=d0/D；n=⌈ln m/ln m_lim⌉
FM.FAMS["z09"] = F(
    [('rD0', 'REAL', '坯料直径 mm'), ('rD1', 'REAL', '拉深件直径 mm'),
     ('rMlim', 'REAL', '极限拉深系数 0~1')],
    [('rM', 'REAL', '总拉深系数'), ('rN', 'REAL', '所需拉深次数'), ('bOk', 'BOOL', '单次可成形')],
    [('rX', 'REAL', '次数连续值')],
    """
    rM := 0.0;                                   // 系数清零
    rN := 0.0;                                   // 次数清零
    bOk := FALSE;                                // 默认不可单次
    IF (rD0 <= 0.0) OR (rD1 <= 0.0) THEN         // 直径非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rD1 >= rD0) OR (rMlim <= 0.0) OR (rMlim >= 1.0) THEN   // 直径/极限系数越界
        RETURN;                                  // 参数非法
    END_IF;
    rM := rD1 / rD0;                             // 总拉深系数
    rX := LN(rM) / LN(rMlim);                    // 所需次数连续值
    rN := ROUND(rX);                             // 先取整
    IF rN < rX THEN                              // 有余量则加一次
        rN := rN + 1.0;                          // 向上取整
    END_IF;
    IF rM >= rMlim THEN                          // 达极限系数
        bOk := TRUE;                             // 可单次成形
    END_IF;
    {F} := rM;                                   // 返回主值
""",
    "0.0 if (rD0<=0.0 or rD1<=0.0 or rD1>=rD0 or rMlim<=0.0 or rMlim>=1.0) else rD1/rD0")

# z10 渗碳层深：δ=k√t（扩散控制）
FM.FAMS["z10"] = F(
    [('rK', 'REAL', '扩散系数项 mm/h^0.5'), ('rT', 'REAL', '渗碳保温时间 h'),
     ('rSpec', 'REAL', '要求层深下限 mm')],
    [('rDepth', 'REAL', '渗碳层深 mm'), ('rRate', 'REAL', '平均增速 mm/h'), ('bOk', 'BOOL', '达下限')],
    """
    rDepth := 0.0;                               // 层深清零
    rRate := 0.0;                                // 速率清零
    bOk := FALSE;                                // 默认不达标
    IF (rK <= 0.0) OR (rT <= 0.0) THEN           // 系数/时间非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rSpec < 0.0 THEN                          // 下限不得为负
        RETURN;                                  // 参数非法
    END_IF;
    rDepth := rK * SQRT(rT);                     // δ=k√t
    rRate := rDepth / rT;                        // 平均增速
    IF rDepth >= rSpec THEN                      // 达下限
        bOk := TRUE;                             // 达标
    END_IF;
    {F} := rDepth;                               // 返回主值
""",
    "0.0 if (rK<=0.0 or rT<=0.0 or rSpec<0.0) else rK*math.sqrt(rT)")

# z11 无纺布产量：Q=W·v·G/1000（kg/min）→ ×60（kg/h）
FM.FAMS["z11"] = F(
    [('rW', 'REAL', '成网幅宽 m'), ('rV', 'REAL', '线速度 m/min'),
     ('rG', 'REAL', '面密度 g/m2'), ('rEff', 'REAL', '成品率 0~1')],
    [('rQh', 'REAL', '小时产量 kg/h'), ('rQm', 'REAL', '分钟产量 kg/min'), ('bOk', 'BOOL', '数据有效')],
    """
    rQh := 0.0;                                  // 时产清零
    rQm := 0.0;                                  // 分产清零
    bOk := FALSE;                                // 默认无效
    IF (rW <= 0.0) OR (rV <= 0.0) OR (rG <= 0.0) THEN   // 主参数非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN        // 成品率越界
        RETURN;                                  // 参数非法
    END_IF;
    rQm := rW * rV * rG / 1000.0 * rEff;         // 分钟产量 kg/min
    rQh := rQm * 60.0;                           // 小时产量 kg/h
    bOk := TRUE;                                 // 有效
    {F} := rQh;                                  // 返回主值
""",
    "0.0 if (rW<=0.0 or rV<=0.0 or rG<=0.0 or rEff<=0.0 or rEff>1.0) else rW*rV*rG/1000.0*rEff*60.0")

# z12 尿素合成氨碳比：n=(NH3/17.03)/(CO2/44.01)
FM.FAMS["z12"] = F(
    [('rNh3', 'REAL', '氨流量 kg/h'), ('rCo2', 'REAL', '二氧化碳流量 kg/h'),
     ('rTgt', 'REAL', '目标氨碳比')],
    [('rNc', 'REAL', '实际氨碳比 mol/mol'), ('rDev', 'REAL', '相对偏差 %'), ('bOk', 'BOOL', '在控制带内')],
    """
    rNc := 0.0;                                  // 氨碳比清零
    rDev := 0.0;                                 // 偏差清零
    bOk := FALSE;                                // 默认不带内
    IF (rNh3 <= 0.0) OR (rCo2 <= 0.0) THEN       // 流量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTgt <= 0.0 THEN                          // 目标值非正
        RETURN;                                  // 参数非法
    END_IF;
    rNc := (rNh3 / 17.03) / (rCo2 / 44.01);      // 摩尔比
    rDev := (rNc - rTgt) / rTgt * 100.0;         // 相对偏差 %
    IF ABS(rDev) <= 2.0 THEN                     // ±2% 控制带
        bOk := TRUE;                             // 在带内
    END_IF;
    {F} := rNc;                                  // 返回主值
""",
    "0.0 if (rNh3<=0.0 or rCo2<=0.0 or rTgt<=0.0) else (rNh3/17.03)/(rCo2/44.01)")

# z13 复合肥养分加权：N=Σ(wi·Ni)/100
FM.FAMS["z13"] = F(
    [('rW1', 'REAL', '组分1 配比 %'), ('rN1', 'REAL', '组分1 养分 %'),
     ('rW2', 'REAL', '组分2 配比 %'), ('rN2', 'REAL', '组分2 养分 %'),
     ('rW3', 'REAL', '组分3 配比 %'), ('rN3', 'REAL', '组分3 养分 %')],
    [('rNavg', 'REAL', '成品养分 %'), ('rSum', 'REAL', '配比合计 %'), ('bOk', 'BOOL', '配比归一')],
    """
    rNavg := 0.0;                                // 养分清零
    rSum := 0.0;                                 // 配比合计清零
    bOk := FALSE;                                // 默认不归一
    IF (rW1 < 0.0) OR (rW2 < 0.0) OR (rW3 < 0.0) THEN   // 配比不得为负
        RETURN;                                  // 参数非法
    END_IF;
    IF (rN1 < 0.0) OR (rN2 < 0.0) OR (rN3 < 0.0) THEN   // 养分不得为负
        RETURN;                                  // 参数非法
    END_IF;
    rSum := rW1 + rW2 + rW3;                     // 配比合计
    IF rSum <= 0.0 THEN                          // 合计非正
        RETURN;                                  // 参数非法
    END_IF;
    rNavg := (rW1 * rN1 + rW2 * rN2 + rW3 * rN3) / rSum;   // 加权养分
    IF ABS(rSum - 100.0) <= 0.5 THEN             // 合计归 100±0.5
        bOk := TRUE;                             // 归一
    END_IF;
    {F} := rNavg;                                // 返回主值
""",
    "0.0 if (rW1<0.0 or rW2<0.0 or rW3<0.0 or rN1<0.0 or rN2<0.0 or rN3<0.0 or (rW1+rW2+rW3)<=0.0) else (rW1*rN1+rW2*rN2+rW3*rN3)/(rW1+rW2+rW3)")

# z14 乳化体系 HLB 需求加权：HLB=Σ(wi·HLBi)/Σwi
FM.FAMS["z14"] = F(
    [('rW1', 'REAL', '乳化剂1 占比 %'), ('rH1', 'REAL', '乳化剂1 HLB'),
     ('rW2', 'REAL', '乳化剂2 占比 %'), ('rH2', 'REAL', '乳化剂2 HLB'),
     ('rNeed', 'REAL', '油相需求 HLB')],
    [('rHlb', 'REAL', '复配 HLB'), ('rGap', 'REAL', '与需求差值'), ('bOk', 'BOOL', '匹配 ±0.5')],
    """
    rHlb := 0.0;                                 // 复配值清零
    rGap := 0.0;                                 // 差值清零
    bOk := FALSE;                                // 默认不匹配
    IF (rW1 < 0.0) OR (rW2 < 0.0) THEN           // 占比不得为负
        RETURN;                                  // 参数非法
    END_IF;
    IF (rH1 <= 0.0) OR (rH2 <= 0.0) OR (rNeed <= 0.0) THEN   // HLB 非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rW1 + rW2) <= 0.0 THEN                   // 合计非正
        RETURN;                                  // 参数非法
    END_IF;
    rHlb := (rW1 * rH1 + rW2 * rH2) / (rW1 + rW2);   // 加权 HLB
    rGap := rHlb - rNeed;                            // 与需求差
    IF ABS(rGap) <= 0.5 THEN                         // ±0.5 判匹配
        bOk := TRUE;                                 // 匹配
    END_IF;
    {F} := rHlb;                                     // 返回主值
""",
    "0.0 if (rW1<0.0 or rW2<0.0 or rH1<=0.0 or rH2<=0.0 or rNeed<=0.0 or (rW1+rW2)<=0.0) else (rW1*rH1+rW2*rH2)/(rW1+rW2)")

# z21 变换炉汽气比与 CO 变换率：X=(yin-yout)/(yin(1-yout))
FM.FAMS["z21"] = F(
    [('rSteam', 'REAL', '加入蒸汽量 kg/h'), ('rGas', 'REAL', '干原料气量 kg/h'),
     ('rYin', 'REAL', '入口 CO 干基摩尔分数'), ('rYout', 'REAL', '出口 CO 干基摩尔分数'),
     ('rRmin', 'REAL', '最低汽气比 kg/kg')],
    [('rR', 'REAL', '汽气比 kg/kg'), ('rConv', 'REAL', 'CO 变换率 %'), ('bOk', 'BOOL', '汽气比充足')],
    """
    rR := 0.0;                                   // 汽气比清零
    rConv := 0.0;                                // 变换率清零
    bOk := FALSE;                                // 默认不足
    IF (rSteam <= 0.0) OR (rGas <= 0.0) THEN     // 流量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rYin <= 0.0) OR (rYin > 1.0) OR (rYout < 0.0) THEN   // 摩尔分数越界
        RETURN;                                  // 参数非法
    END_IF;
    IF (rYout >= rYin) OR (rRmin <= 0.0) THEN    // 出口不低于入口
        RETURN;                                  // 参数非法
    END_IF;
    rR := rSteam / rGas;                         // 汽气比
    rConv := (rYin - rYout) / (rYin * (1.0 - rYout)) * 100.0;   // CO 变换率
    IF rR >= rRmin THEN                          // 汽气比达下限
        bOk := TRUE;                             // 充足
    END_IF;
    {F} := rConv;                                // 返回主值
""",
    "0.0 if (rSteam<=0.0 or rGas<=0.0 or rYin<=0.0 or rYin>1.0 or rYout<0.0 or rYout>=rYin or rRmin<=0.0) else (rYin-rYout)/(rYin*(1.0-rYout))*100.0")

# z22 幂律流体表观黏度：eta=K*gamma^(n-1)
FM.FAMS["z22"] = F(
    [('rK', 'REAL', '稠度系数 Pa·s^n'), ('rN', 'REAL', '幂律指数'), ('rGamma', 'REAL', '剪切速率 1/s')],
    [('rEta', 'REAL', '表观黏度 Pa·s'), ('rIdx', 'REAL', '剪切稀化指数'), ('bOk', 'BOOL', '剪切变稀')],
    """
    rEta := 0.0;                                 // 黏度清零
    rIdx := 0.0;                                 // 指数清零
    bOk := FALSE;                                // 默认非稀化
    IF (rK <= 0.0) OR (rGamma <= 0.0) THEN       // 稠度/剪切速率非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rN <= 0.0) OR (rN > 2.0) THEN            // 幂律指数越界
        RETURN;                                  // 参数非法
    END_IF;
    rIdx := rN - 1.0;                            // 指数偏差
    rEta := rK * EXPT(rGamma, rIdx);             // eta=K*gamma^(n-1)
    IF rN < 1.0 THEN                             // n<1 剪切变稀
        bOk := TRUE;                             // 稀化
    END_IF;
    {F} := rEta;                                 // 返回主值
""",
    "0.0 if (rK<=0.0 or rGamma<=0.0 or rN<=0.0 or rN>2.0) else rK*rGamma**(rN-1.0)")

ITEMS = [
    ('z01', 'FC_DL_PcbPanelCuPlatingThicknessCalc', 'DL_Process', 'FC',
     '多层板图形电镀线，阴极电流密度 3.0 A/dm2，电镀 62 min，电流效率 0.95，铜电化当量 1.186 g/(A·h)，铜密度 8.96 g/cm3，求孔铜厚度（μm）并核对 25 μm IPC 2 级下限。',
     ['PCB', '图形电镀', '孔铜厚度'], {'rJ': 3.0, 'rT': 62.0, 'rEff': 0.95, 'rEq': 1.186, 'rRho': 8.96}),

    ('z02', 'FC_DL_SlmLaserVolumeEnergyCalc', 'DL_Process', 'FC',
     '金属激光选区熔化设备成形 316L，激光功率 285 W，扫描速度 760 mm/s，扫描间距 0.11 mm，层厚 0.04 mm，求体能量密度（J/mm3），并按 55~90 J/mm3 窗口判致密度风险。',
     ['增材制造', '选区熔化', '体能量密度'], {'rP': 285.0, 'rV': 760.0, 'rHatch': 0.11, 'rLayer': 0.04}),

    ('z03', 'FC_DL_CfrpLaminateFiberVolumeCalc', 'DL_Process', 'FC',
     '碳纤维环氧层压板来料复检，纤维质量分数 62 %，纤维密度 1.78 g/cm3，环氧基体密度 1.20 g/cm3，求纤维体积分数（%）并与设计 55 % 比对。',
     ['复合材料', '碳纤维', '体积分数'], {'rWf': 62.0, 'rRhoF': 1.78, 'rRhoM': 1.20}),

    ('z04', 'FC_DL_GasLinePipeBurstPressureCalc', 'DL_Process', 'FC',
     '天然气支线用无缝钢管，外径 219.1 mm，公称壁厚 8.0 mm，腐蚀裕量 1.0 mm，材料许用应力 137 MPa，求允许工作压力（MPa）并对照 6.3 MPa 设计压力判是否满足。',
     ['钢管', '承压', '腐蚀裕量'], {'rS': 137.0, 'rT': 8.0, 'rD': 219.1, 'rCorr': 1.0}),

    ('z05', 'FC_DL_FlywheelUpsUsableEnergyCalc', 'DL_Process', 'FC',
     '数据中心飞轮 UPS 转子，转动惯量 96 kg·m2，最高转速 15 000 r/min，最低可用转速 7 500 r/min，求可释放能量（kWh）并与 15 s/800 kW 支撑需求比对。',
     ['飞轮', 'UPS', '可用能量'], {'rJm': 96.0, 'rRpm': 15000.0, 'rRpmMin': 7500.0}),

    ('z06', 'FC_DL_TramSupercapModuleEnergyCalc', 'DL_Process', 'FC',
     '有轨电车车载超级电容模组，模组电容 165 F，最高电压 750 V，放电终止电压 375 V，DC/DC 变换效率 0.94，求可用能量（kWh）与放电深度（%）。',
     ['超级电容', '车载储能', '可用能量'], {'rC': 165.0, 'rU1': 750.0, 'rU2': 375.0, 'rEff': 0.94}),

    ('z07', 'FC_DL_PumpedStorageCycleEffCalc', 'DL_Process', 'FC',
     '抽水蓄能电站日调节运行，日发电量 4 320 MWh，抽水耗电 5 760 MWh，平均扬程 428 m，求综合循环效率（%）、循环损失电量（MWh）与度电耗（kWh/kWh）。',
     ['抽水蓄能', '循环效率', '日调节'], {'rEg': 4320.0, 'rEp': 5760.0, 'rH': 428.0}),

    ('z08', 'FC_DL_SinterBasicityLimestoneDoseCalc', 'DL_Process', 'FC',
     '烧结配料调整，目标碱度 1.90，基准混合料 SiO2 5.2 kg/100kg、CaO 4.0 kg/100kg，石灰石 CaO 品位 52 %、SiO2 品位 1.5 %，求每 100 kg 基料的石灰石配加量（kg）。',
     ['烧结配料', '石灰石', '熔剂'], {'rR': 1.90, 'rSio2': 5.2, 'rCao': 4.0, 'rCaoL': 52.0, 'rSio2L': 1.5}),

    ('z09', 'FC_DL_DeepDrawCoefficientStepCalc', 'DL_Process', 'FC',
     '汽车覆盖件拉深工艺核算，坯料直径 320 mm，拉深件直径 168 mm，材料极限拉深系数 0.52，求总拉深系数与所需拉深次数，并判能否单次成形。',
     ['冲压', '拉深系数', '成形次数'], {'rD0': 320.0, 'rD1': 168.0, 'rMlim': 0.52}),

    ('z10', 'FC_DL_CarburizingCaseDepthCalc', 'DL_Process', 'FC',
     '齿轮渗碳淬火工艺核算，930 ℃ 扩散系数项 0.52 mm/h^0.5，保温 6 h，要求层深下限 1.10 mm，求渗碳层深（mm）与平均增速（mm/h）并判是否达下限。',
     ['热处理', '渗碳层深', '扩散'], {'rK': 0.52, 'rT': 6.0, 'rSpec': 1.10}),

    ('z11', 'FC_DL_NonwovenSpunbondOutputCalc', 'DL_Process', 'FC',
     '纺粘无纺布生产线，成网幅宽 3.2 m，线速度 62 m/min，面密度 45 g/m2，成品率 0.97，求小时产量（kg/h）与分钟产量（kg/min）用于班产核算。',
     ['无纺布', '纺粘', '产量'], {'rW': 3.2, 'rV': 62.0, 'rG': 45.0, 'rEff': 0.97}),

    ('z21', 'FC_DL_ShiftReactorSteamRatioConvCalc', 'DL_Process', 'FC',
     '合成氨中温变换炉核算，加入蒸汽 22 400 kg/h，干原料气 41 800 kg/h，入口 CO 干基摩尔分数 0.132，出口 0.0245，求汽气比（kg/kg）与 CO 变换率（%）并判汽气比是否达 0.35 下限。',
     ['合成氨', '变换炉', '汽气比'], {'rSteam': 22400.0, 'rGas': 41800.0, 'rYin': 0.132, 'rYout': 0.0245, 'rRmin': 0.35}),

    ('z13', 'FC_DL_NpkBlendNutrientWeightCalc', 'DL_Process', 'FC',
     '掺混肥配方核算，磷酸一铵 42 %（N 11 %）、尿素 30 %（N 46 %）、氯化钾 27 %（N 0 %），求成品氮养分（%）与配比合计（%）并判配比是否归一。',
     ['复合肥', '掺混', '养分核算'], {'rW1': 42.0, 'rN1': 11.0, 'rW2': 30.0, 'rN2': 46.0, 'rW3': 27.0, 'rN3': 0.0}),

    ('z22', 'FC_DL_CreamPowerLawApparentViscosityCalc', 'DL_Process', 'FC',
     '膏霜灌装前流变复检，稠度系数 8.5 Pa·s^n，幂律指数 0.42，灌装剪切速率 10 1/s，求表观黏度（Pa·s）与剪切稀化指数并判是否属剪切变稀体系。',
     ['膏霜', '流变', '幂律'], {'rK': 8.5, 'rN': 0.42, 'rGamma': 10.0}),
]
