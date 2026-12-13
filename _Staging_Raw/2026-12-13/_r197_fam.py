# -*- coding: utf-8 -*-
"""R197 公式族（20 族，全新语义，起名前已过 GT.collide 三层比对且零命中）。

沿用 _r196_fam / _r195_fam 约定：body 每行必带同行 // 注释；除法一律前置零闸；
π 写字面量 3.14159265；py 为闭式第二实现，供 emit 回代验收向量，禁手写数字。
编译器已踩坑规避：不用 MOD() 函数式前缀；不用 ** 运算符；REAL/DINT 显式转换；
计数上取整用 WHILE 递减；位运算用 SHR(w, DINT_TO_INT(i)) 避免 E067 下行转换告警。
"""
import _r183_fam as FM


def F(ins, outs, body, py, locs=(), ret="REAL", deps=None):
    return dict(ins=ins, outs=outs, body=body, py=py, locs=list(locs), ret=ret, deps=deps)


OK = ("bOk", "BOOL", "计算有效（FALSE = 输入越界或工况不成立）")

# ================= c01 玻璃池窑熔化率与单位热耗 =================
c01 = F(
    [("rArea", "REAL", "池窑熔化面积 m2"), ("rPull", "REAL", "日拉引量 t/d"),
     ("rFuel", "REAL", "燃料耗量 Nm3/h"), ("rLhv", "REAL", "燃料低位热值 MJ/Nm3"),
     ("rKw", "REAL", "电助熔功率 kW")],
    [("rRate", "REAL", "熔化率 t/(m2·d)"), ("rHeat", "REAL", "单位热耗 kJ/kg玻璃"),
     ("rKwShare", "REAL", "电助熔热量占比 %"), OK],
    """    rRate := 0.0;                               // 熔化率默认清零
    rHeat := 0.0;                               // 单位热耗默认清零
    rKwShare := 0.0;                            // 电助熔占比默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rArea <= 0.0) OR (rPull <= 0.0) THEN    // 熔化面积与拉引量须为正
        RETURN;                                 // 几何与产量异常出口
    END_IF;
    IF (rFuel < 0.0) OR (rKw < 0.0) THEN        // 燃料与电功率不可为负
        RETURN;                                 // 能耗异常出口
    END_IF;
    IF (rFuel > 0.0) AND (rLhv <= 0.0) THEN     // 有燃料消耗则热值须为正
        RETURN;                                 // 热值异常出口
    END_IF;
    rKilnKj := rFuel * rLhv * 1000.0;           // 燃料输入热折 kJ/h
    rKwKj := rKw * 3600.0;                      // 电助熔折 kJ/h（1 kW=3600 kJ/h）
    rTotKj := rKilnKj + rKwKj;                  // 全窑总热入力
    IF rTotKj <= 0.0 THEN                       // 无任何热入力则无法折算
        RETURN;                                 // 除零保护出口
    END_IF;
    rProdKh := rPull * 1000.0 / 24.0;           // 小时产玻璃液量 kg/h
    rRate := rPull / rArea;                     // 熔化率＝日拉引量/熔化面积
    rHeat := rTotKj / rProdKh;                  // 单位热耗＝总热入力/小时产量
    rKwShare := rKwKj / rTotKj * 100.0;         // 电助熔占总热入力比
    bOk := TRUE;                                // 计算有效
    {F} := rRate;                               // 返回主值：熔化率
""",
    "0.0 if (rArea<=0.0 or rPull<=0.0 or rFuel<0.0 or rKw<0.0 or (rFuel>0.0 and rLhv<=0.0) or (rFuel*rLhv*1000.0+rKw*3600.0)<=0.0) else (rPull/rArea)",
    locs=[("rKilnKj", "REAL", "燃料输入热 kJ/h"), ("rKwKj", "REAL", "电助熔折热 kJ/h"),
          ("rTotKj", "REAL", "总热入力 kJ/h"), ("rProdKh", "REAL", "小时产量 kg/h")],
)

# ================= c02 铜闪速熔炼氧料比 =================
c02 = F(
    [("rConc", "REAL", "精矿处理量 t/d"), ("rCuPct", "REAL", "精矿含铜 %"),
     ("rSoxPct", "REAL", "可氧化硫 %"), ("rAir", "REAL", "工艺风量 Nm3/h"),
     ("rO2Frac", "REAL", "鼓风氧体积分数 0~1"), ("rTarget", "REAL", "目标氧料比 kg/kg")],
    [("rRatio", "REAL", "实际氧料比 kg O2/kg精矿"), ("rNeedT", "REAL", "理论需氧 t/d"),
     ("rDevPct", "REAL", "相对目标氧料比偏差 %"), OK],
    """    rRatio := 0.0;                              // 氧料比默认清零
    rNeedT := 0.0;                              // 理论需氧默认清零
    rDevPct := 0.0;                             // 偏差默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rConc <= 0.0) OR (rAir <= 0.0) THEN     // 投料量与风量须为正
        RETURN;                                 // 工况异常出口
    END_IF;
    IF (rO2Frac <= 0.0) OR (rO2Frac > 1.0) THEN // 氧体积分数须落在 (0,1]
        RETURN;                                 // 富氧参数异常出口
    END_IF;
    IF (rCuPct < 0.0) OR (rCuPct >= 100.0) THEN // 铜品位须在 [0,100)
        RETURN;                                 // 成分异常出口
    END_IF;
    IF (rSoxPct < 0.0) OR (rSoxPct >= 100.0) THEN   // 可氧化硫须在 [0,100)
        RETURN;                                 // 成分异常出口
    END_IF;
    IF rTarget <= 0.0 THEN                      // 目标氧料比须为正
        RETURN;                                 // 判据异常出口
    END_IF;
    rNeedT := rConc * (rCuPct / 100.0 * 0.3777 + rSoxPct / 100.0 * 1.0);   // 铜按 3/4 mol O2、硫按 1:1 计理论氧耗
    rSupT := rAir * rO2Frac * 1.4277 * 24.0 / 1000.0;   // 供氧量：Nm3/h×氧分率×氧密度1.4277 kg/Nm3 折 t/d
    rRatio := rSupT / rConc;                    // 氧料比＝供氧/精矿（同单位比）
    rDevPct := (rRatio - rTarget) / rTarget * 100.0;   // 相对目标偏差
    bOk := TRUE;                                // 计算有效
    {F} := rRatio;                              // 返回主值：氧料比
""",
    "0.0 if (rConc<=0.0 or rAir<=0.0 or rO2Frac<=0.0 or rO2Frac>1.0 or rCuPct<0.0 or rCuPct>=100.0 or rSoxPct<0.0 or rSoxPct>=100.0 or rTarget<=0.0) else ((rAir*rO2Frac*1.4277*24.0/1000.0)/rConc)",
    locs=[("rSupT", "REAL", "实际供氧 t/d")],
)

