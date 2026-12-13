# -*- coding: utf-8 -*-
"""R201 公式族（20 族，全新语义；与 R183~R200 已开域零重叠）。

沿用 _r183_fam 约定：body 每行必带同行 // 注释；除法一律前置零闸；
π 写字面量 3.14159265；py 为闭式第二实现，供 emit 回代验收向量，禁手写数字。
编译器规避：不用 MOD() 函数式前缀；不用 ** 运算符；REAL/DINT 显式转换；
不使用 ACOS/ASIN；EXPT 指数保持 REAL；同一符号不得同时出现在 VAR_OUTPUT 与 VAR（E004）；
outs 必须含 OK（否则装配器报 E048）。

撞名处置（R201 首轮探针 26 候选命中 7 处，全部整题换新、不靠改名蒙混）：
  c04 轮胎硫化等效时间 → 已被 FC_DL_TireCureEquivalentTimeCalc 占（L2b 子串）→ 改「安全阀蒸汽泄放面积」；
  c07 氯消毒 CT 值 → 已被 FC_DL_ChlorineCtDisinfection 占（L1 全等）→ 改「管道保温经济厚度」；
  c09 岸桥装卸效率 → 已被 FC_DL_QuayCraneCycleCalc 占（L3 交集=2）→ 改「铸造工艺出品率」；
  c11 气力输送风量 → 已被 FC_DL_PneumaticConveyingAirRatioCalc 占（L2b）→ 改「熔敷效率」；
  备选 酸洗酸耗 / 冷水机组 COP / 风机相似定律 三题一并命中 → 弃用。
"""
import _r183_fam as FM


def F(ins, outs, body, py, locs=(), ret="REAL", deps=None):
    return dict(ins=ins, outs=outs, body=body, py=py, locs=list(locs), ret=ret, deps=deps)


OK = ("bOk", "BOOL", "计算有效（FALSE = 输入越界或工况不成立）")

# ================= c01 混凝土水胶比与胶凝材料用量 =================
c01 = F(
    [("rFcuK", "REAL", "设计强度标准值 MPa"), ("rSigma", "REAL", "强度标准差 MPa"),
     ("rFce", "REAL", "水泥28d实测强度 MPa"), ("rA", "REAL", "保罗米回归系数A"),
     ("rB", "REAL", "保罗米回归系数B"), ("rWater", "REAL", "单方用水量 kg/m3")],
    [("rFcu0", "REAL", "配制强度 MPa"), ("rWb", "REAL", "水胶比 W/B"),
     ("rBinder", "REAL", "胶凝材料用量 kg/m3"), OK],
    """    rFcu0 := 0.0;                               // 配制强度默认清零
    rWb := 0.0;                                 // 水胶比默认清零
    rBinder := 0.0;                             // 胶凝材料默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rFcuK <= 0.0) OR (rSigma <= 0.0) THEN   // 设计强度与标准差须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rFce <= 0.0) OR (rA <= 0.0) THEN        // 水泥强度与系数A须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rWater <= 0.0) OR (rB < 0.0) THEN       // 用水量为正、系数B非负
        RETURN;                                 // 参数非法出口
    END_IF;
    rFcu0 := rFcuK + 1.645 * rSigma;            // 配制强度＝设计值＋1.645σ（95%保证率）
    rTmp := rFcu0 / (rA * rFce) + rB;           // 保罗米式反解灰水比 C/W
    IF rTmp <= 0.0 THEN                         // 灰水比非正无物理意义
        RETURN;                                 // 除零与定义域出口
    END_IF;
    rWb := 1.0 / rTmp;                          // 水胶比＝灰水比倒数
    rBinder := rWater / rWb;                    // 胶凝材料＝单方用水量/水胶比
    bOk := TRUE;                                // 计算有效
    {F} := rWb;                                 // 返回主值：水胶比
""",
    "0.0 if (rFcuK<=0.0 or rSigma<=0.0 or rFce<=0.0 or rA<=0.0 or rWater<=0.0 or rB<0.0) else "
    "1.0/((rFcuK+1.645*rSigma)/(rA*rFce)+rB)",
    locs=[("rTmp", "REAL", "灰水比 C/W")],
)

# ================= c02 沥青混合料摊铺速度 =================
c02 = F(
    [("rCap", "REAL", "拌和站产能 t/h"), ("rWidth", "REAL", "摊铺宽度 m"),
     ("rLoose", "REAL", "松铺厚度 cm"), ("rDensity", "REAL", "压实后密度 t/m3"),
     ("rComp", "REAL", "松铺系数（松铺/压实）")],
    [("rSpeed", "REAL", "摊铺机行走速度 m/min"), ("rUnit", "REAL", "每延米混合料质量 t/m"),
     ("rThickC", "REAL", "压实厚度 cm"), OK],
    """    rSpeed := 0.0;                              // 摊铺速度默认清零
    rUnit := 0.0;                               // 延米质量默认清零
    rThickC := 0.0;                             // 压实厚度默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rCap <= 0.0) OR (rWidth <= 0.0) THEN    // 产能与宽度须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rLoose <= 0.0) OR (rDensity <= 0.0) THEN    // 松铺厚度与密度须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF rComp < 1.0 THEN                         // 松铺系数不得小于 1
        RETURN;                                 // 系数异常出口
    END_IF;
    rThickC := rLoose / rComp;                  // 压实厚度＝松铺厚度/松铺系数
    rUnit := rWidth * (rThickC / 100.0) * rDensity; // 宽×厚(m)×密度 → t/m
    IF rUnit <= 0.0 THEN                        // 延米质量非正
        RETURN;                                 // 除零保护出口
    END_IF;
    rSpeed := rCap / (rUnit * 60.0);            // 速度＝产能/(延米质量×60)
    bOk := TRUE;                                // 计算有效
    {F} := rSpeed;                              // 返回主值：摊铺速度
""",
    "0.0 if (rCap<=0.0 or rWidth<=0.0 or rLoose<=0.0 or rDensity<=0.0 or rComp<1.0) else "
    "(rCap/(rWidth*(rLoose/rComp/100.0)*rDensity*60.0))",
    locs=[],
)

