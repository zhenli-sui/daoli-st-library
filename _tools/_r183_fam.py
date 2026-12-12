# -*- coding: utf-8 -*-
"""R183 公式族模板库（全新 30 族，与 R182 的 f01~f47/g01~g10/h01~h16/i01~i14 零重叠）。

约定：
- body 用 {F} 代函数名，其余 {x} 代入参数名；每行必带同行 // 注释（R5）。
- py 与 body 同构闭式，验收向量由 emit 回代生成，禁止手写。
- 所有除法前置零闸（R4）；无 PI 常量，圆周率写字面量 3.14159265。
"""


def F(ins, outs, body, py, locs=(), ret="REAL", deps=None):
    return dict(ins=ins, outs=outs, body=body, py=py, locs=list(locs), ret=ret, deps=deps)


OK = ("bOk", "BOOL", "数据有效")
PI = "3.14159265"

# ---------------- c01 湿法脱硫石灰石耗量 ----------------
c01 = F(
    [("rQv", "REAL", "标态烟气量 m3/h"), ("rCin", "REAL", "入口 SO2 mg/m3"),
     ("rCout", "REAL", "出口 SO2 mg/m3"), ("rPurity", "REAL", "石灰石纯度 %"),
     ("rCaS", "REAL", "钙硫比 mol/mol")],
    [("rLime", "REAL", "石灰石耗量 kg/h"), OK],
    """    rLime := 0.0;                                // 耗量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQv <= 0.0) OR (rPurity <= 0.0) THEN    // 烟气量或纯度非正
        RETURN;                                 // 仪表故障直接返回
    END_IF;
    IF (rCout >= rCin) OR (rCaS <= 0.0) THEN   // 无脱除量或钙硫比非法
        RETURN;                                 // 不倒算负耗量
    END_IF;
    rRem := rCin - rCout;                       // 实际脱除浓度 mg/m3
    rLime := rQv * rRem * 1.0E-6 * (100.0 / 64.0) * (100.0 / rPurity) * rCaS;  // 摩尔折算×纯度×钙硫比
    bOk := TRUE;                                // 计算有效
    {F} := rLime;                               // 返回主值
""",
    "0.0 if (rQv<=0.0 or rPurity<=0.0 or rCout>=rCin or rCaS<=0.0) else rQv*(rCin-rCout)*1.0e-6*(100.0/64.0)*(100.0/rPurity)*rCaS",
    locs=[("rRem", "REAL", "脱除浓度 mg/m3")],
)

# ---------------- c02 旋风除尘器分割粒径 ----------------
c02 = F(
    [("rMu", "REAL", "气体动力粘度 Pa·s"), ("rB", "REAL", "入口宽度 m"),
     ("rN", "REAL", "气流旋转圈数"), ("rRhoP", "REAL", "颗粒密度 kg/m3"),
     ("rVi", "REAL", "入口流速 m/s")],
    [("rD50", "REAL", "分割粒径 um"), OK],
    """    rD50 := 0.0;                                // 粒径默认清零
    bOk := FALSE;                               // 默认无效
    IF (rMu <= 0.0) OR (rB <= 0.0) OR (rN <= 0.0) THEN   // 粘度/宽度/圈数非正
        RETURN;                                 // 物性缺失返回零
    END_IF;
    IF (rRhoP <= 0.0) OR (rVi <= 0.0) THEN      // 密度或入口速度非正
        RETURN;                                 // 无工况返回零
    END_IF;
    rTmp := 9.0 * rMu * rB / (2.0 * 3.14159265 * rN * rRhoP * rVi);  // 平衡轨道式分子项
    IF rTmp <= 0.0 THEN                         // 分子项非正
        RETURN;                                 // 不取负根
    END_IF;
    rD50 := SQRT(rTmp) * 1.0E6;                 // 开方转微米
    bOk := TRUE;                                // 有效
    {F} := rD50;                                // 返回主值
""",
    "0.0 if (rMu<=0.0 or rB<=0.0 or rN<=0.0 or rRhoP<=0.0 or rVi<=0.0) else (9.0*rMu*rB/(2.0*3.14159265*rN*rRhoP*rVi))**0.5*1.0e6",
    locs=[("rTmp", "REAL", "开方前中间量")],
)

# ---------------- c03 二元精馏最小回流比 ----------------
c03 = F(
    [("rXd", "REAL", "塔顶轻组分摩尔分率"), ("rXf", "REAL", "进料轻组分摩尔分率"),
     ("rAlpha", "REAL", "相对挥发度")],
    [("rRmin", "REAL", "最小回流比"), OK],
    """    rRmin := 0.0;                               // 回流比默认清零
    bOk := FALSE;                               // 默认无效
    IF (rAlpha <= 1.0) OR (rXf <= 0.0) THEN     // 挥发度必须>1、进料非零
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rXd <= rXf) OR (rXd >= 1.0) THEN        // 分离要求不成立
        RETURN;                                 // 塔顶必须高于进料
    END_IF;
    rYf := rAlpha * rXf / (1.0 + rAlpha * rXf - rXf);    // 进料板平衡气相组成
    IF rYf <= rXf THEN                          // 平衡线无分离能力
        RETURN;                                 // 不倒算负回流比
    END_IF;
    rRmin := (rXd - rYf) / (rYf - rXf);         // 泡点进料最小回流比
    bOk := TRUE;                                // 有效
    {F} := rRmin;                               // 返回主值
""",
    "0.0 if (rAlpha<=1.0 or rXf<=0.0 or rXd<=rXf or rXd>=1.0) else (rXd-(rAlpha*rXf/(1.0+rAlpha*rXf-rXf)))/((rAlpha*rXf/(1.0+rAlpha*rXf-rXf))-rXf)",
    locs=[("rYf", "REAL", "进料板平衡气相组成")],
)

# ---------------- c04 压缩机多变效率 ----------------
c04 = F(
    [("rK", "REAL", "绝热指数 k"), ("rNpol", "REAL", "实测多变指数 n")],
    [("rEff", "REAL", "多变效率 %"), OK],
    """    rEff := 0.0;                                // 效率默认清零
    bOk := FALSE;                               // 默认无效
    IF (rK <= 1.0) OR (rNpol <= 1.0) THEN       // 两指数必须>1
        RETURN;                                 // 参数非法返回
    END_IF;
    rA1 := (rK - 1.0) / rK;                     // 绝热指数项
    rA2 := (rNpol - 1.0) / rNpol;               // 多变指数项
    IF rA2 <= 0.0 THEN                          // 分母非正
        RETURN;                                 // 不做除零
    END_IF;
    rEff := rA1 / rA2 * 100.0;                  // 多变效率=绝热项/多变项
    bOk := TRUE;                                // 有效
    {F} := rEff;                                // 返回主值
""",
    "0.0 if (rK<=1.0 or rNpol<=1.0) else ((rK-1.0)/rK)/((rNpol-1.0)/rNpol)*100.0",
    locs=[("rA1", "REAL", "绝热指数项"), ("rA2", "REAL", "多变指数项")],
)

