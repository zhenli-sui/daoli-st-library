# -*- coding: utf-8 -*-
"""R199 公式族（20 族，全新语义；与 R188~R198 已开域零重叠）。

沿用 _r197_fam 约定：body 每行必带同行 // 注释；除法一律前置零闸；
π 写字面量 3.14159265；py 为闭式第二实现，供 emit 回代验收向量，禁手写数字。
编译器已踩坑规避：不用 MOD() 函数式前缀；不用 ** 运算符；REAL/DINT 显式转换；
不使用 ACOS/ASIN（stub 未声明）；EXPT 指数保持 REAL；比较链用 ELSIF；
同一符号不得同时出现在 VAR_OUTPUT 与 VAR（E004）。

撞名处置（R199 三轮探针，命中 7 处逐条替换）：
  c01 铜闪速熔炼 氧料比 已被 FC_DL_FlashFurnaceOxygenRatio 占 → 改「冰铜品位/造锍平衡」；
  c06 啤酒糖化 已被 FC_DL_BrewhouseExtractYield 占（L1 全等）→ 改「密炼机填充系数」；
  d01 中值滤波 已被 FB_DL_MedianFilter 占（L2b 子串）→ 改「定点数 Q 格式缩放」；
  d05 冗余切换 已被 FB_DL_RedundantSwitch 占（L2b 子串）→ 改「系统可用度」；
  d01 备选 RGA 已被 FC_DL_TwoLoopRgaPairingCalc 占（L3 交集=3）→ 弃用；
  备选 电缆桥架填充率 / 回转窑筒体扫描 均 L3 命中 → 弃用。
"""
import _r183_fam as FM


def F(ins, outs, body, py, locs=(), ret="REAL", deps=None):
    return dict(ins=ins, outs=outs, body=body, py=py, locs=list(locs), ret=ret, deps=deps)


OK = ("bOk", "BOOL", "计算有效（FALSE = 输入越界或工况不成立）")

# ================= c01 铜闪速熔炼冰铜品位与造锍平衡 =================
c01 = F(
    [("rConc", "REAL", "铜精矿处理量 t/d"), ("rCu", "REAL", "精矿含铜 %"),
     ("rFe", "REAL", "精矿含铁 %"), ("rS", "REAL", "精矿含硫 %"),
     ("rOx", "REAL", "硫氧化率 %（进入烟气的硫占比）")],
    [("rGrade", "REAL", "冰铜品位 %Cu"), ("rMatte", "REAL", "冰硫产量 t/d"),
     ("rO2h", "REAL", "氧化需氧量 Nm3/h"), OK],
    """    rGrade := 0.0;                              // 冰铜品位默认清零
    rMatte := 0.0;                              // 冰铜产量默认清零
    rO2h := 0.0;                                // 需氧量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rConc <= 0.0) OR (rCu <= 0.0) THEN      // 处理量与含铜须为正
        RETURN;                                 // 给料异常出口
    END_IF;
    IF (rCu > 100.0) OR (rFe < 0.0) OR (rS <= 0.0) THEN   // 成分须在合理区间
        RETURN;                                 // 成分异常出口
    END_IF;
    IF (rOx < 0.0) OR (rOx >= 100.0) THEN       // 硫氧化率须在 [0,100)
        RETURN;                                 // 氧化率异常出口
    END_IF;
    rCuT := rConc * rCu / 100.0;                // 日进铜量 t/d
    rFeT := rConc * rFe / 100.0;                // 日进铁量 t/d
    rST := rConc * rS / 100.0;                  // 日进硫量 t/d
    rSox := rST * rOx / 100.0;                  // 被氧化进入烟气的硫
    rSmat := rST - rSox;                        // 残留于冰铜中的硫
    rMatte := rCuT + rFeT + rSmat;              // 冰铜＝铜+铁+残硫（造锍平衡）
    IF rMatte <= 0.0 THEN                       // 冰铜量为零无法求品位
        RETURN;                                 // 除零保护出口
    END_IF;
    rGrade := rCuT / rMatte * 100.0;            // 冰铜品位＝铜量/冰铜量
    rO2h := rSox * 1000.0 * 0.7 / 24.0;         // 硫氧化耗氧 0.7 Nm3/kg S 折小时
    bOk := TRUE;                                // 计算有效
    {F} := rGrade;                              // 返回主值：冰铜品位
""",
    "0.0 if (rConc<=0.0 or rCu<=0.0 or rCu>100.0 or rFe<0.0 or rS<=0.0 or rOx<0.0 or rOx>=100.0) else "
    "((rConc*rCu/100.0)/(rConc*rCu/100.0+rConc*rFe/100.0+rConc*rS/100.0-rConc*rS/100.0*rOx/100.0)*100.0)",
    locs=[("rCuT", "REAL", "日进铜量 t/d"), ("rFeT", "REAL", "日进铁量 t/d"),
          ("rST", "REAL", "日进硫量 t/d"), ("rSox", "REAL", "氧化硫量 t/d"),
          ("rSmat", "REAL", "冰铜残硫 t/d")],
)

# ================= c02 浮法玻璃拉引量与熔窑单位热耗 =================
c02 = F(
    [("rMelt", "REAL", "熔窑日熔化量 t/d"), ("rWidth", "REAL", "板宽 m"),
     ("rThick", "REAL", "板厚 mm"), ("rSpeed", "REAL", "拉引速度 m/h"),
     ("rRho", "REAL", "玻璃密度 kg/m3"), ("rGas", "REAL", "燃气耗量 Nm3/h"),
     ("rLhv", "REAL", "燃气低位热值 MJ/Nm3")],
    [("rPull", "REAL", "日拉引量 t/d"), ("rHeat", "REAL", "单位热耗 kJ/kg"),
     ("rYield", "REAL", "成品率 %"), OK],
    """    rPull := 0.0;                               // 拉引量默认清零
    rHeat := 0.0;                               // 单位热耗默认清零
    rYield := 0.0;                              // 成品率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rMelt <= 0.0) OR (rWidth <= 0.0) THEN   // 熔化量与板宽须为正
        RETURN;                                 // 产能异常出口
    END_IF;
    IF (rThick <= 0.0) OR (rSpeed <= 0.0) THEN  // 板厚与拉速须为正
        RETURN;                                 // 板型异常出口
    END_IF;
    IF (rRho <= 0.0) OR (rGas <= 0.0) THEN      // 密度与燃气量须为正
        RETURN;                                 // 物性异常出口
    END_IF;
    IF rLhv <= 0.0 THEN                         // 热值须为正
        RETURN;                                 // 热值异常出口
    END_IF;
    rKgH := rWidth * (rThick / 1000.0) * rSpeed * rRho;   // 小时拉引质量 kg/h
    IF rKgH <= 0.0 THEN                         // 质量流量非正无法求热耗
        RETURN;                                 // 除零保护出口
    END_IF;
    rPull := rKgH * 24.0 / 1000.0;              // 日拉引量 t/d
    rHeat := rGas * rLhv * 1000.0 / rKgH;       // 单位热耗 kJ/kg（MJ→kJ 乘 1000）
    rYield := rPull / rMelt * 100.0;            // 成品率＝拉引/熔化
    bOk := TRUE;                                // 计算有效
    {F} := rHeat;                               // 返回主值：单位热耗
""",
    "0.0 if (rMelt<=0.0 or rWidth<=0.0 or rThick<=0.0 or rSpeed<=0.0 or rRho<=0.0 or rGas<=0.0 or rLhv<=0.0) else "
    "(rGas*rLhv*1000.0/(rWidth*(rThick/1000.0)*rSpeed*rRho))",
    locs=[("rKgH", "REAL", "小时拉引质量 kg/h")],
)