# ================= c03 纯碱氨碱法盐耗与石灰石耗 =================
c03 = F(
    [("rOut", "REAL", "纯碱日产量 t/d"), ("rSaltEff", "REAL", "原盐利用率 %"),
     ("rLimeEff", "REAL", "石灰石利用率 %"), ("rNh3", "REAL", "吨碱氨耗 kg/t")],
    [("rSalt", "REAL", "吨碱原盐耗 t/t"), ("rLime", "REAL", "吨碱石灰石耗 t/t"),
     ("rSaltD", "REAL", "日原盐耗 t/d"), ("rNh3D", "REAL", "日氨耗 kg/d"), OK],
    """    rSalt := 0.0;                               // 盐耗默认清零
    rLime := 0.0;                               // 石灰石耗默认清零
    rSaltD := 0.0;                              // 日盐耗默认清零
    rNh3D := 0.0;                               // 日氨耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rOut <= 0.0 THEN                         // 日产量须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rSaltEff <= 0.0) OR (rSaltEff > 100.0) THEN // 盐利用率须在 (0,100]
        RETURN;                                 // 利用率异常出口
    END_IF;
    IF (rLimeEff <= 0.0) OR (rLimeEff > 100.0) THEN // 石灰石利用率须在 (0,100]
        RETURN;                                 // 利用率异常出口
    END_IF;
    IF rNh3 <= 0.0 THEN                         // 氨耗须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rSalt := (2.0 * 58.44 / 105.99) / (rSaltEff / 100.0);   // 理论盐耗/利用率（2NaCl→Na2CO3）
    rLime := (100.09 / 105.99) / (rLimeEff / 100.0);         // 理论石灰石耗/利用率（CaCO3→CaO）
    rSaltD := rSalt * rOut;                     // 日盐耗＝吨碱盐耗×日产
    rNh3D := rNh3 * rOut;                       // 日氨耗＝吨碱氨耗×日产
    bOk := TRUE;                                // 计算有效
    {F} := rSalt;                               // 返回主值：吨碱盐耗
""",
    "0.0 if (rOut<=0.0 or rSaltEff<=0.0 or rSaltEff>100.0 or rLimeEff<=0.0 or rLimeEff>100.0 or rNh3<=0.0) else "
    "((2.0*58.44/105.99)/(rSaltEff/100.0))",
    locs=[],
)

# ================= c04 安全阀蒸汽泄放面积（临界流） =================
c04 = F(
    [("rW", "REAL", "所需泄放量 kg/h"), ("rP1", "REAL", "泄放整定压力（绝压）MPa"),
     ("rT1", "REAL", "泄放温度 K"), ("rKd", "REAL", "额定排量系数"),
     ("rPb", "REAL", "阀出口背压 MPa")],
    [("rArea", "REAL", "所需泄放面积 mm2"), ("rDia", "REAL", "当量泄放直径 mm"),
     ("rPc", "REAL", "临界压力 MPa"), ("bSub", "BOOL", "背压超临界（转亚临界流）"), OK],
    """    rArea := 0.0;                               // 泄放面积默认清零
    rDia := 0.0;                                // 当量直径默认清零
    rPc := 0.0;                                 // 临界压力默认清零
    bSub := FALSE;                              // 默认非亚临界
    bOk := FALSE;                               // 默认数据无效
    IF (rW <= 0.0) OR (rP1 <= 0.0) THEN         // 泄放量与整定压力须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rT1 <= 200.0) OR (rKd <= 0.0) THEN      // 温度须高于 200 K、系数为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rKd > 1.0) OR (rPb < 0.0) THEN          // 排量系数上限 1、背压非负
        RETURN;                                 // 参数越界出口
    END_IF;
    rC := SQRT(1.3 / 461.5 * EXPT(0.8695652, 7.6666667));   // 蒸汽 γ=1.3 临界流函数
    rArea := (rW / 3600.0) * SQRT(rT1) / (rKd * rP1 * rC);  // 临界流式反解面积 kg/s→mm2
    rDia := SQRT(4.0 * rArea / 3.14159265);     // 当量圆直径
    rPc := 0.5457 * rP1;                        // 临界压力比 (2/(γ+1))^(γ/(γ-1))
    IF rPb > rPc THEN                           // 背压高于临界压力
        bSub := TRUE;                           // 转亚临界流，同面积排量下降
    END_IF;
    bOk := TRUE;                                // 计算有效
    {F} := rArea;                               // 返回主值：泄放面积
""",
    "0.0 if (rW<=0.0 or rP1<=0.0 or rT1<=200.0 or rKd<=0.0 or rKd>1.0 or rPb<0.0) else "
    "((rW/3600.0)*(rT1**0.5)/(rKd*rP1*(1.3/461.5*0.8695652**7.6666667)**0.5))",
    locs=[("rC", "REAL", "临界流函数值")],
)

# ================= c05 玻璃瓶行列机产能 =================
c05 = F(
    [("rSpeed", "REAL", "机速 剪料次/min"), ("rCav", "REAL", "模腔（工位）数"),
     ("rEff", "REAL", "有效作业率 %"), ("rWeight", "REAL", "单瓶重 g")],
    [("rCap", "REAL", "成型能力 瓶/h"), ("rGlass", "REAL", "玻璃液需求 t/h"),
     ("rDay", "REAL", "日产能 瓶/d"), ("rTakt", "REAL", "出瓶间隔 s"), OK],
    """    rCap := 0.0;                                // 产能默认清零
    rGlass := 0.0;                              // 玻璃液需求默认清零
    rDay := 0.0;                                // 日产能默认清零
    rTakt := 0.0;                               // 出瓶间隔默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rSpeed <= 0.0) OR (rCav <= 0.0) THEN    // 机速与模腔数须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 100.0) THEN     // 作业率须在 (0,100]
        RETURN;                                 // 效率异常出口
    END_IF;
    IF rWeight <= 0.0 THEN                      // 瓶重须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rCap := rSpeed * rCav * 60.0 * rEff / 100.0;    // 次/min×腔×60×作业率
    rGlass := rCap * rWeight / 1.0E6;           // 瓶/h×g/瓶→t/h
    rDay := rCap * 24.0;                        // 日产能按 24 h
    rTakt := 3600.0 / (rSpeed * rCav);          // 出瓶间隔＝3600/(机速×腔数)
    bOk := TRUE;                                // 计算有效
    {F} := rCap;                                // 返回主值：成型能力
""",
    "0.0 if (rSpeed<=0.0 or rCav<=0.0 or rEff<=0.0 or rEff>100.0 or rWeight<=0.0) else "
    "(rSpeed*rCav*60.0*rEff/100.0)",
    locs=[],
)