# ================= c03 啤酒糖化浸出物收得率 =================
c03 = F(
    [("rMalt", "REAL", "麦芽投料 kg"), ("rAdj", "REAL", "辅料投料 kg"),
     ("rExtMalt", "REAL", "麦芽绝干浸出率 %"), ("rExtAdj", "REAL", "辅料绝干浸出率 %"),
     ("rH2oMalt", "REAL", "麦芽水分 %"), ("rH2oAdj", "REAL", "辅料水分 %"),
     ("rWortHl", "REAL", "成品麦汁体积 hL"), ("rPlato", "REAL", "麦汁浓度 °P")],
    [("rExtPct", "REAL", "糖化收得率 %"), ("rWortExt", "REAL", "麦汁浸出物 kg"),
     ("rLossPct", "REAL", "糖化损失 %"), OK],
    """    rExtPct := 0.0;                             // 收得率默认清零
    rWortExt := 0.0;                            // 麦汁浸出物默认清零
    rLossPct := 0.0;                            // 损失默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rMalt <= 0.0) OR (rExtMalt <= 0.0) THEN // 麦芽量与浸出率须为正
        RETURN;                                 // 投料异常出口
    END_IF;
    IF (rH2oMalt < 0.0) OR (rH2oMalt >= 60.0) THEN  // 麦芽水分须在 [0,60)
        RETURN;                                 // 水分异常出口
    END_IF;
    IF (rH2oAdj < 0.0) OR (rH2oAdj >= 60.0) THEN    // 辅料水分须在 [0,60)
        RETURN;                                 // 水分异常出口
    END_IF;
    IF (rAdj > 0.0) AND (rExtAdj <= 0.0) THEN   // 有辅料则其浸出率须为正
        RETURN;                                 // 辅料参数异常出口
    END_IF;
    IF (rWortHl <= 0.0) OR (rPlato <= 0.0) THEN // 麦汁体积与浓度须为正
        RETURN;                                 // 产量异常出口
    END_IF;
    rTheory := rMalt * (1.0 - rH2oMalt / 100.0) * rExtMalt / 100.0
               + rAdj * (1.0 - rH2oAdj / 100.0) * rExtAdj / 100.0;   // 绝干浸出物理论总量 kg
    IF rTheory <= 0.0 THEN                      // 理论量为零无法求比
        RETURN;                                 // 除零保护出口
    END_IF;
    rRhoW := 1.0 + 0.0039 * rPlato;             // 麦汁密度近似 kg/L（每 °P 增 0.0039）
    rWortKg := rWortHl * 100.0 * rRhoW;         // 麦汁质量 kg（hL→L）
    rWortExt := rWortKg * rPlato / 100.0;       // 麦汁中浸出物（近似取质量分数＝°P）
    rExtPct := rWortExt / rTheory * 100.0;      // 收得率＝实得/理论
    rLossPct := 100.0 - rExtPct;                // 糖化损失＝100−收得率
    bOk := TRUE;                                // 计算有效
    {F} := rExtPct;                             // 返回主值：收得率
""",
    "0.0 if (rMalt<=0.0 or rExtMalt<=0.0 or rH2oMalt<0.0 or rH2oMalt>=60.0 or rH2oAdj<0.0 or rH2oAdj>=60.0 or (rAdj>0.0 and rExtAdj<=0.0) or rWortHl<=0.0 or rPlato<=0.0 or (rMalt*(1.0-rH2oMalt/100.0)*rExtMalt/100.0+rAdj*(1.0-rH2oAdj/100.0)*rExtAdj/100.0)<=0.0) else ((rWortHl*100.0*(1.0+0.0039*rPlato)*rPlato/100.0)/(rMalt*(1.0-rH2oMalt/100.0)*rExtMalt/100.0+rAdj*(1.0-rH2oAdj/100.0)*rExtAdj/100.0)*100.0)",
    locs=[("rTheory", "REAL", "理论浸出物 kg"), ("rRhoW", "REAL", "麦汁密度 kg/L"),
          ("rWortKg", "REAL", "麦汁质量 kg")],
)

# ================= c04 加氯消毒 CT 值校核 =================
c04 = F(
    [("rQ", "REAL", "处理水量 m3/h"), ("rV", "REAL", "接触池有效容积 m3"),
     ("rC", "REAL", "出水余氯 mg/L"), ("rKb", "REAL", "余氯衰减系数 1/min"),
     ("rTreq", "REAL", "20℃ 基准要求 CT mg·min/L"), ("rTemp", "REAL", "水温 ℃")],
    [("rT", "REAL", "实际接触时间 min"), ("rCt", "REAL", "实际有效 CT mg·min/L"),
     ("rCtReq", "REAL", "温度修正后要求 CT mg·min/L"), OK],
    """    rT := 0.0;                                  // 接触时间默认清零
    rCt := 0.0;                                 // 实际 CT 默认清零
    rCtReq := 0.0;                              // 要求 CT 默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rV <= 0.0) THEN          // 流量与池容须为正
        RETURN;                                 // 水力参数异常出口
    END_IF;
    IF (rC < 0.0) OR (rKb < 0.0) THEN           // 余氯与衰减系数不可为负
        RETURN;                                 // 水质参数异常出口
    END_IF;
    IF rTreq <= 0.0 THEN                        // 基准要求 CT 须为正
        RETURN;                                 // 判据参数异常出口
    END_IF;
    IF (rTemp <= -5.0) OR (rTemp >= 60.0) THEN  // 水温须在可消毒区间
        RETURN;                                 // 水温异常出口
    END_IF;
    rT := rV / rQ * 60.0;                       // 接触时间＝池容/流量折分钟
    rKt := rKb * rT;                            // 衰减指数（无量纲）
    IF rKt < 0.000000001 THEN                   // 无衰减或接触极短
        rDecay := 1.0;                          // 平均浓度比取 1
    ELSE
        rDecay := (1.0 - EXP(-rKt)) / rKt;      // 一阶衰减下时间平均浓度比
    END_IF;
    rCt := rC * rDecay * rT;                    // 有效 CT＝平均浓度×时间
    rFactor := 1.0 + 0.05 * (20.0 - rTemp);     // 低温加严系数：每降 1℃ 加 5%
    IF rFactor < 0.5 THEN                       // 系数下限保护
        rFactor := 0.5;                         // 钳到 0.5
    END_IF;
    rCtReq := rTreq * rFactor;                  // 温度修正后的要求 CT
    bOk := TRUE;                                // 计算有效
    {F} := rCt;                                 // 返回主值：实际 CT
""",
    "0.0 if (rQ<=0.0 or rV<=0.0 or rC<0.0 or rKb<0.0 or rTreq<=0.0 or rTemp<=-5.0 or rTemp>=60.0) else (rC*(1.0 if (rKb*rV/rQ*60.0)<1.0e-9 else ((1.0-math.exp(-(rKb*rV/rQ*60.0)))/(rKb*rV/rQ*60.0)))*(rV/rQ*60.0))",
    locs=[("rKt", "REAL", "衰减指数"), ("rDecay", "REAL", "平均浓度比"),
          ("rFactor", "REAL", "温度加严系数")],
)