# ================= c03 氯碱离子膜电解碱产与盐分解率 =================
c03 = F(
    [("rI", "REAL", "槽电流 kA"), ("rCells", "REAL", "电解槽数"),
     ("rEff", "REAL", "电流效率 %"), ("rFeedNaCl", "REAL", "进槽盐水浓度 g/L"),
     ("rFlow", "REAL", "盐水流量 m3/h"), ("rConc", "REAL", "碱液浓度 %"),
     ("rRho", "REAL", "碱液密度 kg/m3")],
    [("rNaOH", "REAL", "碱产量 kg/h"), ("rSaltDecomp", "REAL", "盐分解率 %"),
     ("rAlkali", "REAL", "碱液体积流量 m3/h"), OK],
    """    rNaOH := 0.0;                               // 碱产量默认清零
    rSaltDecomp := 0.0;                         // 盐分解率默认清零
    rAlkali := 0.0;                             // 碱液流量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rI <= 0.0) OR (rCells <= 0.0) THEN      // 电流与槽数须为正
        RETURN;                                 // 电参数异常出口
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 100.0) THEN     // 电流效率须在 (0,100]
        RETURN;                                 // 效率异常出口
    END_IF;
    IF (rFeedNaCl <= 0.0) OR (rFlow <= 0.0) THEN   // 盐水浓度与流量须为正
        RETURN;                                 // 盐水异常出口
    END_IF;
    IF (rConc <= 0.0) OR (rConc > 100.0) THEN   // 碱浓度须在 (0,100]
        RETURN;                                 // 浓度异常出口
    END_IF;
    IF rRho <= 0.0 THEN                         // 碱液密度须为正
        RETURN;                                 // 密度异常出口
    END_IF;
    rTheo := rI * rCells * 1.4925;              // 理论碱量：1.4925 kg 碱/(kA·h·槽)
    rNaOH := rTheo * rEff / 100.0;              // 实际碱量按电流效率折减
    rSupply := rFeedNaCl * rFlow;               // 供盐量 kg/h（g/L×m3/h 即 kg/h）
    IF rSupply <= 0.0 THEN                      // 供盐为零无法求分解率
        RETURN;                                 // 除零保护出口
    END_IF;
    rNeedNaCl := rNaOH * 1.461;                 // 理论耗盐 58.44/40 kg NaCl/kg NaOH
    rSaltDecomp := rNeedNaCl / rSupply * 100.0; // 盐分解率＝理论耗盐/供盐
    rAlkali := rNaOH / (rConc / 100.0 * rRho);  // 碱液体积＝碱量/质量浓度
    bOk := TRUE;                                // 计算有效
    {F} := rNaOH;                               // 返回主值：碱产量
""",
    "0.0 if (rI<=0.0 or rCells<=0.0 or rEff<=0.0 or rEff>100.0 or rFeedNaCl<=0.0 or rFlow<=0.0 or rConc<=0.0 or rConc>100.0 or rRho<=0.0 or (rFeedNaCl*rFlow)<=0.0) else "
    "(rI*rCells*1.4925*rEff/100.0)",
    locs=[("rTheo", "REAL", "理论碱量 kg/h"), ("rSupply", "REAL", "供盐量 kg/h"),
          ("rNeedNaCl", "REAL", "理论耗盐 kg/h")],
)

# ================= c04 湿法磷酸萃取率与石膏过滤强度 =================
c04 = F(
    [("rOre", "REAL", "磷矿投料量 t/d"), ("rGrade", "REAL", "磷矿 P2O5 品位 %"),
     ("rGyp", "REAL", "磷石膏产出 t/d"), ("rGypP2O5", "REAL", "石膏含 P2O5 %"),
     ("rArea", "REAL", "过滤机有效面积 m2"), ("rHours", "REAL", "日运行小时 h")],
    [("rExtr", "REAL", "P2O5 萃取率 %"), ("rFilter", "REAL", "石膏过滤强度 kg/(m2·h)"),
     ("rLoss", "REAL", "P2O5 损失量 t/d"), OK],
    """    rExtr := 0.0;                               // 萃取率默认清零
    rFilter := 0.0;                             // 过滤强度默认清零
    rLoss := 0.0;                               // 损失量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rOre <= 0.0) OR (rGrade <= 0.0) THEN    // 投料与品位须为正
        RETURN;                                 // 给料异常出口
    END_IF;
    IF rGrade > 100.0 THEN                      // 品位不可能超 100%
        RETURN;                                 // 品位越界出口
    END_IF;
    IF (rGyp < 0.0) OR (rGypP2O5 < 0.0) THEN    // 石膏量与含磷不可为负
        RETURN;                                 // 石膏异常出口
    END_IF;
    IF rGypP2O5 > 100.0 THEN                    // 石膏含磷不可能超 100%
        RETURN;                                 // 含磷越界出口
    END_IF;
    IF (rArea <= 0.0) OR (rHours <= 0.0) THEN   // 面积与运行时数须为正
        RETURN;                                 // 过滤参数异常出口
    END_IF;
    rIn := rOre * rGrade / 100.0;               // 入料 P2O5 量 t/d
    IF rIn <= 0.0 THEN                          // 入料为零无法求萃取率
        RETURN;                                 // 除零保护出口
    END_IF;
    rLoss := rGyp * rGypP2O5 / 100.0;           // 随石膏损失的 P2O5
    rExtr := (rIn - rLoss) / rIn * 100.0;       // 萃取率＝(入-损)/入
    rFilter := rGyp * 1000.0 / (rArea * rHours);   // 过滤强度 kg/(m2·h)
    bOk := TRUE;                                // 计算有效
    {F} := rExtr;                               // 返回主值：萃取率
""",
    "0.0 if (rOre<=0.0 or rGrade<=0.0 or rGrade>100.0 or rGyp<0.0 or rGypP2O5<0.0 or rGypP2O5>100.0 or rArea<=0.0 or rHours<=0.0 or (rOre*rGrade/100.0)<=0.0) else "
    "((rOre*rGrade/100.0-rGyp*rGypP2O5/100.0)/(rOre*rGrade/100.0)*100.0)",
    locs=[("rIn", "REAL", "入料 P2O5 量 t/d")],
)