# ================= c06 天然气 MDEA 脱碳溶剂循环量 =================
c06 = F(
    [("rGas", "REAL", "原料气处理量 Nm3/h"), ("rCo2", "REAL", "原料气 CO2 含量 %"),
     ("rRec", "REAL", "脱碳率 %"), ("rLean", "REAL", "贫液酸气负荷 mol/mol"),
     ("rRich", "REAL", "富液酸气负荷 mol/mol"), ("rConc", "REAL", "MDEA 质量浓度 %"),
     ("rRho", "REAL", "溶液密度 kg/m3")],
    [("rCo2K", "REAL", "需脱除 CO2 kmol/h"), ("rFlow", "REAL", "溶液循环量 m3/h"),
     ("rLoad", "REAL", "有效负荷差 mol/mol"), ("rCirc", "REAL", "循环比 m3/kNm3"), OK],
    """    rCo2K := 0.0;                               // CO2 摩尔流默认清零
    rFlow := 0.0;                               // 循环量默认清零
    rLoad := 0.0;                               // 负荷差默认清零
    rCirc := 0.0;                               // 循环比默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rGas <= 0.0) OR (rCo2 <= 0.0) THEN      // 气量与 CO2 含量须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rRec <= 0.0) OR (rRec > 100.0) THEN     // 脱碳率须在 (0,100]
        RETURN;                                 // 效率异常出口
    END_IF;
    IF (rRich <= rLean) OR (rLean < 0.0) THEN   // 富液负荷须大于贫液
        RETURN;                                 // 负荷关系异常出口
    END_IF;
    IF (rConc <= 0.0) OR (rConc > 100.0) THEN   // 浓度须在 (0,100]
        RETURN;                                 // 浓度异常出口
    END_IF;
    IF rRho <= 0.0 THEN                         // 密度须为正
        RETURN;                                 // 除零保护出口
    END_IF;
    rCmdea := (rConc / 100.0) * rRho / 119.16;  // MDEA 摩尔浓度 kmol/m3（分子量 119.16）
    rLoad := rRich - rLean;                     // 每摩尔溶液可吸收的酸气量
    rCo2K := rGas * (rCo2 / 100.0) * (rRec / 100.0) / 22.414;   // Nm3/h→kmol/h
    rFlow := rCo2K / (rLoad * rCmdea);          // 循环量＝摩尔负荷/（负荷差×浓度）
    rCirc := rFlow / rGas * 1000.0;             // 每千标方原料气所需溶液量
    bOk := TRUE;                                // 计算有效
    {F} := rFlow;                               // 返回主值：溶液循环量
""",
    "0.0 if (rGas<=0.0 or rCo2<=0.0 or rRec<=0.0 or rRec>100.0 or rRich<=rLean or rLean<0.0 or rConc<=0.0 or rConc>100.0 or rRho<=0.0) else "
    "(rGas*(rCo2/100.0)*(rRec/100.0)/22.414/((rRich-rLean)*(rConc/100.0*rRho/119.16)))",
    locs=[("rCmdea", "REAL", "MDEA 摩尔浓度 kmol/m3")],
)

# ================= c07 管道保温经济厚度评估 =================
c07 = F(
    [("rD", "REAL", "管道外径 mm"), ("rTf", "REAL", "介质温度 °C"), ("rTa", "REAL", "环境温度 °C"),
     ("rLam", "REAL", "保温材料导热系数 W/(m·K)"), ("rH", "REAL", "外表面换热系数 W/(m2·K)"),
     ("rDelta", "REAL", "保温层厚度 mm"), ("rPrice", "REAL", "热价 元/GJ"),
     ("rCost", "REAL", "保温综合单价 元/m3"), ("rHours", "REAL", "年运行小时 h")],
    [("rQ0", "REAL", "裸管散热 W/m"), ("rQ1", "REAL", "保温后散热 W/m"),
     ("rSave", "REAL", "年节约 元/m"), ("rInv", "REAL", "保温投资 元/m"),
     ("rPay", "REAL", "投资回收期 年"), OK],
    """    rQ0 := 0.0;                                 // 裸管散默认清零
    rQ1 := 0.0;                                 // 保温后散默认清零
    rSave := 0.0;                               // 年节约默认清零
    rInv := 0.0;                                // 投资默认清零
    rPay := 0.0;                                // 回收期默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rD <= 0.0) OR (rDelta <= 0.0) THEN      // 管径与保温厚度须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rLam <= 0.0) OR (rH <= 0.0) THEN        // 导热系数与换热系数须为正
        RETURN;                                 // 除零保护出口
    END_IF;
    IF rTf <= rTa THEN                          // 介质须高于环境才谈热损
        RETURN;                                 // 工况不成立出口
    END_IF;
    IF (rPrice <= 0.0) OR (rCost <= 0.0) THEN   // 热价与单价须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF rHours <= 0.0 THEN                       // 年运行小时须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rQ0 := rH * 3.14159265 * (rD / 1000.0) * (rTf - rTa);   // 裸管对流散热 W/m
    rDo := (rD + 2.0 * rDelta) / 1000.0;        // 保温后外径 m
    rR := LN(rDo / (rD / 1000.0)) / (2.0 * 3.14159265 * rLam) + 1.0 / (rH * 3.14159265 * rDo);  // 每米热阻 K/W
    rQ1 := (rTf - rTa) / rR;                    // 保温后散热
    rSave := (rQ0 - rQ1) * 3.6E-6 * rHours * rPrice;    // W→GJ/h→年→元（3.6E-6 GJ/(W·h)）
    rInv := 3.14159265 / 4.0 * (rDo * rDo - (rD / 1000.0) * (rD / 1000.0)) * rCost;  // 保温层体积×单价
    IF rSave > 0.0 THEN                         // 有正收益
        rPay := rInv / rSave;                   // 回收期＝投资/年节约
    ELSE                                        // 保温无收益
        rPay := 999.0;                          // 置无效大值
    END_IF;
    bOk := TRUE;                                // 计算有效
    {F} := rSave;                               // 返回主值：年节约
""",
    "0.0 if (rD<=0.0 or rDelta<=0.0 or rLam<=0.0 or rH<=0.0 or rTf<=rTa or rPrice<=0.0 or rCost<=0.0 or rHours<=0.0) else "
    "(rH*3.14159265*(rD/1000.0)*(rTf-rTa)-(rTf-rTa)/(math.log(((rD+2.0*rDelta)/1000.0)/(rD/1000.0))/(2.0*3.14159265*rLam)+1.0/(rH*3.14159265*((rD+2.0*rDelta)/1000.0))))*3.6e-6*rHours*rPrice",
    locs=[("rDo", "REAL", "保温后外径 m"), ("rR", "REAL", "每米热阻 K/W")],
)