# ---------------- c05 冷却塔蒸发水量 ----------------
c05 = F(
    [("rQc", "REAL", "循环水量 m3/h"), ("rRange", "REAL", "进出水温差 K"),
     ("rFactor", "REAL", "蒸发系数 1/K")],
    [("rEvap", "REAL", "蒸发损失 m3/h"), OK],
    """    rEvap := 0.0;                               // 蒸发量清零
    bOk := FALSE;                               // 默认无效
    IF (rQc <= 0.0) OR (rFactor <= 0.0) THEN    // 水量或系数非正
        RETURN;                                 // 无工况返回零
    END_IF;
    IF rRange <= 0.0 THEN                       // 温差必须为正
        RETURN;                                 // 不倒算负蒸发
    END_IF;
    rEvap := rQc * rRange * rFactor;            // 蒸发≈水量×温差×系数
    bOk := TRUE;                                // 有效
    {F} := rEvap;                               // 返回主值
""",
    "0.0 if (rQc<=0.0 or rFactor<=0.0 or rRange<=0.0) else rQc*rRange*rFactor",
)

# ---------------- c06 疏水阀排量 ----------------
c06 = F(
    [("rCd", "REAL", "流量系数 0~1"), ("rA", "REAL", "阀孔面积 mm2"),
     ("rDp", "REAL", "阀前后压差 bar"), ("rRho", "REAL", "凝结水密度 kg/m3")],
    [("rW", "REAL", "排量 kg/h"), OK],
    """    rW := 0.0;                                  // 排量清零
    bOk := FALSE;                               // 默认无效
    IF (rCd <= 0.0) OR (rCd > 1.0) THEN         // 系数须在 (0,1]
        RETURN;                                 // 越界返回零
    END_IF;
    IF (rA <= 0.0) OR (rDp <= 0.0) OR (rRho <= 0.0) THEN   // 面积/压差/密度非正
        RETURN;                                 // 无工况返回零
    END_IF;
    rVel := SQRT(2.0 * rDp * 1.0E5 * rRho);     // 孔口理想流速 m/s
    rW := rCd * rA * 1.0E-6 * rVel * rRho * 3600.0;   // 面积×流速×密度×时基
    bOk := TRUE;                                // 有效
    {F} := rW;                                  // 返回主值
""",
    "0.0 if (rCd<=0.0 or rCd>1.0 or rA<=0.0 or rDp<=0.0 or rRho<=0.0) else rCd*rA*1.0e-6*(2.0*rDp*1.0e5*rRho)**0.5*rRho*3600.0",
    locs=[("rVel", "REAL", "理想流速 m/s")],
)

# ---------------- c07 管道热伸长 ----------------
c07 = F(
    [("rLen", "REAL", "管道长度 m"), ("rT1", "REAL", "安装温度 ℃"),
     ("rT2", "REAL", "运行温度 ℃"), ("rAlpha", "REAL", "线膨胀系数 1e-6/K")],
    [("rDl", "REAL", "热伸长量 mm"), OK],
    """    rDl := 0.0;                                 // 伸长量清零
    bOk := FALSE;                               // 默认无效
    IF (rLen <= 0.0) OR (rAlpha <= 0.0) THEN    // 长度或系数非正
        RETURN;                                 // 无工况返回零
    END_IF;
    rDt := rT2 - rT1;                           // 温差 K
    IF rDt = 0.0 THEN                           // 无温差
        bOk := TRUE;                            // 伸长确为零，判有效
        {F} := rDl;                             // 返回零
        RETURN;                                 // 提前出口
    END_IF;
    rDl := rAlpha * 1.0E-6 * rLen * 1000.0 * rDt;   // α·L·ΔT 转毫米
    bOk := TRUE;                                // 有效
    {F} := rDl;                                 // 返回主值
""",
    "0.0 if (rLen<=0.0 or rAlpha<=0.0) else rAlpha*1.0e-6*rLen*1000.0*(rT2-rT1)",
    locs=[("rDt", "REAL", "温差 K")],
)

# ---------------- c08 离心泵比转速 ----------------
c08 = F(
    [("rN", "REAL", "转速 r/min"), ("rQv", "REAL", "流量 m3/s"),
     ("rH", "REAL", "单级扬程 m")],
    [("rNs", "REAL", "比转速"), OK],
    """    rNs := 0.0;                                 // 比转速清零
    bOk := FALSE;                               // 默认无效
    IF (rN <= 0.0) OR (rQv <= 0.0) THEN         // 转速/流量非正
        RETURN;                                 // 无工况返回零
    END_IF;
    IF rH <= 0.0 THEN                           // 扬程必须为正
        RETURN;                                 // 不开负根
    END_IF;
    rNs := 3.65 * rN * SQRT(rQv) / EXPT(rH, 0.75);   // 中国泵业惯用比转速式
    bOk := TRUE;                                // 有效
    {F} := rNs;                                 // 返回主值
""",
    "0.0 if (rN<=0.0 or rQv<=0.0 or rH<=0.0) else 3.65*rN*(rQv**0.5)/(rH**0.75)",
)

# ---------------- c09 电机绕组温升与余量 ----------------
c09 = F(
    [("rI", "REAL", "相电流 A"), ("rR", "REAL", "单相绕组电阻 Ω"),
     ("rRth", "REAL", "热阻 K/W"), ("rTamb", "REAL", "环境温度 ℃"),
     ("rTmax", "REAL", "绝缘允许温度 ℃")],
    [("rRise", "REAL", "稳态温升 K"), ("rMargin", "REAL", "温度余量 K"), OK],
    """    rRise := 0.0;                               // 温升清零
    rMargin := 0.0;                             // 余量清零
    bOk := FALSE;                               // 默认无效
    IF (rI < 0.0) OR (rR <= 0.0) OR (rRth <= 0.0) THEN   // 电流负/电阻热阻非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF rTmax <= rTamb THEN                      // 允许温度不高于环境
        RETURN;                                 // 无裕度可言，判无效
    END_IF;
    rCu := 3.0 * rI * rI * rR;                  // 三相铜损 W
    rRise := rCu * rRth;                        // 一阶热网络稳态温升
    rMargin := (rTmax - rTamb) - rRise;         // 剩余温度裕度
    bOk := TRUE;                                // 有效
    {F} := rRise;                               // 返回温升主值
""",
    "0.0 if (rI<0.0 or rR<=0.0 or rRth<=0.0 or rTmax<=rTamb) else 3.0*rI*rI*rR*rRth",
    locs=[("rCu", "REAL", "三相铜损 W")],
)