# ================= c05 垃圾焚烧炉炉排热负荷 =================
c05 = F(
    [("rFeed", "REAL", "垃圾处理量 t/d"), ("rLhv", "REAL", "垃圾低位热值 kJ/kg"),
     ("rArea", "REAL", "炉排有效面积 m2"), ("rLimit", "REAL", "允许炉排热负荷 kW/m2"),
     ("rEta", "REAL", "锅炉热效率 0~1"), ("rDh", "REAL", "蒸汽焓差 kJ/kg")],
    [("rLoad", "REAL", "实际炉排热负荷 kW/m2"), ("rUtilPct", "REAL", "占允许值 %"),
     ("rSteam", "REAL", "产汽量 t/h"), OK],
    """    rLoad := 0.0;                               // 热负荷默认清零
    rUtilPct := 0.0;                            // 占比默认清零
    rSteam := 0.0;                              // 产汽量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rFeed <= 0.0) OR (rLhv <= 0.0) THEN     // 处理量与热值须为正
        RETURN;                                 // 燃料侧异常出口
    END_IF;
    IF (rArea <= 0.0) OR (rLimit <= 0.0) THEN   // 炉排面积与允许值须为正
        RETURN;                                 // 设备参数异常出口
    END_IF;
    IF (rEta <= 0.0) OR (rEta > 1.0) THEN       // 热效率须落在 (0,1]
        RETURN;                                 // 效率异常出口
    END_IF;
    IF rDh <= 0.0 THEN                          // 焓差须为正
        RETURN;                                 // 蒸汽参数异常出口
    END_IF;
    rQin := rFeed * 1000.0 * rLhv / 86400.0;    // 入炉热功率 kW（t/d→kg/s×kJ/kg）
    rLoad := rQin / rArea;                      // 炉排热负荷 kW/m2
    rUtilPct := rLoad / rLimit * 100.0;         // 占允许值百分比
    rSteam := rQin * rEta / rDh * 3.6;          // 产汽：kW×η/焓差 折 t/h
    bOk := TRUE;                                // 计算有效
    {F} := rLoad;                               // 返回主值：炉排热负荷
""",
    "0.0 if (rFeed<=0.0 or rLhv<=0.0 or rArea<=0.0 or rLimit<=0.0 or rEta<=0.0 or rEta>1.0 or rDh<=0.0) else ((rFeed*1000.0*rLhv/86400.0)/rArea)",
    locs=[("rQin", "REAL", "入炉热功率 kW")],
)

# ================= c06 散货堆场堆存容量 =================
c06 = F(
    [("rL", "REAL", "堆场长度 m"), ("rW", "REAL", "堆场宽度 m"), ("rH", "REAL", "堆高 m"),
     ("rRho", "REAL", "物料堆积密度 t/m3"), ("rAngle", "REAL", "安息角 °"),
     ("rUtil", "REAL", "场地利用系数 0~1"), ("rThrough", "REAL", "日吞吐量 t/d")],
    [("rVol", "REAL", "有效堆存体积 m3"), ("rTon", "REAL", "堆存重量 t"),
     ("rDays", "REAL", "可堆存天数 d"), OK],
    """    rVol := 0.0;                                // 体积默认清零
    rTon := 0.0;                                // 重量默认清零
    rDays := 0.0;                               // 天数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rL <= 0.0) OR (rW <= 0.0) OR (rH <= 0.0) THEN   // 堆场几何须为正
        RETURN;                                 // 几何异常出口
    END_IF;
    IF (rRho <= 0.0) OR (rThrough <= 0.0) THEN  // 密度与吞吐须为正
        RETURN;                                 // 物性与产能异常出口
    END_IF;
    IF (rUtil <= 0.0) OR (rUtil > 1.0) THEN     // 利用系数须落在 (0,1]
        RETURN;                                 // 系数异常出口
    END_IF;
    IF (rAngle <= 10.0) OR (rAngle >= 80.0) THEN    // 安息角须在可料堆区间
        RETURN;                                 // 角度异常出口
    END_IF;
    rTan := TAN(rAngle * 3.14159265 / 180.0);   // 安息角正切
    IF rTan <= 0.0 THEN                         // 正切非正属参数异常
        RETURN;                                 // 兜底出口
    END_IF;
    rHmax := rW / 2.0 * rTan;                   // 断面收成三角形时的极限堆高
    IF rH >= rHmax THEN                         // 堆高超过极限按三角形断面计
        rSec := rW * rHmax / 2.0;               // 三角形断面面积
        rHuse := rHmax;                         // 有效堆高
    ELSE
        rTopW := rW - 2.0 * rH / rTan;          // 梯形断面顶宽
        rSec := (rW + rTopW) / 2.0 * rH;        // 梯形断面面积
        rHuse := rH;                            // 有效堆高
    END_IF;
    rVol := rSec * rL * rUtil;                  // 有效堆存体积
    rTon := rVol * rRho;                        // 折堆存重量
    rDays := rTon / rThrough;                   // 按日吞吐折可堆存天数
    bOk := TRUE;                                // 计算有效
    {F} := rVol;                                // 返回主值：堆存体积
""",
    "0.0 if (rL<=0.0 or rW<=0.0 or rH<=0.0 or rRho<=0.0 or rThrough<=0.0 or rUtil<=0.0 or rUtil>1.0 or rAngle<=10.0 or rAngle>=80.0) else (((rW*(rW/2.0*math.tan(rAngle*3.14159265/180.0))/2.0) if rH>=(rW/2.0*math.tan(rAngle*3.14159265/180.0)) else ((rW+(rW-2.0*rH/math.tan(rAngle*3.14159265/180.0)))/2.0*rH))*rL*rUtil)",
    locs=[("rTan", "REAL", "安息角正切"), ("rHmax", "REAL", "极限堆高 m"),
          ("rHuse", "REAL", "有效堆高 m"), ("rTopW", "REAL", "梯形顶宽 m"),
          ("rSec", "REAL", "断面面积 m2")],
)