# ================= c08 活性炭吸附穿透时间 =================
c08 = F(
    [("rQ", "REAL", "处理风量 m3/h"), ("rC", "REAL", "进气浓度 mg/m3"),
     ("rCarbon", "REAL", "装炭量 kg"), ("rCap", "REAL", "吸附容量 mg/g"),
     ("rWarnH", "REAL", "更换预警阈值 h")],
    [("rHours", "REAL", "穿透时间 h"), ("rDays", "REAL", "折合天数 d"),
     ("rKgH", "REAL", "小时吸附量 kg/h"), ("bWarn", "BOOL", "已到更换预警"), OK],
    """    rHours := 0.0;                              // 穿透时间默认清零
    rDays := 0.0;                               // 折合天数默认清零
    rKgH := 0.0;                                // 吸附速率默认清零
    bWarn := FALSE;                             // 默认不预警
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rC <= 0.0) THEN          // 风量与浓度须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rCarbon <= 0.0) OR (rCap <= 0.0) THEN   // 装炭量与容量须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF rWarnH <= 0.0 THEN                       // 预警阈值须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rTotal := rCarbon * rCap * 1000.0;          // 总吸附容量 mg（mg/g→mg/kg）
    rLoad := rQ * rC;                           // 小时吸附负荷 mg/h
    IF rLoad <= 0.0 THEN                        // 负荷非正
        RETURN;                                 // 除零保护出口
    END_IF;
    rHours := rTotal / rLoad;                   // 穿透时间＝容量/负荷
    rDays := rHours / 24.0;                     // 折合天数
    rKgH := rLoad / 1.0E6;                      // mg/h→kg/h
    IF rHours <= rWarnH THEN                    // 剩余寿命低于阈值
        bWarn := TRUE;                          // 置更换预警
    END_IF;
    bOk := TRUE;                                // 计算有效
    {F} := rHours;                              // 返回主值：穿透时间
""",
    "0.0 if (rQ<=0.0 or rC<=0.0 or rCarbon<=0.0 or rCap<=0.0 or rWarnH<=0.0) else "
    "((rCarbon*rCap*1000.0)/(rQ*rC))",
    locs=[("rTotal", "REAL", "总吸附容量 mg"), ("rLoad", "REAL", "小时负荷 mg/h")],
)

# ================= c09 铸造工艺出品率 =================
c09 = F(
    [("rCastW", "REAL", "铸件毛重 kg"), ("rPourW", "REAL", "浇注总重（含浇冒口）kg"),
     ("rRiserW", "REAL", "冒口总重 kg"), ("rScrap", "REAL", "废品率 %")],
    [("rYield", "REAL", "工艺出品率 %"), ("rRiserRate", "REAL", "冒口率 %"),
     ("rNetYield", "REAL", "计废品后净出品率 %"), ("rScrapW", "REAL", "单件废品重 kg"), OK],
    """    rYield := 0.0;                              // 出品率默认清零
    rRiserRate := 0.0;                          // 冒口率默认清零
    rNetYield := 0.0;                           // 净出品率默认清零
    rScrapW := 0.0;                             // 废品重默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rCastW <= 0.0 THEN                       // 铸件毛重须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF rPourW < rCastW THEN                     // 浇注总重不得小于铸件重
        RETURN;                                 // 物料不平衡出口
    END_IF;
    IF (rRiserW < 0.0) OR (rRiserW > rPourW) THEN   // 冒口重须在合理区间
        RETURN;                                 // 参数越界出口
    END_IF;
    IF (rScrap < 0.0) OR (rScrap > 100.0) THEN  // 废品率须在 [0,100]
        RETURN;                                 // 参数越界出口
    END_IF;
    rYield := rCastW / rPourW * 100.0;          // 工艺出品率＝铸件/浇注总重
    rRiserRate := rRiserW / rCastW * 100.0;     // 冒口率＝冒口/铸件
    rScrapW := rCastW * rScrap / 100.0;         // 废品重＝铸件×废品率
    rNetYield := (rCastW - rScrapW) / rPourW * 100.0;   // 净出品率扣废品
    bOk := TRUE;                                // 计算有效
    {F} := rYield;                              // 返回主值：工艺出品率
""",
    "0.0 if (rCastW<=0.0 or rPourW<rCastW or rRiserW<0.0 or rRiserW>rPourW or rScrap<0.0 or rScrap>100.0) else "
    "(rCastW/rPourW*100.0)",
    locs=[],
)