# ---------------- c10 三相电缆电压降 ----------------
c10 = F(
    [("rI", "REAL", "负荷电流 A"), ("rLen", "REAL", "线路长度 km"),
     ("rR", "REAL", "电阻 Ω/km"), ("rX", "REAL", "电抗 Ω/km"),
     ("rPf", "REAL", "功率因数 0~1"), ("rUn", "REAL", "线电压 V")],
    [("rDu", "REAL", "电压降 %"), OK],
    """    rDu := 0.0;                                 // 压降清零
    bOk := FALSE;                               // 默认无效
    IF (rI <= 0.0) OR (rLen <= 0.0) OR (rUn <= 0.0) THEN   // 电流/长度/电压非正
        RETURN;                                 // 无工况返回零
    END_IF;
    IF (rPf <= 0.0) OR (rPf > 1.0) THEN         // 功率因数须在 (0,1]
        RETURN;                                 // 越界返回零
    END_IF;
    rSin := SQRT(1.0 - rPf * rPf);              // 由功率因数求正弦
    rDu := 173.205 * rI * rLen * (rR * rPf + rX * rSin) / rUn;   // √3×100 并入系数
    bOk := TRUE;                                // 有效
    {F} := rDu;                                 // 返回主值
""",
    "0.0 if (rI<=0.0 or rLen<=0.0 or rUn<=0.0 or rPf<=0.0 or rPf>1.0) else 173.205*rI*rLen*(rR*rPf+rX*(1.0-rPf*rPf)**0.5)/rUn",
    locs=[("rSin", "REAL", "功率因数正弦")],
)

# ---------------- c11 配电变压器效率 ----------------
c11 = F(
    [("rSn", "REAL", "额定容量 kVA"), ("rPf", "REAL", "负载功率因数"),
     ("rP0", "REAL", "空载损耗 kW"), ("rPk", "REAL", "额定负载损耗 kW")],
    [("rEff", "REAL", "运行效率 %"), OK],
    """    rEff := 0.0;                                // 效率清零
    bOk := FALSE;                               // 默认无效
    IF (rSn <= 0.0) OR (rP0 <= 0.0) THEN        // 容量或空载损耗非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rPf <= 0.0) OR (rPf > 1.0) THEN         // 功率因数须在 (0,1]
        RETURN;                                 // 越界返回零
    END_IF;
    rPout := rSn * rPf;                         // 输出有功 kW
    rLoss := rP0 + rPf * rPf * rPk;             // 铁损+铜损（β=cosφ 近似负载率）
    IF (rPout + rLoss) <= 0.0 THEN              // 总功率非正
        RETURN;                                 // 不做除零
    END_IF;
    rEff := rPout / (rPout + rLoss) * 100.0;    // 效率百分比
    bOk := TRUE;                                // 有效
    {F} := rEff;                                // 返回主值
""",
    "0.0 if (rSn<=0.0 or rP0<=0.0 or rPf<=0.0 or rPf>1.0) else (rSn*rPf)/((rSn*rPf)+(rP0+rPf*rPf*rPk))*100.0",
    locs=[("rPout", "REAL", "输出有功 kW"), ("rLoss", "REAL", "总损耗 kW")],
)

# ---------------- c12 单根垂直接地极电阻 ----------------
c12 = F(
    [("rRho", "REAL", "土壤电阻率 Ω·m"), ("rLen", "REAL", "接地极长度 m"),
     ("rDia", "REAL", "接地极直径 m")],
    [("rRg", "REAL", "接地电阻 Ω"), OK],
    """    rRg := 0.0;                                 // 接地电阻清零
    bOk := FALSE;                               // 默认无效
    IF (rRho <= 0.0) OR (rLen <= 0.0) THEN      // 电阻率/长度非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rDia <= 0.0) OR (rDia >= rLen) THEN     // 直径须小于长度
        RETURN;                                 // 几何不合理返回
    END_IF;
    rLn := LN(4.0 * rLen / rDia);               // Dwight 式对数项
    IF (rLn - 1.0) <= 0.0 THEN                  // 对数项不足以成正值
        RETURN;                                 // 不输出负电阻
    END_IF;
    rRg := rRho / (2.0 * 3.14159265 * rLen) * (rLn - 1.0);   // 单根垂直极电阻
    bOk := TRUE;                                // 有效
    {F} := rRg;                                 // 返回主值
""",
    "0.0 if (rRho<=0.0 or rLen<=0.0 or rDia<=0.0 or rDia>=rLen) else (rRho/(2.0*3.14159265*rLen))*(math.log(4.0*rLen/rDia)-1.0)",
    locs=[("rLn", "REAL", "对数项")],
)

# ---------------- c13 电弧炉吨钢电耗 ----------------
c13 = F(
    [("rP", "REAL", "有功功率 MW"), ("rT", "REAL", "通电时间 min"),
     ("rM", "REAL", "出钢量 t")],
    [("rKwhT", "REAL", "吨钢电耗 kWh/t"), OK],
    """    rKwhT := 0.0;                               // 电耗清零
    bOk := FALSE;                               // 默认无效
    IF (rP <= 0.0) OR (rT <= 0.0) OR (rM <= 0.0) THEN   // 功率/时间/钢水非正
        RETURN;                                 // 无工况返回零
    END_IF;
    rKwhT := rP * 1000.0 * rT / 60.0 / rM;      // MW·min 折 kWh 再除吨位
    bOk := TRUE;                                // 有效
    {F} := rKwhT;                               // 返回主值
""",
    "0.0 if (rP<=0.0 or rT<=0.0 or rM<=0.0) else rP*1000.0*rT/60.0/rM",
)

# ---------------- c14 连铸拉坯速度 ----------------
c14 = F(
    [("rQ", "REAL", "浇注钢水量 t/h"), ("rW", "REAL", "铸坯宽度 mm"),
     ("rTh", "REAL", "铸坯厚度 mm"), ("rRho", "REAL", "钢液密度 t/m3")],
    [("rV", "REAL", "拉坯速度 m/min"), OK],
    """    rV := 0.0;                                  // 拉速清零
    bOk := FALSE;                               // 默认无效
    IF (rQ <= 0.0) OR (rW <= 0.0) OR (rTh <= 0.0) THEN   // 流量/断面非正
        RETURN;                                 // 无工况返回零
    END_IF;
    IF rRho <= 0.0 THEN                         // 密度必须为正
        RETURN;                                 // 参数非法返回
    END_IF;
    rA := rW * rTh * 1.0E-6;                    // 断面面积 m2
    rV := (rQ / 60.0) / (rA * rRho);            // 质量流/断面/密度
    bOk := TRUE;                                // 有效
    {F} := rV;                                  // 返回主值
""",
    "0.0 if (rQ<=0.0 or rW<=0.0 or rTh<=0.0 or rRho<=0.0) else (rQ/60.0)/((rW*rTh*1.0e-6)*rRho)",
    locs=[("rA", "REAL", "断面面积 m2")],
)

# ---------------- c15 板带轧制力 ----------------
c15 = F(
    [("rKf", "REAL", "变形抗力 MPa"), ("rR", "REAL", "工作辊半径 mm"),
     ("rDh", "REAL", "压下量 mm"), ("rW", "REAL", "板宽 mm")],
    [("rF", "REAL", "轧制力 kN"), OK],
    """    rF := 0.0;                                  // 轧制力清零
    bOk := FALSE;                               // 默认无效
    IF (rKf <= 0.0) OR (rR <= 0.0) OR (rW <= 0.0) THEN   // 变形抗力/辊径/板宽非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF rDh <= 0.0 THEN                          // 压下量必须为正
        RETURN;                                 // 无压下返回零
    END_IF;
    rLc := SQRT(rR * rDh);                      // 接触弧长 mm
    rF := 1.15 * rKf * rLc * rW / 1000.0;       // 应力×弧长×宽度，N 折 kN
    bOk := TRUE;                                // 有效
    {F} := rF;                                  // 返回主值
""",
    "0.0 if (rKf<=0.0 or rR<=0.0 or rW<=0.0 or rDh<=0.0) else 1.15*rKf*(rR*rDh)**0.5*rW/1000.0",
    locs=[("rLc", "REAL", "接触弧长 mm")],
)