# ================= c07 橡胶硫化平坦期与保压时间 =================
c07 = F(
    [("rT", "REAL", "硫化温度 ℃"), ("rT0", "REAL", "参考温度 ℃"),
     ("rEa", "REAL", "硫化活化能 kJ/mol"), ("rT90ref", "REAL", "参考温度下 t90 min"),
     ("rThick", "REAL", "制品厚度 mm"), ("rDiff", "REAL", "厚度修正指数")],
    [("rK", "REAL", "等效硫化速率倍数"), ("rT90", "REAL", "该温度下 t90 min"),
     ("rPlateau", "REAL", "建议保压时间 min"), OK],
    """    rK := 0.0;                                  // 速率倍数默认清零
    rT90 := 0.0;                                // t90 默认清零
    rPlateau := 0.0;                            // 保压时间默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rT <= 0.0) OR (rT0 <= 0.0) THEN         // 两个温度须为摄氏正温（转 K 后有意义）
        RETURN;                                 // 温度异常出口
    END_IF;
    IF (rEa <= 0.0) OR (rT90ref <= 0.0) THEN    // 活化能与基准 t90 须为正
        RETURN;                                 // 配方参数异常出口
    END_IF;
    IF (rThick <= 0.0) OR (rDiff < 0.0) THEN    // 厚度须为正、指数非负
        RETURN;                                 // 几何参数异常出口
    END_IF;
    rTk := rT + 273.15;                         // 硫化温度折开尔文
    rT0k := rT0 + 273.15;                       // 参考温度折开尔文
    rExp := rEa * 1000.0 / 8.314 * (1.0 / rT0k - 1.0 / rTk);   // Arrhenius 指数（J 与 J/(mol·K) 统一）
    IF ABS(rExp) > 20.0 THEN                    // 指数过大将致 EXP 溢出
        RETURN;                                 // 温差异常出口
    END_IF;
    rK := EXP(rExp);                            // 等效速率倍数
    rT90 := rT90ref / rK * EXPT(rThick / 6.0, rDiff);   // 按速率与厚度（6 mm 为基准）修正
    rPlateau := rT90 * 1.15;                    // 保压留 15% 平坦期裕度
    bOk := TRUE;                                // 计算有效
    {F} := rT90;                                // 返回主值：t90
""",
    "0.0 if (rT<=0.0 or rT0<=0.0 or rEa<=0.0 or rT90ref<=0.0 or rThick<=0.0 or rDiff<0.0 or abs(rEa*1000.0/8.314*(1.0/(rT0+273.15)-1.0/(rT+273.15)))>20.0) else (rT90ref/math.exp(rEa*1000.0/8.314*(1.0/(rT0+273.15)-1.0/(rT+273.15)))*(rThick/6.0)**rDiff)",
    locs=[("rTk", "REAL", "硫化温度 K"), ("rT0k", "REAL", "参考温度 K"),
          ("rExp", "REAL", "Arrhenius 指数")],
)

# ================= c08 注塑锁模力校核 =================
c08 = F(
    [("rArea", "REAL", "制品投影面积 cm2"), ("rCav", "DINT", "模腔数"),
     ("rP", "REAL", "型腔平均压力 MPa"), ("rSafe", "REAL", "安全系数 ≥1"),
     ("rMachine", "REAL", "机台额定锁模力 kN")],
    [("rNeed", "REAL", "所需锁模力 kN"), ("rUtilPct", "REAL", "机台锁模力利用率 %"),
     ("bFit", "BOOL", "机台是否满足"), OK],
    """    rNeed := 0.0;                               // 所需锁模力默认清零
    rUtilPct := 0.0;                            // 利用率默认清零
    bFit := FALSE;                              // 适配标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rArea <= 0.0) OR (rCav < 1) THEN        // 投影面积与模腔数须为正
        RETURN;                                 // 模具参数异常出口
    END_IF;
    IF rP <= 0.0 THEN                           // 型腔压力须为正
        RETURN;                                 // 工艺参数异常出口
    END_IF;
    IF rSafe < 1.0 THEN                         // 安全系数不得小于 1
        RETURN;                                 // 系数异常出口
    END_IF;
    IF rMachine <= 0.0 THEN                     // 机台额定值须为正
        RETURN;                                 // 设备参数异常出口
    END_IF;
    rNc := DINT_TO_REAL(rCav);                   // 模腔数转实数
    rNeed := rP * rArea * rNc * 0.1 * rSafe;    // 1 MPa×1 cm2＝0.1 kN，再乘腔数与安全系数
    rUtilPct := rNeed / rMachine * 100.0;       // 机台利用率
    bFit := rNeed <= rMachine;                  // 不超过额定即适配
    bOk := TRUE;                                // 计算有效
    {F} := rNeed;                               // 返回主值：所需锁模力
""",
    "0.0 if (rArea<=0.0 or rCav<1 or rP<=0.0 or rSafe<1.0 or rMachine<=0.0) else (rP*rArea*float(rCav)*0.1*rSafe)",
    locs=[("rNc", "REAL", "模腔数实数")],
)

# ================= c09 纸机干燥部蒸发与汽耗 =================
c09 = F(
    [("rProd", "REAL", "绝干产量 t/d"), ("rIn", "REAL", "进干燥部干度 %"),
     ("rOut", "REAL", "出干燥部干度 %"), ("rSpec", "REAL", "单位蒸发汽耗 kg汽/kg水")],
    [("rEvap", "REAL", "蒸发水量 kg/h"), ("rSteam", "REAL", "蒸汽耗量 t/h"),
     ("rSpecT", "REAL", "吨纸汽耗 t汽/t纸"), OK],
    """    rEvap := 0.0;                               // 蒸发量默认清零
    rSteam := 0.0;                              // 汽耗默认清零
    rSpecT := 0.0;                              // 吨纸汽耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rProd <= 0.0 THEN                        // 产量须为正
        RETURN;                                 // 产能异常出口
    END_IF;
    IF (rIn <= 0.0) OR (rIn >= 100.0) THEN      // 入口干度须在 (0,100)
        RETURN;                                 // 干度异常出口
    END_IF;
    IF (rOut <= 0.0) OR (rOut > 100.0) THEN     // 出口干度须在 (0,100]
        RETURN;                                 // 干度异常出口
    END_IF;
    IF rOut <= rIn THEN                         // 出口必须比入口更干
        RETURN;                                 // 干燥关系不成立出口
    END_IF;
    IF rSpec <= 0.0 THEN                        // 单位蒸发汽耗须为正
        RETURN;                                 // 汽耗参数异常出口
    END_IF;
    rF := rProd * 1000.0 / 24.0;                // 绝干纤维流量 kg/h
    rEvap := rF * (100.0 / rIn - 100.0 / rOut); // 蒸发水＝纤维量×(1/干度差项)
    rSteam := rEvap * rSpec / 1000.0;           // 蒸汽耗量折 t/h
    rSpecT := rSteam / (rProd / 24.0);          // 吨纸汽耗 t/t
    bOk := TRUE;                                // 计算有效
    {F} := rEvap;                               // 返回主值：蒸发水量
""",
    "0.0 if (rProd<=0.0 or rIn<=0.0 or rIn>=100.0 or rOut<=0.0 or rOut>100.0 or rOut<=rIn or rSpec<=0.0) else ((rProd*1000.0/24.0)*(100.0/rIn-100.0/rOut))",
    locs=[("rF", "REAL", "绝干纤维流量 kg/h")],
)