# ================= c10 数控铣削主轴功率 =================
c10 = F(
    [("rAp", "REAL", "轴向切深 mm"), ("rAe", "REAL", "径向切宽 mm"),
     ("rVf", "REAL", "进给速度 mm/min"), ("rKc", "REAL", "单位切削力 N/mm2"),
     ("rEff", "REAL", "主轴传动效率 %")],
    [("rMrr", "REAL", "材料去除率 cm3/min"), ("rPc", "REAL", "净切削功率 kW"),
     ("rSpindle", "REAL", "主轴输入功率 kW"), OK],
    """    rMrr := 0.0;                                // 去除率默认清零
    rPc := 0.0;                                 // 净功率默认清零
    rSpindle := 0.0;                            // 主轴功率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rAp <= 0.0) OR (rAe <= 0.0) THEN        // 切深与切宽须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rVf <= 0.0) OR (rKc <= 0.0) THEN        // 进给与切削力须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 100.0) THEN     // 效率须在 (0,100]
        RETURN;                                 // 效率异常出口
    END_IF;
    rMrr := rAp * rAe * rVf / 1000.0;           // mm3/min→cm3/min
    rPc := rAp * rAe * rVf * rKc / 6.0E7;       // 切削力×速度→kW（N/mm2·mm3/min÷6E7）
    rSpindle := rPc / (rEff / 100.0);           // 主轴输入＝净切削/传动效率
    bOk := TRUE;                                // 计算有效
    {F} := rSpindle;                            // 返回主值：主轴功率
""",
    "0.0 if (rAp<=0.0 or rAe<=0.0 or rVf<=0.0 or rKc<=0.0 or rEff<=0.0 or rEff>100.0) else "
    "(rAp*rAe*rVf*rKc/6.0e7/(rEff/100.0))",
    locs=[],
)

# ================= c11 焊接熔敷效率与熔敷率 =================
c11 = F(
    [("rWireD", "REAL", "焊丝直径 mm"), ("rWireV", "REAL", "送丝速度 m/min"),
     ("rTime", "REAL", "电弧时间 min"), ("rDeposit", "REAL", "熔敷金属重 kg"),
     ("rRho", "REAL", "焊丝密度 kg/m3")],
    [("rEff", "REAL", "熔敷效率 %"), ("rRate", "REAL", "熔敷率 kg/h"),
     ("rWireKg", "REAL", "焊丝消耗 kg"), OK],
    """    rEff := 0.0;                                // 熔敷效率默认清零
    rRate := 0.0;                               // 熔敷率默认清零
    rWireKg := 0.0;                             // 焊丝消耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rWireD <= 0.0) OR (rWireV <= 0.0) THEN  // 直径与送丝速度须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rTime <= 0.0) OR (rRho <= 0.0) THEN     // 电弧时间与密度须为正
        RETURN;                                 // 除零保护出口
    END_IF;
    IF rDeposit <= 0.0 THEN                     // 熔敷金属重须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rSec := 3.14159265 / 4.0 * (rWireD / 1000.0) * (rWireD / 1000.0);   // 焊丝截面积 m2
    rWireKg := rSec * rWireV * rTime * rRho;    // 截面×送丝长度×密度 → kg
    IF rWireKg <= 0.0 THEN                      // 焊丝消耗非正
        RETURN;                                 // 除零保护出口
    END_IF;
    rEff := rDeposit / rWireKg * 100.0;         // 熔敷效率＝熔敷重/焊丝消耗
    rRate := rDeposit / (rTime / 60.0);         // 熔敷率 kg/h
    bOk := TRUE;                                // 计算有效
    {F} := rEff;                                // 返回主值：熔敷效率
""",
    "0.0 if (rWireD<=0.0 or rWireV<=0.0 or rTime<=0.0 or rRho<=0.0 or rDeposit<=0.0) else "
    "(rDeposit/(3.14159265/4.0*(rWireD/1000.0)**2*rWireV*rTime*rRho)*100.0)",
    locs=[("rSec", "REAL", "焊丝截面积 m2")],
)

# ================= c12 循环流化床床料存量与流化风量 =================
c12 = F(
    [("rBedP", "REAL", "布风板床压 kPa"), ("rArea", "REAL", "布风板面积 m2"),
     ("rSuper", "REAL", "空塔流化速度 m/s"), ("rBulk", "REAL", "床料堆积密度 kg/m3")],
    [("rMass", "REAL", "床料存量 t"), ("rHeight", "REAL", "静止床料高度 m"),
     ("rAirQ", "REAL", "流化风量 m3/h"), OK],
    """    rMass := 0.0;                               // 床料量默认清零
    rHeight := 0.0;                             // 料层高默认清零
    rAirQ := 0.0;                               // 风量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rBedP <= 0.0) OR (rArea <= 0.0) THEN    // 床压与面积须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rSuper <= 0.0) OR (rBulk <= 0.0) THEN   // 流化速度与堆积密度须为正
        RETURN;                                 // 除零保护出口
    END_IF;
    rMass := rBedP * 1000.0 * rArea / 9.81 / 1000.0;    // 床压×面积/g → t
    rHeight := rBedP * 1000.0 / 9.81 / rBulk;   // 料层高＝压降/(g×堆积密度)
    rAirQ := rSuper * rArea * 3600.0;           // 风量＝空塔速度×面积×3600
    bOk := TRUE;                                // 计算有效
    {F} := rMass;                               // 返回主值：床料存量
""",
    "0.0 if (rBedP<=0.0 or rArea<=0.0 or rSuper<=0.0 or rBulk<=0.0) else "
    "(rBedP*1000.0*rArea/9.81/1000.0)",
    locs=[],
)