# ---------------- c16 球磨机钢球装载量 ----------------
c16 = F(
    [("rPhi", "REAL", "钢球填充率 0~0.55"), ("rD", "REAL", "磨机有效内径 m"),
     ("rLen", "REAL", "磨机有效长度 m")],
    [("rG", "REAL", "装球量 t"), OK],
    """    rG := 0.0;                                  // 装球量清零
    bOk := FALSE;                               // 默认无效
    IF (rPhi <= 0.0) OR (rPhi > 0.55) THEN      // 填充率须在 (0,0.55]
        RETURN;                                 // 越界返回零
    END_IF;
    IF (rD <= 0.0) OR (rLen <= 0.0) THEN        // 直径/长度非正
        RETURN;                                 // 参数非法返回
    END_IF;
    rG := 4.5 * rPhi * rD * rD * rLen;          // 钢球堆密度经验式
    bOk := TRUE;                                // 有效
    {F} := rG;                                  // 返回主值
""",
    "0.0 if (rPhi<=0.0 or rPhi>0.55 or rD<=0.0 or rLen<=0.0) else 4.5*rPhi*rD*rD*rLen",
)

# ---------------- c17 玻璃熔窑单位热耗 ----------------
c17 = F(
    [("rFuel", "REAL", "燃料流量 m3/h"), ("rLhv", "REAL", "低位热值 kJ/m3"),
     ("rPull", "REAL", "出料量 t/d")],
    [("rQ", "REAL", "单位热耗 kJ/kg"), OK],
    """    rQ := 0.0;                                  // 单位热耗清零
    bOk := FALSE;                               // 默认无效
    IF (rFuel <= 0.0) OR (rLhv <= 0.0) THEN     // 燃料量/热值非正
        RETURN;                                 // 无工况返回零
    END_IF;
    IF rPull <= 0.0 THEN                        // 出料量必须为正
        RETURN;                                 // 不做除零
    END_IF;
    rQ := rFuel * rLhv / (rPull * 1000.0 / 24.0);   // 热入量/小时产量
    bOk := TRUE;                                // 有效
    {F} := rQ;                                  // 返回主值
""",
    "0.0 if (rFuel<=0.0 or rLhv<=0.0 or rPull<=0.0) else rFuel*rLhv/(rPull*1000.0/24.0)",
)

# ---------------- c18 污泥龄 SRT ----------------
c18 = F(
    [("rV", "REAL", "曝气池容积 m3"), ("rX", "REAL", "混合液浓度 mg/L"),
     ("rQw", "REAL", "剩余污泥量 m3/d"), ("rXr", "REAL", "回流污泥浓度 mg/L")],
    [("rSrt", "REAL", "污泥龄 d"), OK],
    """    rSrt := 0.0;                                // 污泥龄清零
    bOk := FALSE;                               // 默认无效
    IF (rV <= 0.0) OR (rX <= 0.0) THEN          // 池容/浓度非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rQw <= 0.0) OR (rXr <= 0.0) THEN        // 排泥量/回流浓度非正
        RETURN;                                 // 不做除零
    END_IF;
    rSrt := rV * rX / (rQw * rXr);              // 系统泥量/日排泥量
    bOk := TRUE;                                // 有效
    {F} := rSrt;                                // 返回主值
""",
    "0.0 if (rV<=0.0 or rX<=0.0 or rQw<=0.0 or rXr<=0.0) else rV*rX/(rQw*rXr)",
)

# ---------------- c19 曝气需氧量 ----------------
c19 = F(
    [("rQ", "REAL", "进水流量 m3/d"), ("rSo", "REAL", "进水 BOD mg/L"),
     ("rSe", "REAL", "出水 BOD mg/L"), ("rV", "REAL", "池容 m3"),
     ("rX", "REAL", "污泥浓度 mg/L"), ("rA", "REAL", "合成系数 kgO2/kgBOD"),
     ("rB", "REAL", "内源系数 1/d")],
    [("rO2", "REAL", "需氧量 kg/d"), OK],
    """    rO2 := 0.0;                                 // 需氧量清零
    bOk := FALSE;                               // 默认无效
    IF (rQ <= 0.0) OR (rV <= 0.0) OR (rX <= 0.0) THEN   // 流量/池容/浓度非正
        RETURN;                                 // 无工况返回零
    END_IF;
    IF (rA <= 0.0) OR (rB <= 0.0) THEN          // 两系数须为正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF rSe >= rSo THEN                          // 无去除量
        RETURN;                                 // 不倒算负需氧
    END_IF;
    rSyn := rA * rQ * (rSo - rSe);              // 合成氧化需氧 g/d
    rEnd := rB * rV * rX;                       // 内源呼吸需氧 g/d
    rO2 := (rSyn + rEnd) / 1000.0;              // 合计折 kg/d
    bOk := TRUE;                                // 有效
    {F} := rO2;                                 // 返回主值
""",
    "0.0 if (rQ<=0.0 or rV<=0.0 or rX<=0.0 or rA<=0.0 or rB<=0.0 or rSe>=rSo) else (rA*rQ*(rSo-rSe)+rB*rV*rX)/1000.0",
    locs=[("rSyn", "REAL", "合成需氧 g/d"), ("rEnd", "REAL", "内源需氧 g/d")],
)

# ---------------- c20 反渗透膜通量 ----------------
c20 = F(
    [("rQp", "REAL", "产水量 m3/h"), ("rA", "REAL", "膜面积 m2")],
    [("rFlux", "REAL", "膜通量 L/(m2·h)"), OK],
    """    rFlux := 0.0;                               // 通量清零
    bOk := FALSE;                               // 默认无效
    IF (rQp <= 0.0) OR (rA <= 0.0) THEN         // 产水量/膜面积非正
        RETURN;                                 // 无工况返回零
    END_IF;
    rFlux := rQp * 1000.0 / rA;                 // m3 折 L 再除面积
    IF rFlux < 5.0 THEN                         // 低于设计下限（浓差极化风险）
        bOk := FALSE;                           // 标记为低通量异常
        RETURN;                                 // 仍返回实测值
    END_IF;
    bOk := TRUE;                                // 通量在合理区间
    {F} := rFlux;                               // 返回主值
""",
    "0.0 if (rQp<=0.0 or rA<=0.0) else rQp*1000.0/rA",
)