# ================= c10 回转窑煤粉与替代燃料喂料 =================
c10 = F(
    [("rClk", "REAL", "熟料产量 t/h"), ("rHeat", "REAL", "单位热耗 kJ/kg熟料"),
     ("rLhv", "REAL", "煤粉低位热值 kJ/kg"), ("rSec", "REAL", "替代燃料热替代率 %"),
     ("rLhvAlt", "REAL", "替代燃料低位热值 kJ/kg")],
    [("rCoal", "REAL", "煤粉喂料 t/h"), ("rAlt", "REAL", "替代燃料喂料 t/h"),
     ("rQin", "REAL", "窑总热入力 kW"), OK],
    """    rCoal := 0.0;                               // 煤粉量默认清零
    rAlt := 0.0;                                // 替代燃料默认清零
    rQin := 0.0;                                // 热入力默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rClk <= 0.0) OR (rHeat <= 0.0) THEN     // 产量与热耗须为正
        RETURN;                                 // 产能异常出口
    END_IF;
    IF rLhv <= 0.0 THEN                         // 煤热值须为正
        RETURN;                                 // 燃料参数异常出口
    END_IF;
    IF (rSec < 0.0) OR (rSec >= 100.0) THEN     // 替代率须在 [0,100)
        RETURN;                                 // 替代率异常出口
    END_IF;
    IF (rSec > 0.0) AND (rLhvAlt <= 0.0) THEN   // 有替代燃料则其热值须为正
        RETURN;                                 // 替代燃料参数异常出口
    END_IF;
    rQin := rClk * 1000.0 * rHeat / 3600.0;     // 总热入力 kW
    rCoalKj := rQin * 3600.0 * (1.0 - rSec / 100.0);   // 煤承担的热量 kJ/h
    rAltKj := rQin * 3600.0 * (rSec / 100.0);   // 替代燃料承担的热量 kJ/h
    rCoal := rCoalKj / rLhv / 1000.0;           // 煤粉喂料 t/h
    IF rSec > 0.0 THEN                          // 有替代率才折算替代量
        rAlt := rAltKj / rLhvAlt / 1000.0;      // 替代燃料喂料 t/h
    END_IF;
    bOk := TRUE;                                // 计算有效
    {F} := rCoal;                               // 返回主值：煤粉喂料
""",
    "0.0 if (rClk<=0.0 or rHeat<=0.0 or rLhv<=0.0 or rSec<0.0 or rSec>=100.0 or (rSec>0.0 and rLhvAlt<=0.0)) else ((rClk*1000.0*rHeat/3600.0)*3600.0*(1.0-rSec/100.0)/rLhv/1000.0)",
    locs=[("rCoalKj", "REAL", "煤承担热量 kJ/h"), ("rAltKj", "REAL", "替代燃料热量 kJ/h")],
)

# ================= c11 筒仓锥顶料位与存量 =================
c11 = F(
    [("rH", "REAL", "料仓直筒总高 m"), ("rLvl", "REAL", "料位高度 m"),
     ("rD", "REAL", "仓内径 m"), ("rRho", "REAL", "堆积密度 t/m3"),
     ("rAngle", "REAL", "物料安息角 °")],
    [("rVol", "REAL", "存料体积 m3"), ("rTon", "REAL", "存量 t"),
     ("rFillPct", "REAL", "装满率 %"), OK],
    """    rVol := 0.0;                                // 体积默认清零
    rTon := 0.0;                                // 存量默认清零
    rFillPct := 0.0;                            // 装满率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rH <= 0.0) OR (rD <= 0.0) THEN          // 仓体几何须为正
        RETURN;                                 // 几何异常出口
    END_IF;
    IF (rLvl <= 0.0) OR (rLvl > rH) THEN        // 料位须在 (0,仓高]
        RETURN;                                 // 料位异常出口
    END_IF;
    IF rRho <= 0.0 THEN                         // 堆积密度须为正
        RETURN;                                 // 物性异常出口
    END_IF;
    IF (rAngle <= 10.0) OR (rAngle >= 80.0) THEN    // 安息角须在可成锥区间
        RETURN;                                 // 角度异常出口
    END_IF;
    rR := rD / 2.0;                             // 仓半径
    rTan := TAN(rAngle * 3.14159265 / 180.0);   // 安息角正切
    IF rTan <= 0.0 THEN                         // 正切非正属参数异常
        RETURN;                                 // 兜底出口
    END_IF;
    rHcone := rR * rTan;                        // 满锥高度
    rBase := 3.14159265 * rR * rR;              // 圆截面积
    IF rLvl <= rHcone THEN                      // 料面未及满锥，按纯锥体计
        rRl := rLvl / rTan;                     // 料面半径
        rVol := 3.14159265 * rRl * rRl * rLvl / 3.0;   // 锥体体积
    ELSE
        rVol := rBase * rHcone / 3.0 + rBase * (rLvl - rHcone);   // 锥体+柱体
    END_IF;
    rTon := rVol * rRho;                        // 折存量
    rFillPct := rLvl / rH * 100.0;              // 装满率按料位比
    bOk := TRUE;                                // 计算有效
    {F} := rVol;                                // 返回主值：存料体积
""",
    "0.0 if (rH<=0.0 or rD<=0.0 or rLvl<=0.0 or rLvl>rH or rRho<=0.0 or rAngle<=10.0 or rAngle>=80.0) else ((3.14159265*(rLvl/math.tan(rAngle*3.14159265/180.0))*(rLvl/math.tan(rAngle*3.14159265/180.0))*rLvl/3.0) if rLvl<=(rD/2.0*math.tan(rAngle*3.14159265/180.0)) else (3.14159265*(rD/2.0)*(rD/2.0)*(rD/2.0*math.tan(rAngle*3.14159265/180.0))/3.0+3.14159265*(rD/2.0)*(rD/2.0)*(rLvl-rD/2.0*math.tan(rAngle*3.14159265/180.0))))",
    locs=[("rR", "REAL", "仓半径 m"), ("rTan", "REAL", "安息角正切"),
          ("rHcone", "REAL", "满锥高度 m"), ("rBase", "REAL", "圆截面积 m2"),
          ("rRl", "REAL", "料面半径 m")],
)

# ================= c12 真空制盐汽耗与卤耗 =================
c12 = F(
    [("rBrine", "REAL", "卤水进料 m3/h"), ("rRho", "REAL", "卤水密度 t/m3"),
     ("rC", "REAL", "卤水 NaCl 质量分数 %"), ("rSalt", "REAL", "盐产量 t/h"),
     ("rSteam", "REAL", "蒸汽耗量 t/h")],
    [("rYield", "REAL", "吨盐卤耗 m3/t"), ("rSteamSpec", "REAL", "吨盐汽耗 t/t"),
     ("rEvap", "REAL", "蒸发水量 t/h"), OK],
    """    rYield := 0.0;                              // 卤耗默认清零
    rSteamSpec := 0.0;                          // 汽耗默认清零
    rEvap := 0.0;                               // 蒸发量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rBrine <= 0.0) OR (rRho <= 0.0) THEN    // 卤量与密度须为正
        RETURN;                                 // 进料异常出口
    END_IF;
    IF (rC <= 0.0) OR (rC >= 100.0) THEN        // 卤水浓度须在 (0,100)
        RETURN;                                 // 浓度异常出口
    END_IF;
    IF rSalt <= 0.0 THEN                        // 盐产量须为正
        RETURN;                                 // 产量异常出口
    END_IF;
    IF rSteam < 0.0 THEN                        // 汽耗不可为负
        RETURN;                                 // 能耗异常出口
    END_IF;
    rYield := rBrine / rSalt;                   // 吨盐卤耗 m3/t
    rSteamSpec := rSteam / rSalt;               // 吨盐汽耗 t/t
    rEvap := rBrine * rRho * (1.0 - rC / 100.0);   // 蒸发水量≈卤水质量×(1−盐分)，忽略结晶水与母液回流
    bOk := TRUE;                                // 计算有效
    {F} := rYield;                              // 返回主值：吨盐卤耗
""",
    "0.0 if (rBrine<=0.0 or rRho<=0.0 or rC<=0.0 or rC>=100.0 or rSalt<=0.0 or rSteam<0.0) else (rBrine/rSalt)",
)