# ================= c05 甘蔗糖厂蒸发站蒸发强度与蒸汽单耗 =================
c05 = F(
    [("rEvap", "REAL", "蒸发水量 kg/h"), ("rArea", "REAL", "加热面积 m2"),
     ("rSteam", "REAL", "蒸汽耗量 kg/h"), ("rBxIn", "REAL", "糖汁初锤度 %Bx"),
     ("rBxOut", "REAL", "糖浆终锤度 %Bx")],
    [("rIntensity", "REAL", "蒸发强度 kg/(m2·h)"), ("rSteamRatio", "REAL", "蒸汽单耗 kg/kg"),
     ("rBrixRatio", "REAL", "锤度浓缩倍数"), OK],
    """    rIntensity := 0.0;                          // 蒸发强度默认清零
    rSteamRatio := 0.0;                         // 蒸汽单耗默认清零
    rBrixRatio := 0.0;                          // 浓缩倍数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rEvap <= 0.0) OR (rArea <= 0.0) THEN    // 蒸发量与面积须为正
        RETURN;                                 // 蒸发参数异常出口
    END_IF;
    IF rSteam <= 0.0 THEN                       // 蒸汽量须为正
        RETURN;                                 // 汽耗异常出口
    END_IF;
    IF (rBxIn <= 0.0) OR (rBxOut <= 0.0) THEN   // 锤度须为正
        RETURN;                                 // 锤度异常出口
    END_IF;
    IF rBxOut <= rBxIn THEN                     // 出口锤度必须高于入口
        RETURN;                                 // 无浓缩任务出口
    END_IF;
    rIntensity := rEvap / rArea;                // 蒸发强度＝蒸发量/加热面积
    rSteamRatio := rSteam / rEvap;              // 蒸汽单耗＝汽量/蒸发水
    rBrixRatio := rBxOut / rBxIn;               // 锤度浓缩倍数
    bOk := TRUE;                                // 计算有效
    {F} := rIntensity;                          // 返回主值：蒸发强度
""",
    "0.0 if (rEvap<=0.0 or rArea<=0.0 or rSteam<=0.0 or rBxIn<=0.0 or rBxOut<=0.0 or rBxOut<=rBxIn) else (rEvap/rArea)",
)

# ================= c06 密炼机填充系数与班产能力 =================
c06 = F(
    [("rChamber", "REAL", "密炼室有效容积 L"), ("rBatch", "REAL", "单车装胶量 kg"),
     ("rRho", "REAL", "胶料密度 kg/L"), ("rCycle", "REAL", "混炼周期 s")],
    [("rFill", "REAL", "填充系数 %"), ("rVol", "REAL", "胶料体积 L"),
     ("rCap", "REAL", "班产能力 kg/h"), OK],
    """    rFill := 0.0;                               // 填充系数默认清零
    rVol := 0.0;                                // 胶料体积默认清零
    rCap := 0.0;                                // 班产能力默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rChamber <= 0.0) OR (rBatch <= 0.0) THEN   // 容积与装胶量须为正
        RETURN;                                 // 装料异常出口
    END_IF;
    IF rRho <= 0.0 THEN                         // 胶料密度须为正
        RETURN;                                 // 物性异常出口
    END_IF;
    IF rCycle <= 0.0 THEN                       // 混炼周期须为正
        RETURN;                                 // 周期异常出口
    END_IF;
    rVol := rBatch / rRho;                      // 胶料体积 L
    IF rVol >= rChamber THEN                    // 体积超过容积属过装
        RETURN;                                 // 过装出口
    END_IF;
    rFill := rVol / rChamber * 100.0;           // 填充系数＝胶料体积/容积
    rCap := rBatch * 3600.0 / rCycle;           // 小时产能＝单车量/周期折小时
    bOk := TRUE;                                // 计算有效
    {F} := rFill;                               // 返回主值：填充系数
""",
    "0.0 if (rChamber<=0.0 or rBatch<=0.0 or rRho<=0.0 or rCycle<=0.0 or (rBatch/rRho)>=rChamber) else ((rBatch/rRho)/rChamber*100.0)",
)

# ================= c07 印染定型机单位热耗 =================
c07 = F(
    [("rGsm", "REAL", "织物克重 g/m2"), ("rWidth", "REAL", "门幅 m"),
     ("rSpeed", "REAL", "车速 m/min"), ("rGas", "REAL", "燃气耗量 Nm3/h"),
     ("rLhv", "REAL", "燃气低位热值 MJ/Nm3")],
    [("rProd", "REAL", "小时产量 kg/h"), ("rUnit", "REAL", "单位热耗 kJ/kg"),
     ("rPerM", "REAL", "单位面积热耗 kJ/m2"), OK],
    """    rProd := 0.0;                               // 小时产量默认清零
    rUnit := 0.0;                               // 单位热耗默认清零
    rPerM := 0.0;                               // 面积热耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rGsm <= 0.0) OR (rWidth <= 0.0) THEN    // 克重与门幅须为正
        RETURN;                                 // 织物参数异常出口
    END_IF;
    IF rSpeed <= 0.0 THEN                       // 车速须为正
        RETURN;                                 // 车速异常出口
    END_IF;
    IF (rGas <= 0.0) OR (rLhv <= 0.0) THEN      // 燃气量与热值须为正
        RETURN;                                 // 燃气异常出口
    END_IF;
    rProd := rGsm * rWidth * rSpeed * 60.0 / 1000.0;   // 产量 kg/h
    IF rProd <= 0.0 THEN                        // 产量非正无法求热耗
        RETURN;                                 // 除零保护出口
    END_IF;
    rUnit := rGas * rLhv * 1000.0 / rProd;      // 单位热耗 kJ/kg
    rPerM := rGas * rLhv * 1000.0 / (rWidth * rSpeed * 60.0);   // 单位面积热耗
    bOk := TRUE;                                // 计算有效
    {F} := rUnit;                               // 返回主值：单位热耗
""",
    "0.0 if (rGsm<=0.0 or rWidth<=0.0 or rSpeed<=0.0 or rGas<=0.0 or rLhv<=0.0 or (rGsm*rWidth*rSpeed*60.0/1000.0)<=0.0) else "
    "(rGas*rLhv*1000.0/(rGsm*rWidth*rSpeed*60.0/1000.0))",
)