# ---------------- c21 巴氏杀菌 F 值 ----------------
c21 = F(
    [("rT", "REAL", "杀菌温度 ℃"), ("rTime", "REAL", "保持时间 min"),
     ("rZ", "REAL", "z 值 ℃")],
    [("rF", "REAL", "F 值 min"), OK],
    """    rF := 0.0;                                  // F 值清零
    bOk := FALSE;                               // 默认无效
    IF (rTime <= 0.0) OR (rZ <= 0.0) THEN       // 时间/z 值非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rT <= 0.0) OR (rT > 160.0) THEN         // 温度超物理区间
        RETURN;                                 // 仪表故障返回零
    END_IF;
    rF := rTime * EXPT(10.0, (rT - 121.1) / rZ);   // 致死率折算到 121.1℃
    bOk := TRUE;                                // 有效
    {F} := rF;                                  // 返回主值
""",
    "0.0 if (rTime<=0.0 or rZ<=0.0 or rT<=0.0 or rT>160.0) else rTime*(10.0**((rT-121.1)/rZ))",
)

# ---------------- c22 发酵罐 KLa ----------------
c22 = F(
    [("rC1", "REAL", "停气初始溶氧 mg/L"), ("rC2", "REAL", "终止溶氧 mg/L"),
     ("rDt", "REAL", "间隔时间 s")],
    [("rKla", "REAL", "体积传质系数 1/h"), OK],
    """    rKla := 0.0;                                // KLa 清零
    bOk := FALSE;                               // 默认无效
    IF (rC2 <= 0.0) OR (rDt <= 0.0) THEN        // 终止浓度/时间非正
        RETURN;                                 // 不做除零
    END_IF;
    IF rC1 <= rC2 THEN                          // 未发生脱氧
        RETURN;                                 // 无法反算 KLa
    END_IF;
    rKla := LN(rC1 / rC2) / rDt * 3600.0;       // 动态法 1/s 折 1/h
    bOk := TRUE;                                // 有效
    {F} := rKla;                                // 返回主值
""",
    "0.0 if (rC2<=0.0 or rDt<=0.0 or rC1<=rC2) else math.log(rC1/rC2)/rDt*3600.0",
)

# ---------------- c23 织机理论产量 ----------------
c23 = F(
    [("rRpm", "REAL", "主轴转速 r/min"), ("rWeft", "REAL", "纬密 根/10cm"),
     ("rEff", "REAL", "运转效率 0~1")],
    [("rMph", "REAL", "理论产量 m/h"), OK],
    """    rMph := 0.0;                                // 产量清零
    bOk := FALSE;                               // 默认无效
    IF (rRpm <= 0.0) OR (rWeft <= 0.0) THEN     // 转速/纬密非正
        RETURN;                                 // 无工况返回零
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN       // 效率须在 (0,1]
        RETURN;                                 // 越界返回零
    END_IF;
    rMph := rRpm * 60.0 * rEff / (rWeft * 10.0);   // 每小时纬数/每米纬数
    bOk := TRUE;                                // 有效
    {F} := rMph;                                // 返回主值
""",
    "0.0 if (rRpm<=0.0 or rWeft<=0.0 or rEff<=0.0 or rEff>1.0) else rRpm*60.0*rEff/(rWeft*10.0)",
)

# ---------------- c24 注塑锁模力 ----------------
c24 = F(
    [("rPc", "REAL", "型腔压力 bar"), ("rA", "REAL", "制品投影面积 cm2"),
     ("rSafety", "REAL", "安全系数 ≥1")],
    [("rF", "REAL", "所需锁模力 kN"), OK],
    """    rF := 0.0;                                  // 锁模力清零
    bOk := FALSE;                               // 默认无效
    IF (rPc <= 0.0) OR (rA <= 0.0) THEN         // 压力/面积非正
        RETURN;                                 // 无工况返回零
    END_IF;
    IF rSafety < 1.0 THEN                       // 安全系数不得小于 1
        RETURN;                                 // 参数非法返回
    END_IF;
    rF := rPc * rA / 100.0 * rSafety;           // bar·cm2 折 kN 再乘裕度
    bOk := TRUE;                                // 有效
    {F} := rF;                                  // 返回主值
""",
    "0.0 if (rPc<=0.0 or rA<=0.0 or rSafety<1.0) else rPc*rA/100.0*rSafety",
)

# ================= D 路径：控制/诊断/功能安全 =================

# ---------------- d01 二自由度 PI（设定值加权） ----------------
d01 = F(
    [("rKp", "REAL", "比例增益"), ("rB", "REAL", "设定值权重 0~1"),
     ("rSp", "REAL", "设定值"), ("rPv", "REAL", "过程测量值"),
     ("rKi", "REAL", "积分增益 1/s"), ("rIsum", "REAL", "调用方持有的积分项")],
    [("rU", "REAL", "控制输出"), OK],
    """    rU := 0.0;                                  // 输出清零
    bOk := FALSE;                               // 默认无效
    IF rKp <= 0.0 THEN                          // 增益必须为正
        RETURN;                                 // 反作用回路请由调用方取负
    END_IF;
    IF (rB < 0.0) OR (rB > 1.0) THEN            // 权重须在 [0,1]
        RETURN;                                 // 越界返回零
    END_IF;
    IF rKi < 0.0 THEN                           // 积分增益不得为负
        RETURN;                                 // 参数非法返回
    END_IF;
    rP := rKp * (rB * rSp - rPv);               // 加权比例项（设定值阶跃软启动）
    rI := rKi * rIsum;                          // 积分项由调用方累积
    rU := rP + rI;                              // 并联型 PI 输出
    bOk := TRUE;                                // 有效
    {F} := rU;                                  // 返回主值
""",
    "0.0 if (rKp<=0.0 or rB<0.0 or rB>1.0 or rKi<0.0) else rKp*(rB*rSp-rPv)+rKi*rIsum",
    locs=[("rP", "REAL", "比例项"), ("rI", "REAL", "积分项")],
)

# ---------------- d02 抗积分饱和反算 ----------------
d02 = F(
    [("rU", "REAL", "未限幅输出"), ("rUlim", "REAL", "限幅后输出"),
     ("rKp", "REAL", "比例增益"), ("rTs", "REAL", "采样周期 s")],
    [("rCorr", "REAL", "积分回退量"), OK],
    """    rCorr := 0.0;                               // 回退量清零
    bOk := FALSE;                               // 默认无效
    IF (rKp <= 0.0) OR (rTs <= 0.0) THEN        // 增益/周期非正
        RETURN;                                 // 参数非法返回
    END_IF;
    rDev := rUlim - rU;                         // 限幅偏差
    IF ABS(rDev) < 1.0E-9 THEN                  // 未发生限幅
        bOk := TRUE;                            // 无需回退但判有效
        {F} := rCorr;                           // 返回零
        RETURN;                                 // 提前出口
    END_IF;
    rCorr := rDev / (rKp * rTs);                // back-calculation 回退速率
    bOk := TRUE;                                // 有效
    {F} := rCorr;                               // 返回主值
""",
    "0.0 if (rKp<=0.0 or rTs<=0.0) else (rUlim-rU)/(rKp*rTs)",
    locs=[("rDev", "REAL", "限幅偏差")],
)