# ================= c13 烟丝烘丝蒸发量与热效率 =================
c13 = F(
    [("rFeed", "REAL", "进料流量 kg/h"), ("rWin", "REAL", "入口含水率 %"),
     ("rWout", "REAL", "出口含水率 %"), ("rSteam", "REAL", "蒸汽耗量 kg/h"),
     ("rLatent", "REAL", "水汽化潜热 kJ/kg"), ("rHs", "REAL", "蒸汽焓 kJ/kg")],
    [("rEvap", "REAL", "蒸发水量 kg/h"), ("rHeatKw", "REAL", "汽化需热 kW"),
     ("rEffPct", "REAL", "潜热利用率 %"), OK],
    """    rEvap := 0.0;                               // 蒸发量默认清零
    rHeatKw := 0.0;                             // 需热默认清零
    rEffPct := 0.0;                             // 效率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rFeed <= 0.0 THEN                        // 进料须为正
        RETURN;                                 // 流量异常出口
    END_IF;
    IF (rWin <= 0.0) OR (rWin >= 100.0) THEN    // 入口含水率须在 (0,100)
        RETURN;                                 // 水分异常出口
    END_IF;
    IF (rWout <= 0.0) OR (rWout >= 100.0) THEN  // 出口含水率须在 (0,100)
        RETURN;                                 // 水分异常出口
    END_IF;
    IF rWout >= rWin THEN                       // 出口必须比入口更干
        RETURN;                                 // 干燥关系不成立出口
    END_IF;
    IF (rSteam <= 0.0) OR (rLatent <= 0.0) OR (rHs <= 0.0) THEN   // 蒸汽与热物性须为正
        RETURN;                                 // 热工参数异常出口
    END_IF;
    rDry := rFeed * (1.0 - rWin / 100.0);       // 绝干物料流量 kg/h
    rOutTot := rDry / (1.0 - rWout / 100.0);    // 出料总流量 kg/h
    rEvap := rFeed - rOutTot;                   // 蒸发水＝进出料量差
    rHeatKw := rEvap * rLatent / 3600.0;        // 汽化需热 kW
    rSteamKw := rSteam * rHs / 3600.0;          // 供入热量 kW
    IF rSteamKw <= 0.0 THEN                     // 供热量非正无法求效率
        RETURN;                                 // 除零保护出口
    END_IF;
    rEffPct := rHeatKw / rSteamKw * 100.0;      // 潜热利用率（含散热与加热空气损失）
    bOk := TRUE;                                // 计算有效
    {F} := rEvap;                               // 返回主值：蒸发水量
""",
    "0.0 if (rFeed<=0.0 or rWin<=0.0 or rWin>=100.0 or rWout<=0.0 or rWout>=100.0 or rWout>=rWin or rSteam<=0.0 or rLatent<=0.0 or rHs<=0.0) else (rFeed-rFeed*(1.0-rWin/100.0)/(1.0-rWout/100.0))",
    locs=[("rDry", "REAL", "绝干物料 kg/h"), ("rOutTot", "REAL", "出料总量 kg/h"),
          ("rSteamKw", "REAL", "供入热量 kW")],
)

# ================= c14 染色上染率与浴比 =================
c14 = F(
    [("rBath", "REAL", "染液体积 L"), ("rC0", "REAL", "初始染料浓度 g/L"),
     ("rC1", "REAL", "残液染料浓度 g/L"), ("rFiber", "REAL", "纤维质量 kg")],
    [("rExh", "REAL", "上染率 %"), ("rOwf", "REAL", "实际上染 % owf"),
     ("rBathRatio", "REAL", "浴比 L/kg"), OK],
    """    rExh := 0.0;                                // 上染率默认清零
    rOwf := 0.0;                                // 实际 owf 默认清零
    rBathRatio := 0.0;                          // 浴比默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rBath <= 0.0 THEN                        // 染液体积须为正
        RETURN;                                 // 浴量异常出口
    END_IF;
    IF rC0 <= 0.0 THEN                          // 初始浓度须为正
        RETURN;                                 // 浓度异常出口
    END_IF;
    IF (rC1 < 0.0) OR (rC1 >= rC0) THEN         // 残液浓度须在 [0,初始)
        RETURN;                                 // 浓度异常出口
    END_IF;
    IF rFiber <= 0.0 THEN                       // 纤维质量须为正
        RETURN;                                 // 被染物异常出口
    END_IF;
    rAds := rBath * (rC0 - rC1);                // 纤维吸附染料量 g
    rExh := (rC0 - rC1) / rC0 * 100.0;          // 上染率＝浓度降幅/初始浓度
    rOwf := rAds / (rFiber * 1000.0) * 100.0;   // owf＝吸附量/纤维质量（g/100 g）
    rBathRatio := rBath / rFiber;               // 浴比 L/kg
    bOk := TRUE;                                // 计算有效
    {F} := rExh;                                // 返回主值：上染率
""",
    "0.0 if (rBath<=0.0 or rC0<=0.0 or rC1<0.0 or rC1>=rC0 or rFiber<=0.0) else ((rC0-rC1)/rC0*100.0)",
    locs=[("rAds", "REAL", "吸附染料量 g")],
)