# ================= c08 活性污泥泥龄与剩余污泥量 =================
c08 = F(
    [("rV", "REAL", "曝气池有效容积 m3"), ("rMlss", "REAL", "混合液污泥浓度 mg/L"),
     ("rQw", "REAL", "日排剩余污泥 m3/d"), ("rXr", "REAL", "回流污泥浓度 mg/L"),
     ("rQe", "REAL", "日出水流量 m3/d"), ("rXe", "REAL", "出水悬浮固体 mg/L")],
    [("rSrt", "REAL", "污泥龄 d"), ("rWaste", "REAL", "日排泥干量 kg/d"),
     ("rMass", "REAL", "系统污泥总量 kg"), OK],
    """    rSrt := 0.0;                                // 泥龄默认清零
    rWaste := 0.0;                              // 排泥干量默认清零
    rMass := 0.0;                               // 系统泥量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rV <= 0.0) OR (rMlss <= 0.0) THEN       // 池容与污泥浓度须为正
        RETURN;                                 // 池体参数异常出口
    END_IF;
    IF (rQw < 0.0) OR (rXr < 0.0) THEN          // 排泥量与回流浓度不可为负
        RETURN;                                 // 排泥异常出口
    END_IF;
    IF (rQe < 0.0) OR (rXe < 0.0) THEN          // 出水流量与悬浮固体不可为负
        RETURN;                                 // 出水异常出口
    END_IF;
    rMass := rV * rMlss / 1000.0;               // 系统污泥总量 kg（mg/L→kg/m3）
    rWaste := rQw * rXr / 1000.0;               // 排泥带出干量 kg/d
    rOut := rQe * rXe / 1000.0;                 // 出水带出干量 kg/d
    rTot := rWaste + rOut;                      // 日污泥总排出量
    IF rTot <= 0.0 THEN                         // 无排出则泥龄无穷大
        RETURN;                                 // 除零保护出口
    END_IF;
    rSrt := rMass / rTot;                       // 泥龄＝系统泥量/日排出
    bOk := TRUE;                                // 计算有效
    {F} := rSrt;                                // 返回主值：污泥龄
""",
    "0.0 if (rV<=0.0 or rMlss<=0.0 or rQw<0.0 or rXr<0.0 or rQe<0.0 or rXe<0.0 or (rQw*rXr/1000.0+rQe*rXe/1000.0)<=0.0) else "
    "((rV*rMlss/1000.0)/(rQw*rXr/1000.0+rQe*rXe/1000.0))",
    locs=[("rOut", "REAL", "出水带出干量 kg/d"), ("rTot", "REAL", "日总排出量 kg/d")],
)

# ================= c09 布袋除尘器过滤风速与捕尘量 =================
c09 = F(
    [("rQ", "REAL", "处理风量 m3/h"), ("rBags", "REAL", "滤袋数量"),
     ("rBagArea", "REAL", "单袋过滤面积 m2"), ("rIn", "REAL", "入口含尘浓度 g/m3"),
     ("rOut", "REAL", "出口含尘浓度 mg/m3")],
    [("rVel", "REAL", "过滤风速 m/min"), ("rArea", "REAL", "总过滤面积 m2"),
     ("rDust", "REAL", "捕集粉尘量 kg/h"), ("rEff", "REAL", "除尘效率 %"), OK],
    """    rVel := 0.0;                                // 过滤风速默认清零
    rArea := 0.0;                               // 过滤面积默认清零
    rDust := 0.0;                               // 捕尘量默认清零
    rEff := 0.0;                                // 除尘效率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rBags <= 0.0) THEN       // 风量与袋数须为正
        RETURN;                                 // 风量异常出口
    END_IF;
    IF rBagArea <= 0.0 THEN                     // 单袋面积须为正
        RETURN;                                 // 滤袋异常出口
    END_IF;
    IF (rIn <= 0.0) OR (rOut < 0.0) THEN        // 入口须正、出口不可负
        RETURN;                                 // 含尘异常出口
    END_IF;
    IF rOut > rIn * 1000.0 THEN                 // 出口不得超过入口（单位换算后）
        RETURN;                                 // 浓度矛盾出口
    END_IF;
    rArea := rBags * rBagArea;                  // 总过滤面积 m2
    IF rArea <= 0.0 THEN                        // 面积非正无法求风速
        RETURN;                                 // 除零保护出口
    END_IF;
    rVel := rQ / 60.0 / rArea;                  // 过滤风速＝风量(m3/min)/面积
    rDust := rQ * (rIn - rOut / 1000.0) / 1000.0;   // 捕尘 kg/h（mg→g 折 kg）
    rEff := (rIn - rOut / 1000.0) / rIn * 100.0;    // 效率＝(入-出)/入
    bOk := TRUE;                                // 计算有效
    {F} := rVel;                                // 返回主值：过滤风速
""",
    "0.0 if (rQ<=0.0 or rBags<=0.0 or rBagArea<=0.0 or rIn<=0.0 or rOut<0.0 or rOut>rIn*1000.0) else (rQ/60.0/(rBags*rBagArea))",
)