# ================= c13 打叶复烤出片率与单箱耗叶 =================
c13 = F(
    [("rFeed", "REAL", "原烟投料量 t"), ("rSlice", "REAL", "片烟产出 t"),
     ("rStem", "REAL", "烟梗产出 t"), ("rDust", "REAL", "碎末产出 t"),
     ("rBox", "REAL", "成品片烟箱数")],
    [("rYield", "REAL", "出片率 %"), ("rStemRate", "REAL", "梗产出率 %"),
     ("rLoss", "REAL", "损耗率 %"), ("rLeafPerBox", "REAL", "单箱耗原烟 kg/箱"), OK],
    """    rYield := 0.0;                              // 出片率默认清零
    rStemRate := 0.0;                           // 梗率默认清零
    rLoss := 0.0;                               // 损耗率默认清零
    rLeafPerBox := 0.0;                         // 单箱耗叶默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rFeed <= 0.0) OR (rBox <= 0.0) THEN     // 投料量与箱数须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rSlice < 0.0) OR (rStem < 0.0) THEN     // 产出不得为负
        RETURN;                                 // 参数越界出口
    END_IF;
    IF rDust < 0.0 THEN                         // 碎末不得为负
        RETURN;                                 // 参数越界出口
    END_IF;
    rSum := rSlice + rStem + rDust;             // 各类产出合计
    IF rSum > rFeed * 1.001 THEN                // 产出大于投料，物料不平衡
        RETURN;                                 // 物料平衡出口
    END_IF;
    rYield := rSlice / rFeed * 100.0;           // 出片率＝片烟/投料
    rStemRate := rStem / rFeed * 100.0;         // 梗产出率
    rLoss := (rFeed - rSum) / rFeed * 100.0;    // 损耗率
    rLeafPerBox := rFeed * 1000.0 / rBox;       // 单箱耗原烟 kg/箱
    bOk := TRUE;                                // 计算有效
    {F} := rYield;                              // 返回主值：出片率
""",
    "0.0 if (rFeed<=0.0 or rBox<=0.0 or rSlice<0.0 or rStem<0.0 or rDust<0.0 or rSlice+rStem+rDust>rFeed*1.001) else "
    "(rSlice/rFeed*100.0)",
    locs=[("rSum", "REAL", "各类产出合计 t")],
)

# ================= c14 液压站油温平衡 =================
c14 = F(
    [("rP", "REAL", "系统工作压力 MPa"), ("rQ", "REAL", "泵输出流量 L/min"),
     ("rEff", "REAL", "系统总效率 %"), ("rTankA", "REAL", "油箱散热面积 m2"),
     ("rK", "REAL", "油箱散热系数 W/(m2·K)"), ("rAmb", "REAL", "环境温度 °C")],
    [("rLoss", "REAL", "发热功率 kW"), ("rDeltaT", "REAL", "稳态温升 K"),
     ("rOilT", "REAL", "稳态油温 °C"), ("rCool", "REAL", "需加冷却功率 kW"), OK],
    """    rLoss := 0.0;                               // 发热默认清零
    rDeltaT := 0.0;                             // 温升默认清零
    rOilT := 0.0;                               // 油温默认清零
    rCool := 0.0;                               // 冷却需求默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rP <= 0.0) OR (rQ <= 0.0) THEN          // 压力与流量须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 100.0) THEN     // 总效率须在 (0,100]
        RETURN;                                 // 效率异常出口
    END_IF;
    IF (rTankA <= 0.0) OR (rK <= 0.0) THEN      // 散热面积与系数须为正
        RETURN;                                 // 除零保护出口
    END_IF;
    IF rAmb < -50.0 THEN                        // 环境温度下限
        RETURN;                                 // 参数越界出口
    END_IF;
    rLoss := rP * rQ / 60.0 * (1.0 - rEff / 100.0);  // 液压功率 P·Q/60（MPa·L/min→kW）×损失比
    rDeltaT := rLoss * 1000.0 / (rK * rTankA);  // 温升＝发热/(散热系数×面积)
    rOilT := rAmb + rDeltaT;                    // 稳态油温
    rCool := rLoss - (60.0 - rAmb) * rK * rTankA / 1000.0;  // 维持油温≤60°C 所需冷却功率
    IF rCool < 0.0 THEN                         // 自然散热已足够
        rCool := 0.0;                           // 冷却需求归零
    END_IF;
    bOk := TRUE;                                // 计算有效
    {F} := rOilT;                               // 返回主值：稳态油温
""",
    "0.0 if (rP<=0.0 or rQ<=0.0 or rEff<=0.0 or rEff>100.0 or rTankA<=0.0 or rK<=0.0 or rAmb<-50.0) else "
    "(rAmb+rP*rQ/60.0*(1.0-rEff/100.0)*1000.0/(rK*rTankA))",
    locs=[],
)

# ================= d01 伺服直线插补进给分量 =================
d01 = F(
    [("rDx", "REAL", "X 轴目标位移 mm"), ("rDy", "REAL", "Y 轴目标位移 mm"),
     ("rF", "REAL", "指令合成进给 mm/min"), ("rT", "REAL", "插补周期 ms")],
    [("rLen", "REAL", "插补段长度 mm"), ("rVx", "REAL", "X 轴分速度 mm/min"),
     ("rVy", "REAL", "Y 轴分速度 mm/min"), ("rStep", "REAL", "单周期步长 mm"),
     ("rN", "REAL", "所需插补周期数"), OK],
    """    rLen := 0.0;                                // 段长默认清零
    rVx := 0.0;                                 // X 分速度默认清零
    rVy := 0.0;                                 // Y 分速度默认清零
    rStep := 0.0;                               // 步长默认清零
    rN := 0.0;                                  // 周期数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rDx = 0.0) AND (rDy = 0.0) THEN         // 零位移无插补段
        RETURN;                                 // 空段出口
    END_IF;
    IF (rF <= 0.0) OR (rT <= 0.0) THEN          // 进给与周期须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rLen := SQRT(rDx * rDx + rDy * rDy);        // 合成段长
    rVx := rF * rDx / rLen;                     // X 分速度按位移比例分配
    rVy := rF * rDy / rLen;                     // Y 分速度按位移比例分配
    rStep := rF * (rT / 60000.0);               // 单周期步长＝进给(m/s)×周期(s)
    IF rStep <= 0.0 THEN                        // 步长非正
        RETURN;                                 // 除零保护出口
    END_IF;
    rN := CEIL(rLen / rStep);                   // 周期数向上取整（末段不足一步也补齐）
    bOk := TRUE;                                // 计算有效
    {F} := rN;                                  // 返回主值：插补周期数
""",
    "0.0 if ((rDx==0.0 and rDy==0.0) or rF<=0.0 or rT<=0.0) else "
    "math.ceil((rDx*rDx+rDy*rDy)**0.5/(rF*(rT/60000.0)))",
    locs=[],
)