# ================= d01 增益调度分段插值 =================
d01 = F(
    [("rX", "REAL", "调度变量当前值"), ("rX0", "REAL", "低断点"), ("rX1", "REAL", "高断点"),
     ("rG0", "REAL", "低断点增益"), ("rG1", "REAL", "高断点增益")],
    [("rG", "REAL", "插值后增益"), ("rW", "REAL", "上段权重 0~1"),
     ("bOut", "BOOL", "调度变量是否越出断点区间"), OK],
    """    rG := 0.0;                                  // 增益默认清零
    rW := 0.0;                                  // 权重默认清零
    bOut := FALSE;                              // 越界标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rX1 <= rX0 THEN                          // 断点必须递增
        RETURN;                                 // 断点异常出口
    END_IF;
    IF rX <= rX0 THEN                           // 低于低断点
        rW := 0.0;                              // 权重取下限
        rG := rG0;                              // 增益取低断点值
        bOut := rX < rX0;                       // 严格小于才算越界
        bOk := TRUE;                            // 计算有效
        {F} := rG;                              // 返回低断点增益
        RETURN;                                 // 提前出口
    END_IF;
    IF rX >= rX1 THEN                           // 高于高断点
        rW := 1.0;                              // 权重取上限
        rG := rG1;                              // 增益取高断点值
        bOut := rX > rX1;                       // 严格大于才算越界
        bOk := TRUE;                            // 计算有效
        {F} := rG;                              // 返回高断点增益
        RETURN;                                 // 提前出口
    END_IF;
    rW := (rX - rX0) / (rX1 - rX0);             // 区间内线性权重
    rG := rG0 + (rG1 - rG0) * rW;               // 两点线性插值
    bOk := TRUE;                                // 计算有效
    {F} := rG;                                  // 返回主值：插值增益
""",
    "0.0 if rX1<=rX0 else (rG0 if rX<=rX0 else (rG1 if rX>=rX1 else rG0+(rG1-rG0)*((rX-rX0)/(rX1-rX0))))",
)

# ================= d02 微分项噪声放大与滤波 =================
d02 = F(
    [("rKd", "REAL", "微分增益 s"), ("rTf", "REAL", "微分滤波时间 s"),
     ("rTs", "REAL", "采样周期 s"), ("rNoise", "REAL", "测量噪声峰峰值（过程量）"),
     ("rKp", "REAL", "比例增益"), ("rSpan", "REAL", "输出量程（输出单位）")],
    [("rAlpha", "REAL", "一阶滤波系数 0~1"), ("rGainNoise", "REAL", "噪声放大倍数"),
     ("rDnoise", "REAL", "微分项噪声峰峰值（输出单位）"), ("bWarn", "BOOL", "噪声占比是否超 5%"), OK],
    """    rAlpha := 0.0;                              // 滤波系数默认清零
    rGainNoise := 0.0;                          // 放大倍数默认清零
    rDnoise := 0.0;                             // 噪声幅值默认清零
    bWarn := FALSE;                             // 告警标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rKd <= 0.0) OR (rTs <= 0.0) THEN        // 微分增益与采样周期须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF rTf < 0.0 THEN                           // 滤波时间不可为负
        RETURN;                                 // 参数异常出口
    END_IF;
    IF (rKp <= 0.0) OR (rSpan <= 0.0) THEN      // 增益与量程须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF rNoise < 0.0 THEN                        // 噪声幅值不可为负
        RETURN;                                 // 测量参数异常出口
    END_IF;
    rAlpha := rTf / (rTf + rTs);                // 一阶滤波系数（Tf=0 时退化为不滤波）
    rGainNoise := rKd / rTs * (1.0 - rAlpha) * SQRT(2.0);   // 单周期差分×滤波残留×白噪声√2
    rDnoise := rGainNoise * rNoise * rKp;       // 折到输出单位的噪声峰峰值
    bWarn := rDnoise / rSpan * 100.0 > 5.0;     // 超量程 5% 判微分噪声过大
    bOk := TRUE;                                // 计算有效
    {F} := rDnoise;                             // 返回主值：微分噪声峰峰值
""",
    "0.0 if (rKd<=0.0 or rTs<=0.0 or rTf<0.0 or rKp<=0.0 or rSpan<=0.0 or rNoise<0.0) else ((rKd/rTs*(1.0-rTf/(rTf+rTs))*math.sqrt(2.0))*rNoise*rKp)",
)

# ================= d03 报文队列积压排空时间 =================
d03 = F(
    [("rArr", "REAL", "报文到达率 帧/s"), ("rSvc", "REAL", "处理服务率 帧/s"),
     ("rBacklog", "REAL", "当前积压 帧"), ("rCap", "REAL", "队列容量 帧"),
     ("rWin", "REAL", "观测窗口 s")],
    [("rDrain", "REAL", "积压排空时间 s（不可排空为 0）"), ("rUtilPct", "REAL", "服务利用率 %"),
     ("iPeak", "DINT", "窗口末积压 帧"), ("bOverflow", "BOOL", "是否会溢出"), OK],
    """    rDrain := 0.0;                              // 排空时间默认清零
    rUtilPct := 0.0;                            // 利用率默认清零
    iPeak := 0;                                 // 峰值积压默认清零
    bOverflow := FALSE;                         // 溢出标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rArr < 0.0) OR (rSvc <= 0.0) THEN       // 到达率非负、服务率须为正
        RETURN;                                 // 速率异常出口
    END_IF;
    IF (rBacklog < 0.0) OR (rCap <= 0.0) THEN   // 积压非负、容量须为正
        RETURN;                                 // 队列参数异常出口
    END_IF;
    IF rWin < 0.0 THEN                          // 窗口时长不可为负
        RETURN;                                 // 时段异常出口
    END_IF;
    rGap := rSvc - rArr;                        // 净服务能力 帧/s
    rUtilPct := rArr / rSvc * 100.0;            // 服务利用率
    IF rGap > 0.0 THEN                          // 服务率高于到达率才可排空
        rDrain := rBacklog / rGap;              // 线性排空时间
        iPeak := 0;                             // 可排空则窗口末无积压
    ELSE
        rDrain := 0.0;                          // 不可排空：以 0 表示
        iPeak := 0;                             // 先清零
        rPeakR := rBacklog - rGap * rWin;       // 窗口末积压（rGap≤0 时为增长）
        IF rPeakR > rCap THEN                   // 超容量即溢出
            bOverflow := TRUE;                  // 置溢出标志
        END_IF;
        IF rPeakR > 0.0 THEN                    // 积压为正才折算整帧
            iPeak := REAL_TO_INT(rPeakR);       // 取整为帧数
        END_IF;
    END_IF;
    bOk := TRUE;                                // 计算有效
    {F} := rDrain;                              // 返回主值：排空时间
""",
    "0.0 if (rArr<0.0 or rSvc<=0.0 or rBacklog<0.0 or rCap<=0.0 or rWin<0.0) else ((rBacklog/(rSvc-rArr)) if rSvc>rArr else 0.0)",
    locs=[("rGap", "REAL", "净服务能力 帧/s"), ("rPeakR", "REAL", "窗口末积压实数")],
)