# ---------------- d03 带滞环的死区偏差 ----------------
d03 = F(
    [("rSp", "REAL", "设定值"), ("rPv", "REAL", "测量值"),
     ("rDb", "REAL", "死区半宽"), ("rHys", "REAL", "滞环宽度"),
     ("rPrevAbs", "REAL", "上周期有效偏差绝对值")],
    [("rErr", "REAL", "死区补偿后偏差"), OK],
    """    rErr := 0.0;                                // 偏差清零
    bOk := FALSE;                               // 默认无效
    IF (rDb < 0.0) OR (rHys < 0.0) THEN         // 死区/滞环不得为负
        RETURN;                                 // 参数非法返回
    END_IF;
    rRaw := rSp - rPv;                          // 原始偏差
    rAbs := ABS(rRaw);                          // 绝对偏差
    IF rAbs <= rDb THEN                         // 落在死区内
        bOk := TRUE;                            // 输出为零属正常
        {F} := rErr;                            // 返回零
        RETURN;                                 // 提前出口
    END_IF;
    IF (rPrevAbs <= rDb) AND (rAbs < rDb + rHys) THEN   // 未穿越滞环上限
        bOk := TRUE;                            // 保持不动，避免抖振
        {F} := rErr;                            // 返回零
        RETURN;                                 // 提前出口
    END_IF;
    IF rRaw > 0.0 THEN                          // 正向偏差
        rErr := rRaw - rDb;                     // 扣掉死区保持线性
    ELSE                                        // 负向偏差
        rErr := rRaw + rDb;                     // 对称补偿
    END_IF;
    bOk := TRUE;                                // 有效
    {F} := rErr;                                // 返回主值
""",
    "0.0 if (rDb<0.0 or rHys<0.0) else (0.0 if abs(rSp-rPv)<=rDb or (rPrevAbs<=rDb and abs(rSp-rPv)<rDb+rHys) else ((rSp-rPv)-rDb if (rSp-rPv)>0.0 else (rSp-rPv)+rDb))",
    locs=[("rRaw", "REAL", "原始偏差"), ("rAbs", "REAL", "绝对偏差")],
)

# ---------------- d04 报警优先级分级（ISA 18.2 简化） ----------------
d04 = F(
    [("rSeverity", "REAL", "后果严重度 1~4"), ("rRespMin", "REAL", "允许响应时间 min"),
     ("rRepeat", "REAL", "同源重复报警次数")],
    [("rPri", "REAL", "报警优先级 1~4"), OK],
    """    rPri := 4.0;                                // 默认最低优先级
    bOk := FALSE;                               // 默认无效
    IF (rSeverity < 1.0) OR (rSeverity > 4.0) THEN   // 严重度须在 1~4
        RETURN;                                 // 越界返回最低级
    END_IF;
    IF (rRespMin <= 0.0) OR (rRepeat < 0.0) THEN     // 响应时间/次数非法
        RETURN;                                 // 参数非法返回
    END_IF;
    rPri := rSeverity;                          // 以严重度起评
    IF rRespMin <= 1.0 THEN                     // 一分钟内必须响应
        rPri := rPri + 1.0;                     // 提升一级
    END_IF;
    IF rRepeat >= 3.0 THEN                      // 同源反复出现视为骚扰
        rPri := rPri - 1.0;                     // 降一级抑制
    END_IF;
    IF rPri > 4.0 THEN                          // 上限钳位
        rPri := 4.0;                            // 不超过四级
    END_IF;
    IF rPri < 1.0 THEN                          // 下限钳位
        rPri := 1.0;                            // 不低于一级
    END_IF;
    bOk := TRUE;                                // 有效
    {F} := rPri;                                // 返回主值
""",
    "4.0 if (rSeverity<1.0 or rSeverity>4.0 or rRespMin<=0.0 or rRepeat<0.0) else min(4.0,max(1.0,rSeverity+(1.0 if rRespMin<=1.0 else 0.0)-(1.0 if rRepeat>=3.0 else 0.0)))",
)

# ---------------- d05 阀门行程偏差诊断 ----------------
d05 = F(
    [("rCmd", "REAL", "阀位指令 %"), ("rAct", "REAL", "阀位反馈 %"),
     ("rTol", "REAL", "允许偏差 %")],
    [("rDev", "REAL", "行程偏差 %"), OK],
    """    rDev := 0.0;                                // 偏差清零
    bOk := FALSE;                               // 默认无效
    IF (rTol <= 0.0) OR (rTol > 50.0) THEN      // 容差须在 (0,50]
        RETURN;                                 // 越界返回零
    END_IF;
    IF (rCmd < 0.0) OR (rCmd > 100.0) THEN      // 指令须在 0~100%
        RETURN;                                 // 越界视为无效指令
    END_IF;
    IF (rAct < -5.0) OR (rAct > 105.0) THEN     // 反馈超物理区间
        RETURN;                                 // 判仪表故障
    END_IF;
    rDev := ABS(rAct - rCmd);                   // 行程绝对偏差
    bOk := rDev <= rTol;                        // 容差内判正常
    {F} := rDev;                                // 返回偏差供趋势记录
""",
    "0.0 if (rTol<=0.0 or rTol>50.0 or rCmd<0.0 or rCmd>100.0 or rAct<-5.0 or rAct>105.0) else abs(rAct-rCmd)",
)

# ---------------- d06 一阶惯性离散化系数 ----------------
d06 = F(
    [("rDt", "REAL", "采样周期 s"), ("rTau", "REAL", "时间常数 s")],
    [("rA", "REAL", "滤波系数 0~1"), OK],
    """    rA := 1.0;                                  // 默认直通（不滤波）
    bOk := FALSE;                               // 默认无效
    IF (rDt <= 0.0) OR (rTau <= 0.0) THEN       // 周期/时间常数非正
        RETURN;                                 // 参数非法返回直通
    END_IF;
    rX := -rDt / rTau;                          // 指数自变量（恒为负）
    rA := EXP(rX);                              // 一阶惯性精确离散系数
    IF (rA < 0.0) OR (rA > 1.0) THEN            // 系数须在 [0,1]
        rA := 1.0;                              // 异常退回直通
        RETURN;                                 // 不输出非法系数
    END_IF;
    bOk := TRUE;                                // 有效
    {F} := rA;                                  // 返回主值
""",
    "1.0 if (rDt<=0.0 or rTau<=0.0) else math.exp(-rDt/rTau)",
    locs=[("rX", "REAL", "指数自变量")],
)

# ---------------- c25 螺杆压缩机容积效率 ----------------
c25 = F(
    [("rQa", "REAL", "实测排气量 m3/h"), ("rQth", "REAL", "理论排气量 m3/h")],
    [("rEv", "REAL", "容积效率 %"), OK],
    """    rEv := 0.0;                                 // 容积效率清零
    bOk := FALSE;                               // 默认无效
    IF (rQth <= 0.0) OR (rQa <= 0.0) THEN       // 排量非正
        RETURN;                                 // 参数非法返回
    END_IF;
    rEv := rQa / rQth * 100.0;                  // 实测/理论
    IF rEv > 100.0 THEN                         // 超过 100% 属测量异常
        rEv := 0.0;                             // 判无效不给假高效
        RETURN;                                 // 提前出口
    END_IF;
    bOk := TRUE;                                // 有效
    {F} := rEv;                                 // 返回主值
""",
    "0.0 if (rQth<=0.0 or rQa<=0.0) else (rQa/rQth*100.0 if rQa/rQth<=1.0 else 0.0)",
)