# ================= c10 露天台阶爆破单位炸药消耗 =================
c10 = F(
    [("rBench", "REAL", "台阶高度 m"), ("rSpacing", "REAL", "孔距 m"),
     ("rBurden", "REAL", "排距 m"), ("rDepth", "REAL", "炮孔深度 m"),
     ("rCharge", "REAL", "单孔装药量 kg"), ("rRho", "REAL", "矿石体重 t/m3")],
    [("rFactor", "REAL", "单位炸药消耗 kg/t"), ("rVol", "REAL", "单孔崩矿量 t"),
     ("rPerM", "REAL", "延米装药 kg/m"), OK],
    """    rFactor := 0.0;                             // 单耗默认清零
    rVol := 0.0;                                // 崩矿量默认清零
    rPerM := 0.0;                               // 延米装药默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rBench <= 0.0) OR (rSpacing <= 0.0) THEN   // 台阶与孔距须为正
        RETURN;                                 // 孔网异常出口
    END_IF;
    IF (rBurden <= 0.0) OR (rDepth <= 0.0) THEN    // 排距与孔深须为正
        RETURN;                                 // 排距异常出口
    END_IF;
    IF (rCharge <= 0.0) OR (rRho <= 0.0) THEN      // 装药与体重须为正
        RETURN;                                 // 装药异常出口
    END_IF;
    rVol := rSpacing * rBurden * rBench * rRho;    // 单孔崩矿量 t
    IF rVol <= 0.0 THEN                         // 崩矿量非正无法求单耗
        RETURN;                                 // 除零保护出口
    END_IF;
    rFactor := rCharge / rVol;                  // 单耗＝装药/崩矿量
    rPerM := rCharge / rDepth;                  // 延米装药 kg/m
    bOk := TRUE;                                // 计算有效
    {F} := rFactor;                             // 返回主值：单位炸药消耗
""",
    "0.0 if (rBench<=0.0 or rSpacing<=0.0 or rBurden<=0.0 or rDepth<=0.0 or rCharge<=0.0 or rRho<=0.0) else (rCharge/(rSpacing*rBurden*rBench*rRho))",
)

# ================= c11 注水井注水指数与井底流压 =================
c11 = F(
    [("rQ", "REAL", "日注水量 m3/d"), ("rWhp", "REAL", "井口注入压力 MPa"),
     ("rHydro", "REAL", "静水柱压力 MPa"), ("rFric", "REAL", "管柱摩阻 MPa"),
     ("rRes", "REAL", "地层压力 MPa"), ("rThick", "REAL", "有效厚度 m")],
    [("rIiw", "REAL", "注水指数 m3/(d·MPa)"), ("rBhp", "REAL", "井底流压 MPa"),
     ("rSpec", "REAL", "比吸水指数 m3/(d·MPa·m)"), OK],
    """    rIiw := 0.0;                                // 注水指数默认清零
    rBhp := 0.0;                                // 井底流压默认清零
    rSpec := 0.0;                               // 比吸水指数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rThick <= 0.0) THEN      // 注水量与厚度须为正
        RETURN;                                 // 注水参数异常出口
    END_IF;
    IF (rWhp <= 0.0) OR (rHydro <= 0.0) THEN    // 井口与静水柱压力须为正
        RETURN;                                 // 压力异常出口
    END_IF;
    IF (rFric < 0.0) OR (rRes <= 0.0) THEN      // 摩阻不可负、地层压力须正
        RETURN;                                 // 压力异常出口
    END_IF;
    rBhp := rWhp + rHydro - rFric;              // 井底流压＝井口+液柱-摩阻
    rDp := rBhp - rRes;                         // 有效注水压差
    IF rDp <= 0.0 THEN                          // 无压差则无法注水
        RETURN;                                 // 压差非正出口
    END_IF;
    rIiw := rQ / rDp;                           // 注水指数＝注水量/压差
    rSpec := rIiw / rThick;                     // 比吸水指数按厚度归一
    bOk := TRUE;                                // 计算有效
    {F} := rIiw;                                // 返回主值：注水指数
""",
    "0.0 if (rQ<=0.0 or rThick<=0.0 or rWhp<=0.0 or rHydro<=0.0 or rFric<0.0 or rRes<=0.0 or (rWhp+rHydro-rFric-rRes)<=0.0) else "
    "(rQ/(rWhp+rHydro-rFric-rRes))",
    locs=[("rDp", "REAL", "有效注水压差 MPa")],
)

# ================= c12 感应加热坯料温升时间 =================
c12 = F(
    [("rMass", "REAL", "单件坯料质量 kg"), ("rCp", "REAL", "比热 kJ/(kg·K)"),
     ("rDT", "REAL", "目标温升 K"), ("rP", "REAL", "电源额定功率 kW"),
     ("rEta", "REAL", "电热效率 %")],
    [("rTime", "REAL", "加热时间 s"), ("rDensity", "REAL", "功率密度 kW/kg"),
     ("rKwhT", "REAL", "单位电耗 kWh/t"), OK],
    """    rTime := 0.0;                               // 加热时间默认清零
    rDensity := 0.0;                            // 功率密度默认清零
    rKwhT := 0.0;                               // 单位电耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rMass <= 0.0) OR (rCp <= 0.0) THEN      // 质量与比热须为正
        RETURN;                                 // 坯料异常出口
    END_IF;
    IF rDT <= 0.0 THEN                          // 温升须为正
        RETURN;                                 // 温升异常出口
    END_IF;
    IF rP <= 0.0 THEN                           // 电源功率须为正
        RETURN;                                 // 功率异常出口
    END_IF;
    IF (rEta <= 0.0) OR (rEta > 100.0) THEN     // 效率须在 (0,100]
        RETURN;                                 // 效率异常出口
    END_IF;
    rNeed := rMass * rCp * rDT;                 // 加热所需热量 kJ
    rEffP := rP * rEta / 100.0;                 // 有效加热功率 kW
    IF rEffP <= 0.0 THEN                        // 有效功率为零无法加热
        RETURN;                                 // 除零保护出口
    END_IF;
    rTime := rNeed / rEffP;                     // 时间＝kJ/kW 即秒
    rDensity := rP / rMass;                     // 功率密度 kW/kg
    rKwhT := rNeed / 3600.0 / rMass * 1000.0;   // 单位电耗 kWh/t
    bOk := TRUE;                                // 计算有效
    {F} := rTime;                               // 返回主值：加热时间
""",
    "0.0 if (rMass<=0.0 or rCp<=0.0 or rDT<=0.0 or rP<=0.0 or rEta<=0.0 or rEta>100.0) else ((rMass*rCp*rDT)/(rP*rEta/100.0))",
    locs=[("rNeed", "REAL", "所需热量 kJ"), ("rEffP", "REAL", "有效功率 kW")],
)