# ================= d02 诊断覆盖率与 PFH =================
d02 = F(
    [("rMttfY", "REAL", "通道 MTTFd 年"), ("rSafe", "REAL", "安全失效比例 %"),
     ("rDc", "REAL", "诊断覆盖率 %")],
    [("rLambdaT", "REAL", "总失效率 1/h"), ("rPfh", "REAL", "危险未检出失效率 1/h"),
     ("rSff", "REAL", "安全失效分数 %"), ("bSil2", "BOOL", "满足 SIL2 PFH 上限"), OK],
    """    rLambdaT := 0.0;                            // 总失效率默认清零
    rPfh := 0.0;                                // PFH 默认清零
    rSff := 0.0;                                // SFF 默认清零
    bSil2 := FALSE;                             // 默认不满足 SIL2
    bOk := FALSE;                               // 默认数据无效
    IF rMttfY <= 0.0 THEN                       // MTTFd 须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rSafe < 0.0) OR (rSafe > 100.0) THEN    // 安全失效比例须在 [0,100]
        RETURN;                                 // 参数越界出口
    END_IF;
    IF (rDc <= 0.0) OR (rDc > 100.0) THEN       // 诊断覆盖率须在 (0,100]
        RETURN;                                 // 参数越界出口
    END_IF;
    rLambdaT := 1.0 / (rMttfY * 8760.0);        // 年→小时，取倒数得失效率
    rLd := rLambdaT * (1.0 - rSafe / 100.0);    // 危险失效占总失效比例
    rLdd := rLd * (rDc / 100.0);                // 被诊断覆盖的危险失效
    rPfh := rLd - rLdd;                         // 危险未检出失效率（1oo1 平均 PFH 近似）
    rSff := (rLambdaT * rSafe / 100.0 + rLdd) / rLambdaT * 100.0;   // SFF＝(λs+λdd)/λ总
    IF rPfh <= 1.0E-6 THEN                      // SIL2 区间 1E-7~1E-6
        bSil2 := TRUE;                          // 满足上限
    END_IF;
    bOk := TRUE;                                // 计算有效
    {F} := rPfh;                                // 返回主值：PFH
""",
    "0.0 if (rMttfY<=0.0 or rSafe<0.0 or rSafe>100.0 or rDc<=0.0 or rDc>100.0) else "
    "(1.0/(rMttfY*8760.0)*(1.0-rSafe/100.0)*(1.0-rDc/100.0))",
    locs=[("rLd", "REAL", "危险失效率 1/h"), ("rLdd", "REAL", "已检出危险失效率 1/h")],
)

# ================= d03 电机三相电流不平衡诊断 =================
d03 = F(
    [("rIa", "REAL", "A 相电流 A"), ("rIb", "REAL", "B 相电流 A"),
     ("rIc", "REAL", "C 相电流 A"), ("rRated", "REAL", "电机额定电流 A")],
    [("rAvg", "REAL", "三相平均电流 A"), ("rUnb", "REAL", "电流不平衡度 %"),
     ("rCapA", "REAL", "降额后可用电流 A"), ("bAlarm", "BOOL", "不平衡超 5% 报警"), OK],
    """    rAvg := 0.0;                                // 平均电流默认清零
    rUnb := 0.0;                                // 不平衡度默认清零
    rCapA := 0.0;                               // 可用电流默认清零
    bAlarm := FALSE;                            // 默认不报警
    bOk := FALSE;                               // 默认数据无效
    IF (rIa <= 0.0) OR (rIb <= 0.0) THEN        // 三相电流须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rIc <= 0.0) OR (rRated <= 0.0) THEN     // 电流与额定值须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rAvg := (rIa + rIb + rIc) / 3.0;            // 三相算术平均
    rD1 := ABS(rIa - rAvg);                     // A 相偏差绝对值
    rD2 := ABS(rIb - rAvg);                     // B 相偏差绝对值
    rD3 := ABS(rIc - rAvg);                     // C 相偏差绝对值
    rDev := MAX(MAX(rD1, rD2), rD3);            // 最大偏差
    rUnb := rDev / rAvg * 100.0;                // 不平衡度＝最大偏差/平均（NEMA 定义）
    rCapA := rRated * (1.0 - 0.02 * rUnb);      // 每 1% 不平衡降额 2%
    IF rCapA < 0.0 THEN                         // 降额不得为负
        rCapA := 0.0;                           // 归零
    END_IF;
    IF rUnb > 5.0 THEN                          // NEMA MG1 建议 5% 以内
        bAlarm := TRUE;                         // 置不平衡报警
    END_IF;
    bOk := TRUE;                                // 计算有效
    {F} := rUnb;                                // 返回主值：不平衡度
""",
    "0.0 if (rIa<=0.0 or rIb<=0.0 or rIc<=0.0 or rRated<=0.0) else "
    "(max(abs(rIa-(rIa+rIb+rIc)/3.0),abs(rIb-(rIa+rIb+rIc)/3.0),abs(rIc-(rIa+rIb+rIc)/3.0))/((rIa+rIb+rIc)/3.0)*100.0)",
    locs=[("rD1", "REAL", "A 相偏差"), ("rD2", "REAL", "B 相偏差"),
          ("rD3", "REAL", "C 相偏差"), ("rDev", "REAL", "最大偏差")],
)