# ---------------- c26 电机运行效率 ----------------
c26 = F(
    [("rPout", "REAL", "轴输出功率 kW"), ("rLoss", "REAL", "总损耗 kW")],
    [("rEff", "REAL", "效率 %"), OK],
    """    rEff := 0.0;                                // 效率清零
    bOk := FALSE;                               // 默认无效
    IF (rPout <= 0.0) OR (rLoss <= 0.0) THEN    // 输出/损耗非正
        RETURN;                                 // 参数非法返回
    END_IF;
    rEff := rPout / (rPout + rLoss) * 100.0;    // 输出/输入
    bOk := TRUE;                                // 有效
    {F} := rEff;                                // 返回主值
""",
    "0.0 if (rPout<=0.0 or rLoss<=0.0) else rPout/(rPout+rLoss)*100.0",
)

# ---------------- c27 UPS 后备时间 ----------------
c27 = F(
    [("rC", "REAL", "电池组容量 Ah"), ("rUb", "REAL", "直流母线电压 V"),
     ("rK", "REAL", "可用容量系数 0~1"), ("rP", "REAL", "负载功率 kW")],
    [("rT", "REAL", "后备时间 min"), OK],
    """    rT := 0.0;                                  // 后备时间清零
    bOk := FALSE;                               // 默认无效
    IF (rC <= 0.0) OR (rUb <= 0.0) OR (rP <= 0.0) THEN   // 容量/电压/负载非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rK <= 0.0) OR (rK > 1.0) THEN           // 可用系数须在 (0,1]
        RETURN;                                 // 越界返回零
    END_IF;
    rT := rC * rUb * rK / (rP * 1000.0) * 60.0; // Ah·V=P·h 折分钟
    bOk := TRUE;                                // 有效
    {F} := rT;                                  // 返回主值
""",
    "0.0 if (rC<=0.0 or rUb<=0.0 or rP<=0.0 or rK<=0.0 or rK>1.0) else rC*rUb*rK/(rP*1000.0)*60.0",
)

# ---------------- c28 柴油发电机小时油耗 ----------------
c28 = F(
    [("rP", "REAL", "输出功率 kW"), ("rG", "REAL", "燃油消耗率 g/kWh"),
     ("rRho", "REAL", "柴油密度 kg/L")],
    [("rLph", "REAL", "小时油耗 L/h"), OK],
    """    rLph := 0.0;                                // 油耗清零
    bOk := FALSE;                               // 默认无效
    IF (rP <= 0.0) OR (rG <= 0.0) OR (rRho <= 0.0) THEN   // 功率/耗率/密度非正
        RETURN;                                 // 参数非法返回
    END_IF;
    rLph := rP * rG / 1000.0 / rRho;            // g/h 折 kg/h 再折 L/h
    bOk := TRUE;                                // 有效
    {F} := rLph;                                // 返回主值
""",
    "0.0 if (rP<=0.0 or rG<=0.0 or rRho<=0.0) else rP*rG/1000.0/rRho",
)

# ---------------- c29 罗茨风机风量 ----------------
c29 = F(
    [("rV", "REAL", "每转排量 L/r"), ("rN", "REAL", "转速 r/min"),
     ("rEv", "REAL", "容积效率 0~1")],
    [("rQv", "REAL", "风量 m3/h"), OK],
    """    rQv := 0.0;                                 // 风量清零
    bOk := FALSE;                               // 默认无效
    IF (rV <= 0.0) OR (rN <= 0.0) THEN          // 排量/转速非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rEv <= 0.0) OR (rEv > 1.0) THEN         // 效率须在 (0,1]
        RETURN;                                 // 越界返回零
    END_IF;
    rQv := 2.0 * rV * rN * 60.0 * rEv / 1000.0; // 双叶型两腔×转速×效率
    bOk := TRUE;                                // 有效
    {F} := rQv;                                 // 返回主值
""",
    "0.0 if (rV<=0.0 or rN<=0.0 or rEv<=0.0 or rEv>1.0) else 2.0*rV*rN*60.0*rEv/1000.0",
)

# ---------------- c30 管道流速校核 ----------------
c30 = F(
    [("rQv", "REAL", "体积流量 m3/h"), ("rD", "REAL", "管内径 mm")],
    [("rV", "REAL", "流速 m/s"), OK],
    """    rV := 0.0;                                  // 流速清零
    bOk := FALSE;                               // 默认无效
    IF (rQv <= 0.0) OR (rD <= 0.0) THEN         // 流量/内径非正
        RETURN;                                 // 参数非法返回
    END_IF;
    rA := 3.14159265 * rD * rD * 1.0E-6 / 4.0;  // 断面面积 m2
    IF rA <= 0.0 THEN                           // 面积退化
        RETURN;                                 // 不做除零
    END_IF;
    rV := rQv / 3600.0 / rA;                    // 流量折 m3/s 除面积
    bOk := TRUE;                                // 有效
    {F} := rV;                                  // 返回主值
""",
    "0.0 if (rQv<=0.0 or rD<=0.0) else (rQv/3600.0)/(3.14159265*rD*rD*1.0e-6/4.0)",
    locs=[("rA", "REAL", "断面面积 m2")],
)

# ---------------- c31 喷嘴射流流量 ----------------
c31 = F(
    [("rCd", "REAL", "流量系数 0~1"), ("rD", "REAL", "喷嘴孔径 mm"),
     ("rH", "REAL", "有效压头 m")],
    [("rQv", "REAL", "射流流量 m3/h"), OK],
    """    rQv := 0.0;                                 // 流量清零
    bOk := FALSE;                               // 默认无效
    IF (rCd <= 0.0) OR (rCd > 1.0) THEN         // 系数须在 (0,1]
        RETURN;                                 // 越界返回零
    END_IF;
    IF (rD <= 0.0) OR (rH <= 0.0) THEN          // 孔径/压头非正
        RETURN;                                 // 无工况返回零
    END_IF;
    rA := 3.14159265 * rD * rD * 1.0E-6 / 4.0;  // 孔口面积 m2
    rVel := SQRT(2.0 * 9.81 * rH);              // 托里拆利流速 m/s
    rQv := rCd * rA * rVel * 3600.0;            // 折每小时
    bOk := TRUE;                                // 有效
    {F} := rQv;                                 // 返回主值
""",
    "0.0 if (rCd<=0.0 or rCd>1.0 or rD<=0.0 or rH<=0.0) else rCd*(3.14159265*rD*rD*1.0e-6/4.0)*(2.0*9.81*rH)**0.5*3600.0",
    locs=[("rA", "REAL", "孔口面积 m2"), ("rVel", "REAL", "射流流速 m/s")],
)