# ================= c13 饲料制粒机环模产能与吨电耗 =================
c13 = F(
    [("rD", "REAL", "环模内径 mm"), ("rW", "REAL", "环模有效宽度 mm"),
     ("rPor", "REAL", "开孔率 %"), ("rSpeed", "REAL", "主轴转速 r/min"),
     ("rBulk", "REAL", "物料容重 kg/m3"), ("rFill", "REAL", "挤压填充系数 %"),
     ("rPower", "REAL", "主机功率 kW")],
    [("rCap", "REAL", "制粒产能 t/h"), ("rLine", "REAL", "模面线速度 m/min"),
     ("rArea", "REAL", "开孔总面积 m2"), ("rKwhT", "REAL", "吨料电耗 kWh/t"), OK],
    """    rCap := 0.0;                                // 产能默认清零
    rLine := 0.0;                               // 线速度默认清零
    rArea := 0.0;                               // 开孔面积默认清零
    rKwhT := 0.0;                               // 吨电耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rD <= 0.0) OR (rW <= 0.0) THEN          // 环模尺寸须为正
        RETURN;                                 // 环模异常出口
    END_IF;
    IF (rPor <= 0.0) OR (rPor > 100.0) THEN     // 开孔率须在 (0,100]
        RETURN;                                 // 开孔率异常出口
    END_IF;
    IF (rSpeed <= 0.0) OR (rBulk <= 0.0) THEN   // 转速与容重须为正
        RETURN;                                 // 转速异常出口
    END_IF;
    IF (rFill <= 0.0) OR (rFill > 100.0) THEN   // 填充系数须在 (0,100]
        RETURN;                                 // 系数异常出口
    END_IF;
    IF rPower <= 0.0 THEN                       // 主机功率须为正
        RETURN;                                 // 功率异常出口
    END_IF;
    rDm := rD / 1000.0;                         // 环模内径 m
    rWm := rW / 1000.0;                         // 有效宽度 m
    rArea := 3.14159265 * rDm * rWm * (rPor / 100.0);   // 开孔总面积 m2
    rLine := 3.14159265 * rDm * rSpeed / 60.0;  // 模面线速度 m/min
    rCap := rArea * rLine * rBulk * (rFill / 100.0) * 60.0 / 1000.0;   // 产能 t/h
    IF rCap <= 0.0 THEN                         // 产能非正无法求电耗
        RETURN;                                 // 除零保护出口
    END_IF;
    rKwhT := rPower / rCap;                     // 吨料电耗 kWh/t
    bOk := TRUE;                                // 计算有效
    {F} := rCap;                                // 返回主值：制粒产能
""",
    "0.0 if (rD<=0.0 or rW<=0.0 or rPor<=0.0 or rPor>100.0 or rSpeed<=0.0 or rBulk<=0.0 or rFill<=0.0 or rFill>100.0 or rPower<=0.0) else "
    "(3.14159265*(rD/1000.0)*(rW/1000.0)*(rPor/100.0)*(3.14159265*(rD/1000.0)*rSpeed/60.0)*rBulk*(rFill/100.0)*60.0/1000.0)",
    locs=[("rDm", "REAL", "环模内径 m"), ("rWm", "REAL", "有效宽度 m")],
)

# ================= c14 桥式起重机起升机构静功率 =================
c14 = F(
    [("rQ", "REAL", "额定起重量 t"), ("rV", "REAL", "起升速度 m/min"),
     ("rEta", "REAL", "机构总效率 %"), ("rDrum", "REAL", "卷筒直径 mm"),
     ("rMotor", "REAL", "电机额定转速 r/min"), ("rRatio", "REAL", "减速器总传动比")],
    [("rPow", "REAL", "起升静功率 kW"), ("rTorque", "REAL", "卷筒扭矩 N·m"),
     ("rDrumSpeed", "REAL", "卷筒转速 r/min"), ("rNeedRatio", "REAL", "所需传动比"), OK],
    """    rPow := 0.0;                                // 静功率默认清零
    rTorque := 0.0;                             // 卷筒扭矩默认清零
    rDrumSpeed := 0.0;                          // 卷筒转速默认清零
    rNeedRatio := 0.0;                          // 所需传动比默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rV <= 0.0) THEN          // 起重量与速度须为正
        RETURN;                                 // 载荷异常出口
    END_IF;
    IF (rEta <= 0.0) OR (rEta > 100.0) THEN     // 效率须在 (0,100]
        RETURN;                                 // 效率异常出口
    END_IF;
    IF (rDrum <= 0.0) OR (rMotor <= 0.0) THEN   // 卷筒与电机转速须为正
        RETURN;                                 // 机械参数异常出口
    END_IF;
    IF rRatio <= 0.0 THEN                       // 传动比须为正
        RETURN;                                 // 传动异常出口
    END_IF;
    rPow := rQ * 9.81 * rV / (60.0 * (rEta / 100.0));   // 静功率 kW
    rTorque := rQ * 1000.0 * 9.81 * (rDrum / 2000.0) / (rEta / 100.0);   // 卷筒扭矩
    rDrumSpeed := rV * 1000.0 / (3.14159265 * rDrum);   // 卷筒转速 r/min
    IF rDrumSpeed <= 0.0 THEN                   // 卷筒转速非正无法求传动比
        RETURN;                                 // 除零保护出口
    END_IF;
    rNeedRatio := rMotor / rDrumSpeed;          // 所需总传动比
    bOk := TRUE;                                // 计算有效
    {F} := rPow;                                // 返回主值：起升静功率
""",
    "0.0 if (rQ<=0.0 or rV<=0.0 or rEta<=0.0 or rEta>100.0 or rDrum<=0.0 or rMotor<=0.0 or rRatio<=0.0) else "
    "(rQ*9.81*rV/(60.0*(rEta/100.0)))",
)