# ================= d04 采样率与混叠折叠频率 =================
d04 = F(
    [("rFs", "REAL", "采样频率 Hz"), ("rFin", "REAL", "信号频率 Hz"),
     ("rRes", "DINT", "ADC 位数 bit"), ("rVfs", "REAL", "满量程电压 V")],
    [("rFold", "REAL", "折叠后表观频率 Hz"), ("rNh", "REAL", "奈奎斯特频率 Hz"),
     ("rSnr", "REAL", "理论信噪比 dB"), ("bAlias", "BOOL", "是否发生混叠"), OK],
    """    rFold := 0.0;                               // 折叠频率默认清零
    rNh := 0.0;                                 // 奈奎斯特频率默认清零
    rSnr := 0.0;                                // 信噪比默认清零
    bAlias := FALSE;                            // 混叠标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rFs <= 0.0 THEN                          // 采样率须为正
        RETURN;                                 // 采样参数异常出口
    END_IF;
    IF rFin < 0.0 THEN                          // 信号频率不可为负
        RETURN;                                 // 信号参数异常出口
    END_IF;
    IF (rRes < 1) OR (rRes > 32) THEN           // 位数须在 1~32
        RETURN;                                 // ADC 参数异常出口
    END_IF;
    IF rVfs <= 0.0 THEN                         // 满量程须为正
        RETURN;                                 // 量程异常出口
    END_IF;
    IF rFin > 1000.0 * rFs THEN                 // 频率比过大判为参数错（防循环过久）
        RETURN;                                 // 超限出口
    END_IF;
    rNh := rFs / 2.0;                           // 奈奎斯特频率
    rF := rFin;                                 // 复制信号频率用于折叠
    WHILE rF >= rFs DO                          // 超采样率需逐周期折回
        rF := rF - rFs;                         // 减去一个采样率
    END_WHILE;
    IF rF > rNh THEN                            // 超出奈奎斯特频率则镜像
        rF := rFs - rF;                         // 镜像到 [0,Fs/2]
    END_IF;
    rFold := rF;                                // 折叠后表观频率
    rNres := DINT_TO_REAL(rRes);                 // 位数转实数
    rSnr := 6.02 * rNres + 1.76;                // 理想量化信噪比
    bAlias := rFin > rNh;                       // 原信号高于奈奎斯特即已混叠
    bOk := TRUE;                                // 计算有效
    {F} := rFold;                               // 返回主值：折叠频率
""",
    "0.0 if (rFs<=0.0 or rFin<0.0 or rRes<1 or rRes>32 or rVfs<=0.0 or rFin>1000.0*rFs) else (((rFin-rFs*int(rFin/rFs)) if (rFin-rFs*int(rFin/rFs))<=(rFs/2.0) else (rFs-(rFin-rFs*int(rFin/rFs)))) if rFin>=rFs else (rFin if rFin<=(rFs/2.0) else (rFs-rFin)))",
    locs=[("rF", "REAL", "折叠过程量 Hz"), ("rNres", "REAL", "位数实数")],
)

# ================= d05 传感器卡死检测 =================
d05 = F(
    [("rPrev", "REAL", "上周期测量值"), ("rNow", "REAL", "本周期测量值"),
     ("iCount", "DINT", "连续不变计数"), ("iLimit", "DINT", "判死阈值次数"),
     ("rStep", "REAL", "最小可分辨变化")],
    [("iCnt", "DINT", "更新后连续不变计数"), ("rDelta", "REAL", "本周期变化量"),
     ("rStuckPct", "REAL", "占阈值 %"), ("bStuck", "BOOL", "是否判为卡死"), OK],
    """    iCnt := 0;                                  // 计数默认清零
    rDelta := 0.0;                              // 变化量默认清零
    rStuckPct := 0.0;                           // 占比默认清零
    bStuck := FALSE;                            // 卡死标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF iLimit < 1 THEN                          // 判死阈值至少 1 次
        RETURN;                                 // 阈值异常出口
    END_IF;
    IF iCount < 0 THEN                          // 历史计数不可为负
        RETURN;                                 // 计数异常出口
    END_IF;
    IF rStep <= 0.0 THEN                        // 最小可分辨变化须为正
        RETURN;                                 // 分辨率异常出口
    END_IF;
    rDelta := ABS(rNow - rPrev);                // 本周期变化量
    IF rDelta < rStep THEN                      // 变化小于可分辨门限视为未动
        iCnt := iCount + 1;                     // 不变计数累加
    ELSE
        iCnt := 0;                              // 有实质变化即清零
    END_IF;
    rStuckPct := DINT_TO_REAL(iCnt) / DINT_TO_REAL(iLimit) * 100.0;   // 占阈值百分比
    bStuck := iCnt >= iLimit;                   // 达到阈值判卡死
    bOk := TRUE;                                // 计算有效
    {F} := iCnt;                                // 返回主值：更新后计数
""",
    "0 if (iLimit<1 or iCount<0 or rStep<=0.0) else ((iCount+1) if abs(rNow-rPrev)<rStep else 0)",
    ret="DINT",
)

# ================= d06 安全链总响应时间 =================
d06 = F(
    [("rDetect", "REAL", "检测元件响应 ms"), ("rLogic", "REAL", "逻辑处理含扫描 ms"),
     ("rActuator", "REAL", "执行元件动作 ms"), ("rProcess", "REAL", "工艺允许总时间 ms"),
     ("rMarginPct", "REAL", "要求裕度 %")],
    [("rTotal", "REAL", "安全链总响应 ms"), ("rAllow", "REAL", "允许上限 ms"),
     ("rUtilPct", "REAL", "占允许上限 %"), ("bPass", "BOOL", "是否满足"), OK],
    """    rTotal := 0.0;                              // 总响应默认清零
    rAllow := 0.0;                              // 允许上限默认清零
    rUtilPct := 0.0;                            // 占比默认清零
    bPass := FALSE;                             // 满足标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rDetect < 0.0) OR (rLogic < 0.0) OR (rActuator < 0.0) THEN   // 三段延时不可为负
        RETURN;                                 // 环节参数异常出口
    END_IF;
    IF rProcess <= 0.0 THEN                     // 工艺允许时间须为正
        RETURN;                                 // 工艺参数异常出口
    END_IF;
    IF (rMarginPct < 0.0) OR (rMarginPct >= 50.0) THEN   // 裕度须在 [0,50)
        RETURN;                                 // 裕度异常出口
    END_IF;
    rTotal := rDetect + rLogic + rActuator;     // 串联环节延时求和
    rAllow := rProcess * (1.0 - rMarginPct / 100.0);   // 扣除裕度后的允许上限
    IF rAllow <= 0.0 THEN                       // 上限非正无法比较
        RETURN;                                 // 除零保护出口
    END_IF;
    rUtilPct := rTotal / rAllow * 100.0;        // 占允许上限百分比
    bPass := rTotal <= rAllow;                  // 不超上限即满足
    bOk := TRUE;                                // 计算有效
    {F} := rTotal;                              // 返回主值：总响应
""",
    "0.0 if (rDetect<0.0 or rLogic<0.0 or rActuator<0.0 or rProcess<=0.0 or rMarginPct<0.0 or rMarginPct>=50.0) else (rDetect+rLogic+rActuator)",
)

FAMS_LOCAL = dict(c01=c01, c02=c02, c03=c03, c04=c04, c05=c05, c06=c06, c07=c07,
                  c08=c08, c09=c09, c10=c10, c11=c11, c12=c12, c13=c13, c14=c14,
                  d01=d01, d02=d02, d03=d03, d04=d04, d05=d05, d06=d06)
FM.FAMS.update(FAMS_LOCAL)