# ---------------- c32 管道壁厚校核 ----------------
c32 = F(
    [("rP", "REAL", "设计压力 MPa"), ("rD", "REAL", "管外径 mm"),
     ("rS", "REAL", "许用应力 MPa"), ("rE", "REAL", "焊接接头系数 0~1"),
     ("rY", "REAL", "温度系数 0.4~0.7"), ("rC", "REAL", "腐蚀余量 mm")],
    [("rT", "REAL", "最小壁厚 mm"), OK],
    """    rT := 0.0;                                  // 壁厚清零
    bOk := FALSE;                               // 默认无效
    IF (rP <= 0.0) OR (rD <= 0.0) OR (rS <= 0.0) THEN   // 压力/外径/应力非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rE <= 0.0) OR (rE > 1.0) THEN           // 接头系数须在 (0,1]
        RETURN;                                 // 越界返回零
    END_IF;
    IF (rY < 0.4) OR (rY > 0.7) OR (rC < 0.0) THEN      // 温度系数/腐蚀余量越界
        RETURN;                                 // 参数非法返回
    END_IF;
    rT0 := rP * rD / (2.0 * (rS * rE + rP * rY));       // ASME B31.3 直管式
    rT := rT0 + rC;                             // 加腐蚀余量
    bOk := TRUE;                                // 有效
    {F} := rT;                                  // 返回主值
""",
    "0.0 if (rP<=0.0 or rD<=0.0 or rS<=0.0 or rE<=0.0 or rE>1.0 or rY<0.4 or rY>0.7 or rC<0.0) else rP*rD/(2.0*(rS*rE+rP*rY))+rC",
    locs=[("rT0", "REAL", "计算壁厚 mm")],
)

# ---------------- c33 差压式液位换算 ----------------
c33 = F(
    [("rDp", "REAL", "变送器差压 kPa"), ("rRho", "REAL", "介质密度 kg/m3"),
     ("rOffset", "REAL", "零点迁移 m")],
    [("rH", "REAL", "液位高度 m"), OK],
    """    rH := 0.0;                                  // 液位清零
    bOk := FALSE;                               // 默认无效
    IF (rRho <= 0.0) THEN                       // 密度必须为正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF rDp < 0.0 THEN                           // 差压为负（引压管积液异常）
        RETURN;                                 // 不给负液位
    END_IF;
    rH := rDp * 1000.0 / (rRho * 9.81) + rOffset;   // kPa 折 Pa 除重度
    IF rH < 0.0 THEN                            // 折算后仍为负
        rH := 0.0;                              // 钳到零点
        RETURN;                                 // 不给负液位
    END_IF;
    bOk := TRUE;                                // 有效
    {F} := rH;                                  // 返回主值
""",
    "0.0 if (rRho<=0.0 or rDp<0.0) else max(0.0,rDp*1000.0/(rRho*9.81)+rOffset)",
)

# ---------------- c34 热电偶冷端补偿 ----------------
c34 = F(
    [("rEmf", "REAL", "热电势 mV"), ("rTcj", "REAL", "冷端温度 ℃"),
     ("rSeebeck", "REAL", "塞贝克系数 uV/℃")],
    [("rT", "REAL", "热端温度 ℃"), OK],
    """    rT := 0.0;                                  // 温度清零
    bOk := FALSE;                               // 默认无效
    IF rSeebeck <= 0.0 THEN                     // 塞贝克系数必须为正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rTcj < -50.0) OR (rTcj > 200.0) THEN    // 冷端超物理区间
        RETURN;                                 // 判仪表故障
    END_IF;
    rT := rTcj + rEmf * 1000.0 / rSeebeck;      // 冷端补偿后热端温度
    bOk := TRUE;                                // 有效
    {F} := rT;                                  // 返回主值
""",
    "0.0 if (rSeebeck<=0.0 or rTcj<-50.0 or rTcj>200.0) else rTcj+rEmf*1000.0/rSeebeck",
)

# ---------------- c35 PT100 电阻反解温度 ----------------
c35 = F(
    [("rR", "REAL", "实测电阻 Ω"), ("rR0", "REAL", "0℃ 基准电阻 Ω"),
     ("rA", "REAL", "一次系数 1/℃"), ("rB", "REAL", "二次系数 1/℃2")],
    [("rT", "REAL", "温度 ℃"), OK],
    """    rT := 0.0;                                  // 温度清零
    bOk := FALSE;                               // 默认无效
    IF (rR0 <= 0.0) OR (rR <= 0.0) THEN         // 电阻非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rA <= 0.0) OR (rB >= 0.0) THEN          // 系数符号须正确
        RETURN;                                 // 参数非法返回
    END_IF;
    rU := rR / rR0 - 1.0;                       // 归一化电阻增量
    rDisc := rA * rA + 4.0 * rB * rU;           // 判别式（B<0，常数项为 -u，故取加号）
    IF rDisc < 0.0 THEN                         // 无实根（开路/短路）
        RETURN;                                 // 判仪表故障
    END_IF;
    rT := (-rA + SQRT(rDisc)) / (2.0 * rB);     // 取物理根（0~850℃ 分支）
    bOk := TRUE;                                // 有效
    {F} := rT;                                  // 返回主值
""",
    "0.0 if (rR0<=0.0 or rR<=0.0 or rA<=0.0 or rB>=0.0) else ((-rA+(rA*rA+4.0*rB*(rR/rR0-1.0))**0.5)/(2.0*rB) if (rA*rA+4.0*rB*(rR/rR0-1.0))>=0.0 else 0.0)",
    locs=[("rU", "REAL", "归一化增量"), ("rDisc", "REAL", "判别式")],
)

# ---------------- c36 变频器输出轴转速 ----------------
c36 = F(
    [("rF", "REAL", "输出频率 Hz"), ("rPole", "REAL", "电机极数"),
     ("rSlip", "REAL", "转差率 0~0.1")],
    [("rN", "REAL", "轴转速 r/min"), OK],
    """    rN := 0.0;                                  // 转速清零
    bOk := FALSE;                               // 默认无效
    IF (rF <= 0.0) OR (rPole < 2.0) THEN        // 频率/极数非法
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rSlip < 0.0) OR (rSlip > 0.1) THEN      // 转差率须在 [0,0.1]
        RETURN;                                 // 越界返回零
    END_IF;
    rN := 120.0 * rF / rPole * (1.0 - rSlip);   // 同步转速×(1-s)
    bOk := TRUE;                                // 有效
    {F} := rN;                                  // 返回主值
""",
    "0.0 if (rF<=0.0 or rPole<2.0 or rSlip<0.0 or rSlip>0.1) else 120.0*rF/rPole*(1.0-rSlip)",
)

FAMS = dict(
    c01=c01, c02=c02, c03=c03, c04=c04, c05=c05, c07=c07, c08=c08,
    c10=c10, c11=c11, c12=c12, c13=c13, c14=c14, c15=c15, c16=c16,
    c17=c17, c18=c18, c19=c19, c21=c21, c22=c22, c23=c23, c24=c24,
    c25=c25, c26=c26, c27=c27, c28=c28, c29=c29, c30=c30, c31=c31, c32=c32,
    c33=c33, c34=c34, c35=c35, c36=c36,
    d01=d01, d02=d02, d03=d03, d04=d04, d05=d05, d06=d06,
)