# ================= d01 定点数 Q 格式缩放与溢出裕度 =================
d01 = F(
    [("rRange", "REAL", "工程量满量程"), ("rAdcBits", "REAL", "ADC 分辨率 bit"),
     ("rIntBits", "REAL", "整型位宽 bit"), ("rValue", "REAL", "当前工程量")],
    [("rScale", "REAL", "缩放因子 工程量/LSB"), ("irRaw", "INT", "整型原始码"),
     ("rMargin", "REAL", "整型溢出裕度 %"), ("rQuantErr", "REAL", "量化误差（半 LSB）"), OK],
    """    rScale := 0.0;                              // 缩放因子默认清零
    irRaw := 0;                                 // 原始码默认清零
    rMargin := 0.0;                             // 溢出裕度默认清零
    rQuantErr := 0.0;                           // 量化误差默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rRange <= 0.0) OR (rValue < 0.0) THEN   // 量程须正、当前值不可负
        RETURN;                                 // 量程异常出口
    END_IF;
    IF rValue > rRange THEN                     // 当前值不得超满量程
        RETURN;                                 // 越量程出口
    END_IF;
    IF (rAdcBits <= 0.0) OR (rAdcBits > 31.0) THEN   // ADC 位数受整型能力限制
        RETURN;                                 // 分辨率异常出口
    END_IF;
    IF (rIntBits <= 1.0) OR (rIntBits > 31.0) THEN   // 整型位宽须可容纳符号位
        RETURN;                                 // 位宽异常出口
    END_IF;
    rFull := EXPT(2.0, rAdcBits) - 1.0;         // ADC 满码值
    rImax := EXPT(2.0, rIntBits - 1.0) - 1.0;   // 有符号整型最大值
    rScale := rRange / rFull;                   // 缩放因子＝量程/满码
    IF rScale <= 0.0 THEN                       // 缩放因子非正无法折算
        RETURN;                                 // 除零保护出口
    END_IF;
    irRaw := REAL_TO_INT(rValue / rScale);      // 工程量折算整型原始码
    rMargin := (rImax - INT_TO_REAL(irRaw)) / rImax * 100.0;   // 溢出裕度
    rQuantErr := rScale / 2.0;                  // 量化误差为半 LSB
    bOk := TRUE;                                // 计算有效
    {F} := rScale;                              // 返回主值：缩放因子
""",
    "0.0 if (rRange<=0.0 or rValue<0.0 or rValue>rRange or rAdcBits<=0.0 or rAdcBits>31.0 or rIntBits<=1.0 or rIntBits>31.0) else "
    "(rRange/(2.0**rAdcBits-1.0))",
    locs=[("rFull", "REAL", "ADC 满码值"), ("rImax", "REAL", "整型最大值")],
)

# ================= d02 最小堆操作代价与堆高 =================
d02 = F(
    [("rN", "REAL", "堆内元素数")],
    [("iHeight", "INT", "堆高（层数-1）"), ("iUpMax", "INT", "插入上浮最多比较次数"),
     ("iDownMax", "INT", "出堆下沉最多比较次数"), ("rBuildBound", "REAL", "建堆比较次数上界"), OK],
    """    iHeight := 0;                               // 堆高默认清零
    iUpMax := 0;                                // 上浮次数默认清零
    iDownMax := 0;                              // 下沉次数默认清零
    rBuildBound := 0.0;                         // 建堆上界默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rN < 1.0 THEN                            // 至少一个元素才有堆
        RETURN;                                 // 规模异常出口
    END_IF;
    rLg := LN(rN) / LN(2.0);                    // 以 2 为底的元素数对数
    IF rLg < 0.0 THEN                           // 对数为负说明输入异常
        RETURN;                                 // 异常出口
    END_IF;
    iHeight := REAL_TO_INT(rLg);                // 向下取整得堆高
    iUpMax := iHeight;                          // 上浮最多穿过一层一次比较
    iDownMax := iHeight * 2;                    // 下沉每层最多两次比较
    rBuildBound := 2.0 * rN;                    // 自底向上建堆比较次数上界 2n
    bOk := TRUE;                                // 计算有效
    {F} := iHeight;                             // 返回主值：堆高
""",
    "0.0 if rN<1.0 else float(int(math.log(rN)/math.log(2.0)))",
    locs=[("rLg", "REAL", "以 2 为底的对数")],
    ret="INT",
)

# ================= d03 安全回路响应时间预算 =================
d03 = F(
    [("rSensor", "REAL", "传感器响应时间 ms"), ("rFilter", "REAL", "输入滤波时间 ms"),
     ("rScan", "REAL", "安全 PLC 扫描周期 ms"), ("rCycles", "REAL", "逻辑需跨扫描数"),
     ("rOutput", "REAL", "输出模块响应 ms"), ("rValve", "REAL", "执行元件动作时间 ms"),
     ("rAllow", "REAL", "工艺允许响应时间 ms")],
    [("rTotal", "REAL", "安全回路总响应 ms"), ("rMargin", "REAL", "时间裕度 ms"),
     ("rUtil", "REAL", "预算占用率 %"), ("bPass", "BOOL", "是否满足允许时间"), OK],
    """    rTotal := 0.0;                              // 总响应默认清零
    rMargin := 0.0;                             // 裕度默认清零
    rUtil := 0.0;                               // 占用率默认清零
    bPass := FALSE;                             // 判定默认不通过
    bOk := FALSE;                               // 默认数据无效
    IF (rSensor <= 0.0) OR (rFilter < 0.0) THEN // 传感器须正、滤波不可负
        RETURN;                                 // 传感环节异常出口
    END_IF;
    IF (rScan <= 0.0) OR (rCycles < 1.0) THEN   // 扫描周期须正、跨扫描数至少 1
        RETURN;                                 // 扫描环节异常出口
    END_IF;
    IF (rOutput <= 0.0) OR (rValve <= 0.0) THEN // 输出与执行须为正
        RETURN;                                 // 执行环节异常出口
    END_IF;
    IF rAllow <= 0.0 THEN                       // 允许时间须为正
        RETURN;                                 // 工艺约束异常出口
    END_IF;
    rTotal := rSensor + rFilter + rScan * rCycles + rOutput + rValve;   // 逐环节串联累加
    rMargin := rAllow - rTotal;                 // 裕度＝允许-实际
    rUtil := rTotal / rAllow * 100.0;           // 占用率
    bPass := rMargin >= 0.0;                    // 裕度非负即通过
    bOk := TRUE;                                // 计算有效
    {F} := rTotal;                              // 返回主值：总响应时间
""",
    "0.0 if (rSensor<=0.0 or rFilter<0.0 or rScan<=0.0 or rCycles<1.0 or rOutput<=0.0 or rValve<=0.0 or rAllow<=0.0) else "
    "(rSensor+rFilter+rScan*rCycles+rOutput+rValve)",
)