# ================= d04 窗函数频谱分辨率 =================
d04 = F(
    [("rFs", "REAL", "采样率 Hz"), ("rN", "REAL", "采样点数"),
     ("rLobe", "REAL", "窗主瓣宽度 bins"), ("rEnbw", "REAL", "等效噪声带宽 bins"),
     ("rDfReq", "REAL", "要求分辨的最小频率间隔 Hz")],
    [("rDf", "REAL", "频率分辨率 Hz"), ("rT", "REAL", "采集时长 s"),
     ("rLobeHz", "REAL", "主瓣宽度 Hz"), ("rEnbwHz", "REAL", "等效噪声带宽 Hz"),
     ("rNneed", "REAL", "满足要求所需点数"), OK],
    """    rDf := 0.0;                                 // 分辨率默认清零
    rT := 0.0;                                  // 时长默认清零
    rLobeHz := 0.0;                             // 主瓣宽默认清零
    rEnbwHz := 0.0;                             // 噪声带宽默认清零
    rNneed := 0.0;                              // 所需点数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rFs <= 0.0) OR (rN <= 0.0) THEN         // 采样率与点数须为正
        RETURN;                                 // 除零保护出口
    END_IF;
    IF (rLobe <= 0.0) OR (rEnbw <= 0.0) THEN    // 窗参数须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF rDfReq <= 0.0 THEN                       // 要求分辨率须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rDf := rFs / rN;                            // 分辨率＝采样率/点数
    rT := rN / rFs;                             // 采集时长＝点数/采样率
    rLobeHz := rLobe * rDf;                     // 主瓣宽度（系数由窗类型给定）
    rEnbwHz := rEnbw * rDf;                     // 等效噪声带宽
    rNneed := CEIL(rFs / rDfReq);               // 满足间隔要求所需最少点数
    bOk := TRUE;                                // 计算有效
    {F} := rDf;                                 // 返回主值：频率分辨率
""",
    "0.0 if (rFs<=0.0 or rN<=0.0 or rLobe<=0.0 or rEnbw<=0.0 or rDfReq<=0.0) else "
    "(rFs/rN)",
    locs=[],
)

# ================= d05 定时器晶振漂移与校准周期 =================
d05 = F(
    [("rPpm", "REAL", "晶振频率偏差 ppm"), ("rInterval", "REAL", "当前校准周期 h"),
     ("rTol", "REAL", "允许累计误差 ms")],
    [("rMsH", "REAL", "每小时漂移 ms/h"), ("rAcc", "REAL", "校准周期内累计误差 ms"),
     ("rMaxInt", "REAL", "允许最长校准周期 h"), ("rFactor", "REAL", "走时补偿系数"), OK],
    """    rMsH := 0.0;                                // 小时漂移默认清零
    rAcc := 0.0;                                // 累计误差默认清零
    rMaxInt := 0.0;                             // 最长周期默认清零
    rFactor := 0.0;                             // 补偿系数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rPpm = 0.0 THEN                          // 零偏差无需补偿
        rFactor := 1.0;                         // 系数置 1
        bOk := TRUE;                            // 计算有效（无漂移工况）
        {F} := 0.0;                             // 返回主值：零漂移
        RETURN;                                 // 正常出口
    END_IF;
    IF (rInterval <= 0.0) OR (rTol <= 0.0) THEN // 周期与容差须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF ABS(rPpm) > 1000.0 THEN                  // 偏差超出晶振合理范围
        RETURN;                                 // 参数越界出口
    END_IF;
    rMsH := ABS(rPpm) * 3.6;                    // ppm=1E-6 s/s → 3.6 ms/h
    rAcc := rMsH * rInterval;                   // 周期内累计误差
    rMaxInt := rTol / rMsH;                     // 允许最长校准周期
    rFactor := 1.0 + rPpm * 1.0E-6;             // 走时补偿系数（正偏差需减速）
    bOk := TRUE;                                // 计算有效
    {F} := rMsH;                                // 返回主值：小时漂移
""",
    "0.0 if rPpm==0.0 else (0.0 if (rInterval<=0.0 or rTol<=0.0 or abs(rPpm)>1000.0) else abs(rPpm)*3.6)",
    locs=[],
)

# ================= d06 润滑油清洁度 ISO 4406 分级诊断 =================
d06 = F(
    [("rC4", "REAL", "≥4um 颗粒数 颗/mL"), ("rC6", "REAL", "≥6um 颗粒数 颗/mL"),
     ("rC14", "REAL", "≥14um 颗粒数 颗/mL"), ("rT4", "REAL", "≥4um 目标等级代码"),
     ("rT6", "REAL", "≥6um 目标等级代码"), ("rT14", "REAL", "≥14um 目标等级代码")],
    [("rCode4", "REAL", "≥4um 实测等级代码"), ("rCode6", "REAL", "≥6um 实测等级代码"),
     ("rCode14", "REAL", "≥14um 实测等级代码"), ("bAlarm", "BOOL", "任一级超目标即报警"), OK],
    """    rCode4 := 0.0;                              // 4um 代码默认清零
    rCode6 := 0.0;                              // 6um 代码默认清零
    rCode14 := 0.0;                             // 14um 代码默认清零
    bAlarm := FALSE;                            // 默认不报警
    bOk := FALSE;                               // 默认数据无效
    IF (rC4 <= 0.0) OR (rC6 <= 0.0) THEN        // 颗粒计数须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF rC14 <= 0.0 THEN                         // 14um 计数须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rT4 <= 0.0) OR (rT6 <= 0.0) THEN        // 目标代码须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF rT14 <= 0.0 THEN                         // 14um 目标代码须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rCode4 := CEIL(LN(rC4) / 0.6931472) + 7.0;  // ISO 4406：代码＝ceil(log2 N)+7
    rCode6 := CEIL(LN(rC6) / 0.6931472) + 7.0;  // 6um 通道分级
    rCode14 := CEIL(LN(rC14) / 0.6931472) + 7.0;    // 14um 通道分级
    IF (rCode4 > rT4) OR (rCode6 > rT6) THEN    // 前两级任一超目标
        bAlarm := TRUE;                         // 置报警
    END_IF;
    IF rCode14 > rT14 THEN                      // 第三级超目标
        bAlarm := TRUE;                         // 置报警
    END_IF;
    bOk := TRUE;                                // 计算有效
    {F} := rCode4;                              // 返回主值：4um 等级代码
""",
    "0.0 if (rC4<=0.0 or rC6<=0.0 or rC14<=0.0 or rT4<=0.0 or rT6<=0.0 or rT14<=0.0) else "
    "(math.ceil(math.log(rC4)/0.6931472)+7.0)",
    locs=[],
)

FAMS = {}
for _k in ("c01", "c02", "c03", "c04", "c05", "c06", "c07", "c08", "c09", "c10",
           "c11", "c12", "c13", "c14", "d01", "d02", "d03", "d04", "d05", "d06"):
    FAMS[_k] = globals()[_k]
FM.FAMS.update(FAMS)