# ================= d04 电机负载率与效率曲线插值 =================
d04 = F(
    [("rRated", "REAL", "电机额定功率 kW"), ("rShaft", "REAL", "实测轴功率 kW"),
     ("rE50", "REAL", "50% 负载效率 %"), ("rE75", "REAL", "75% 负载效率 %"),
     ("rE100", "REAL", "100% 负载效率 %")],
    [("rLoad", "REAL", "负载率 %"), ("rEta", "REAL", "插值效率 %"),
     ("rLoss", "REAL", "总损耗 kW"), ("rIn", "REAL", "输入功率 kW"), OK],
    """    rLoad := 0.0;                               // 负载率默认清零
    rEta := 0.0;                                // 效率默认清零
    rLoss := 0.0;                               // 损耗默认清零
    rIn := 0.0;                                 // 输入功率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rRated <= 0.0) OR (rShaft <= 0.0) THEN   // 额定与轴功率须为正
        RETURN;                                 // 功率异常出口
    END_IF;
    IF (rE50 <= 0.0) OR (rE75 <= 0.0) OR (rE100 <= 0.0) THEN   // 效率点须为正
        RETURN;                                 // 曲线异常出口
    END_IF;
    IF (rE50 > 100.0) OR (rE75 > 100.0) OR (rE100 > 100.0) THEN   // 效率不得超过 100%
        RETURN;                                 // 效率越界出口
    END_IF;
    rLoad := rShaft / rRated * 100.0;           // 负载率＝轴功率/额定
    IF (rLoad < 50.0) OR (rLoad > 100.0) THEN   // 仅在 50~100% 区间插值
        RETURN;                                 // 区间外出口
    END_IF;
    IF rLoad <= 75.0 THEN                       // 50~75% 区间线性插值
        rEta := rE50 + (rE75 - rE50) * (rLoad - 50.0) / 25.0;
    ELSE                                        // 75~100% 区间线性插值
        rEta := rE75 + (rE100 - rE75) * (rLoad - 75.0) / 25.0;
    END_IF;
    rIn := rShaft / (rEta / 100.0);             // 输入功率＝轴功率/效率
    rLoss := rIn - rShaft;                      // 损耗＝输入-输出
    bOk := TRUE;                                // 计算有效
    {F} := rLoad;                               // 返回主值：负载率
""",
    "0.0 if (rRated<=0.0 or rShaft<=0.0 or rE50<=0.0 or rE75<=0.0 or rE100<=0.0 or rE50>100.0 or rE75>100.0 or rE100>100.0 or (rShaft/rRated*100.0)<50.0 or (rShaft/rRated*100.0)>100.0) else "
    "(rShaft/rRated*100.0)",
)

# ================= d05 冗余系统可用度与年停机时间 =================
d05 = F(
    [("rMtbf", "REAL", "平均无故障时间 h"), ("rMttr", "REAL", "平均修复时间 h"),
     ("rBeta", "REAL", "共因失效 β 因子 %"), ("rRepairT", "REAL", "冗余切换时间 h")],
    [("rA1", "REAL", "单通道可用度 %"), ("rA2", "REAL", "1oo2 结构可用度 %"),
     ("rDownY", "REAL", "年停机时间 h"), OK],
    """    rA1 := 0.0;                                 // 单通道可用度默认清零
    rA2 := 0.0;                                 // 冗余可用度默认清零
    rDownY := 0.0;                              // 年停机默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rMtbf <= 0.0) OR (rMttr <= 0.0) THEN    // 无故障与修复时间须为正
        RETURN;                                 // 可靠性参数异常出口
    END_IF;
    IF (rBeta < 0.0) OR (rBeta > 100.0) THEN    // β 因子须在 [0,100]
        RETURN;                                 // 共因参数异常出口
    END_IF;
    IF (rRepairT < 0.0) OR (rRepairT >= rMttr) THEN   // 切换时间须小于修复时间
        RETURN;                                 // 切换参数异常出口
    END_IF;
    rA1 := rMtbf / (rMtbf + rMttr) * 100.0;     // 单通道可用度
    rU1 := (100.0 - rA1) / 100.0;               // 单通道不可用度
    rU2 := (rBeta / 100.0) * rU1 + (1.0 - rBeta / 100.0) * rU1 * rU1;   // 1oo2 不可用度
    rA2 := (1.0 - rU2) * 100.0;                 // 冗余可用度
    rDownY := rU2 * 8760.0;                     // 年停机时间 h
    bOk := TRUE;                                // 计算有效
    {F} := rA1;                                 // 返回主值：单通道可用度
""",
    "0.0 if (rMtbf<=0.0 or rMttr<=0.0 or rBeta<0.0 or rBeta>100.0 or rRepairT<0.0 or rRepairT>=rMttr) else "
    "(rMtbf/(rMtbf+rMttr)*100.0)",
    locs=[("rU1", "REAL", "单通道不可用度"), ("rU2", "REAL", "1oo2 不可用度")],
)

# ================= d06 摆动门历史数据压缩比 =================
d06 = F(
    [("rN", "REAL", "原始采样点数"), ("rSeg", "REAL", "压缩后线段数"),
     ("rDead", "REAL", "摆动门死区（工程单位）"), ("rTs", "REAL", "采样周期 s")],
    [("rRatio", "REAL", "压缩比 倍"), ("rSave", "REAL", "存储节省 %"),
     ("rMaxDev", "REAL", "最大重构偏差"), ("rSegDur", "REAL", "平均线段时长 s"), OK],
    """    rRatio := 0.0;                              // 压缩比默认清零
    rSave := 0.0;                               // 节省率默认清零
    rMaxDev := 0.0;                             // 最大偏差默认清零
    rSegDur := 0.0;                             // 线段时长默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rN <= 0.0) OR (rSeg <= 0.0) THEN        // 点数与段数须为正
        RETURN;                                 // 规模异常出口
    END_IF;
    IF rSeg > rN / 2.0 THEN                     // 每段至少两点才算有效压缩
        RETURN;                                 // 无压缩收益出口
    END_IF;
    IF (rDead <= 0.0) OR (rTs <= 0.0) THEN      // 死区与采样周期须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    rRatio := rN / (2.0 * rSeg);                // 压缩比＝原始点/（段首尾两点）
    rSave := (1.0 - 2.0 * rSeg / rN) * 100.0;   // 节省率
    rMaxDev := rDead / 2.0;                     // 门内接重构偏差不超过半死区
    rSegDur := rN * rTs / rSeg;                 // 平均线段时长 s
    bOk := TRUE;                                // 计算有效
    {F} := rRatio;                              // 返回主值：压缩比
""",
    "0.0 if (rN<=0.0 or rSeg<=0.0 or rSeg>rN/2.0 or rDead<=0.0 or rTs<=0.0) else (rN/(2.0*rSeg))",
)

FAMS_LOCAL = dict(c01=c01, c02=c02, c03=c03, c04=c04, c05=c05, c06=c06, c07=c07,
                  c08=c08, c09=c09, c10=c10, c11=c11, c12=c12, c13=c13, c14=c14,
                  d01=d01, d02=d02, d03=d03, d04=d04, d05=d05, d06=d06)
FM.FAMS.update(FAMS_LOCAL)
