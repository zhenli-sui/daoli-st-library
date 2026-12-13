# -*- coding: utf-8 -*-
"""R192 C 段：虚拟场景 14 件（origin=scenario-synth）。
域全部取自 _r191_probe 的 0 命中域：减粘裂化 / 酮苯溶剂脱蜡 / 糠醛精制 /
天然气液化 / BOG 再冷凝 / 赖氨酸发酵 / 硫酸法钛白酸解 / 破碎筛分 /
页岩砖隧道窑 / 卫生纸干燥 / 重介洗煤 / 木薯燃料乙醇 / 葡萄糖结晶 / 植物油浸出。
ST 体与 py 闭式同构；验收向量由 _r180_lib.emit 的 py 侧独立回代，禁手写。
"""
import sys

sys.path.insert(0, r"C:\Library\_tools")
import _r183_fam as FM

# ---- c01 减粘裂化炉：转化率与等效反应温度
FM.FAMS["c01"] = dict(
    ins=[('rFeed', 'REAL', '进料量 t/h'), ('rResid', 'REAL', '未转化渣油 t/h'),
         ('rTf', 'REAL', '炉出口温度 ℃'), ('rTau', 'REAL', '反应停留时间 s')],
    outs=[('rConv', 'REAL', '减粘转化率 %'), ('rCet', 'REAL', '等效反应温度 ℃'),
          ('rLight', 'REAL', '轻组分收率 %'), ('bOk', 'BOOL', '数据是否有效')],
    locs=[('rK', 'REAL', '表观速率常数 1/s'), ('rLnka', 'REAL', 'ln(k/A) 无量纲')],
    body="""
    rConv := 0.0;                                // 转化率清零
    rCet := 0.0;                                 // 等效温度清零
    rLight := 0.0;                               // 轻组分收率清零
    bOk := FALSE;                                // 默认数据无效
    IF rFeed <= 0.0 THEN                         // 进料量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rResid < 0.0 THEN                         // 渣油量为负
        RETURN;                                  // 参数非法
    END_IF;
    IF rResid > rFeed THEN                       // 渣油大于进料
        RETURN;                                  // 物料不平衡
    END_IF;
    IF rTau <= 0.0 THEN                          // 停留时间非正
        RETURN;                                  // 无法反解温度
    END_IF;
    rConv := (rFeed - rResid) / rFeed * 100.0;   // 转化率=已转化/进料
    IF rConv >= 100.0 THEN                       // 全部转化
        RETURN;                                  // 动力学报数无意义
    END_IF;
    rK := -LN(1.0 - rConv / 100.0) / rTau;       // 一级动力学反解速率常数
    IF rK <= 0.0 THEN                            // 速率常数非正
        RETURN;                                  // 不取对数
    END_IF;
    rLnka := LN(rK / 1.0E13);                    // ln(k/A)，A 取 1E13 1/s
    IF rLnka >= 0.0 THEN                         // 对数非负
        RETURN;                                  // 工况不可能
    END_IF;
    rCet := 250000.0 / (8.314 * (-rLnka)) - 273.15;  // 活化能 250 kJ/mol 反解等效温度
    rLight := rConv * 0.18;                      // 轻组分按转化率的 18 % 经验估
    bOk := TRUE;                                 // 计算有效
    {F} := rConv;                                // 返回转化率
""",
    py="0.0 if (rFeed<=0.0 or rResid<0.0 or rResid>rFeed or rTau<=0.0) else (rFeed-rResid)/rFeed*100.0",
    ret="REAL",
)

# ---- c02 酮苯溶剂脱蜡：蜡收率与过滤通量
FM.FAMS["c02"] = dict(
    ins=[('rFeed', 'REAL', '原料油量 t/h'), ('rWax', 'REAL', '蜡产量 t/h'),
         ('rOilInWax', 'REAL', '蜡含油率 %'), ('rSolvent', 'REAL', '溶剂量 t/h'),
         ('rArea', 'REAL', '过滤面积 m2')],
    outs=[('rYield', 'REAL', '蜡收率 %'), ('rFlux', 'REAL', '过滤通量 kg/m2h'),
          ('rOilLoss', 'REAL', '油损率 %'), ('bOk', 'BOOL', '数据是否有效')],
    locs=[],
    body="""
    rYield := 0.0;                               // 蜡收率清零
    rFlux := 0.0;                                // 通量清零
    rOilLoss := 0.0;                             // 油损清零
    bOk := FALSE;                                // 默认数据无效
    IF rFeed <= 0.0 THEN                         // 原料量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rWax < 0.0 OR rWax >= rFeed THEN          // 蜡产量越界
        RETURN;                                  // 物料不平衡
    END_IF;
    IF rOilInWax < 0.0 OR rOilInWax >= 100.0 THEN // 蜡含油率越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rSolvent <= 0.0 OR rArea <= 0.0 THEN      // 溶剂或面积非正
        RETURN;                                  // 无法算通量
    END_IF;
    rYield := rWax / rFeed * 100.0;              // 蜡收率
    rFlux := (rFeed + rSolvent) * 1000.0 / rArea;  // 含溶剂浆液单位面积通量 kg/m2h
    rOilLoss := rWax * rOilInWax / 100.0 / rFeed * 100.0;  // 蜡中夹带油占比
    IF rFlux <= 3000.0 THEN                      // 通量在真空转鼓可行范围
        bOk := TRUE;                             // 有效
    END_IF;
    {F} := rYield;                               // 返回蜡收率
""",
    py="0.0 if (rFeed<=0.0 or rWax<0.0 or rWax>=rFeed or rOilInWax<0.0 or rOilInWax>=100.0 or rSolvent<=0.0 or rArea<=0.0) else rWax/rFeed*100.0",
    ret="REAL",
)

# ---- c03 糠醛精制：精制油收率与溶剂比
FM.FAMS["c03"] = dict(
    ins=[('rFeed', 'REAL', '原料油 t/h'), ('rProd', 'REAL', '精制油 t/h'),
         ('rSolvent', 'REAL', '糠醛循环量 t/h'), ('rSolvLoss', 'REAL', '糠醛损耗 kg/h')],
    outs=[('rYield', 'REAL', '精制油收率 %'), ('rSor', 'REAL', '溶剂比 t/t'),
          ('rRec', 'REAL', '溶剂回收率 %'), ('bOk', 'BOOL', '数据是否有效')],
    locs=[],
    body="""
    rYield := 0.0;                               // 收率清零
    rSor := 0.0;                                 // 溶剂比清零
    rRec := 0.0;                                 // 回收率清零
    bOk := FALSE;                                // 默认数据无效
    IF rFeed <= 0.0 THEN                         // 原料量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rProd <= 0.0 OR rProd >= rFeed THEN       // 精制油量越界
        RETURN;                                  // 物料不平衡
    END_IF;
    IF rSolvent <= 0.0 THEN                      // 溶剂量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rSolvLoss < 0.0 THEN                      // 损耗为负
        RETURN;                                  // 参数非法
    END_IF;
    rYield := rProd / rFeed * 100.0;             // 精制油收率
    rSor := rSolvent / rFeed;                    // 溶剂比（质量）
    rRec := (rSolvent * 1000.0 - rSolvLoss) / (rSolvent * 1000.0) * 100.0;  // 溶剂回收率
    IF rYield >= 70.0 THEN                       // 收率高于工程下限
        bOk := TRUE;                             // 有效
    END_IF;
    {F} := rYield;                               // 返回精制油收率
""",
    py="0.0 if (rFeed<=0.0 or rProd<=0.0 or rProd>=rFeed or rSolvent<=0.0 or rSolvLoss<0.0) else rProd/rFeed*100.0",
    ret="REAL",
)

# ---- c04 天然气液化：比功耗
FM.FAMS["c04"] = dict(
    ins=[('rG', 'REAL', '进气量 Nm3/h'), ('rP', 'REAL', '压缩与冷剂功耗 kW'),
         ('rRho', 'REAL', '原料气密度 kg/Nm3')],
    outs=[('rMass', 'REAL', '处理质量流量 t/h'), ('rSpec', 'REAL', '液化比功耗 kWh/t'),
          ('bOk', 'BOOL', '比功耗是否在合理带')],
    locs=[],
    body="""
    rMass := 0.0;                                // 质量流量清零
    rSpec := 0.0;                                // 比功耗清零
    bOk := FALSE;                                // 默认不在带内
    IF rG <= 0.0 THEN                            // 气量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rRho <= 0.0 THEN                          // 密度非正
        RETURN;                                  // 无法折质量
    END_IF;
    IF rP <= 0.0 THEN                            // 功耗非正
        RETURN;                                  // 参数非法
    END_IF;
    rMass := rG * rRho / 1000.0;                 // Nm3/h×kg/Nm3 → t/h
    rSpec := rP / rMass;                         // 单位质量液化功耗 kWh/t
    IF (rSpec >= 200.0) AND (rSpec <= 800.0) THEN // 工程合理带
        bOk := TRUE;                             // 在设计带内
    END_IF;
    {F} := rSpec;                                // 返回比功耗
""",
    py="0.0 if (rG<=0.0 or rRho<=0.0 or rP<=0.0) else rP/(rG*rRho/1000.0)",
    ret="REAL",
)

# ---- c05 BOG 再冷凝器：过冷 LNG 用量与回流比
FM.FAMS["c05"] = dict(
    ins=[('rBog', 'REAL', '蒸发气量 kg/h'), ('rHv', 'REAL', '汽化潜热 kJ/kg'),
         ('rCpL', 'REAL', '液甲烷比热 kJ/kgK'), ('rDtsub', 'REAL', 'LNG 过冷度 K')],
    outs=[('rLng', 'REAL', '过冷 LNG 用量 kg/h'), ('rRatio', 'REAL', '回流比 kg/kg'),
          ('bOk', 'BOOL', '回流比是否可行')],
    locs=[],
    body="""
    rLng := 0.0;                                 // LNG 用量清零
    rRatio := 0.0;                               // 回流比清零
    bOk := FALSE;                                // 默认不可行
    IF rBog <= 0.0 THEN                          // 蒸发气量非正
        RETURN;                                  // 无负荷直接返回
    END_IF;
    IF rHv <= 0.0 THEN                           // 潜热非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rCpL <= 0.0 OR rDtsub <= 0.0 THEN         // 比热或过冷度非正
        RETURN;                                  // 冷量不可得
    END_IF;
    rLng := rBog * rHv / (rCpL * rDtsub);        // 冷量平衡：BOG 潜热由过冷显热承担
    rRatio := rLng / rBog;                       // 回流比
    IF (rRatio >= 3.0) AND (rRatio <= 20.0) THEN // 工程可行带
        bOk := TRUE;                             // 可行
    END_IF;
    {F} := rLng;                                 // 返回 LNG 用量
""",
    py="0.0 if (rBog<=0.0 or rHv<=0.0 or rCpL<=0.0 or rDtsub<=0.0) else rBog*rHv/(rCpL*rDtsub)",
    ret="REAL",
)

# ---- c06 赖氨酸发酵：产酸总量与糖酸转化率
FM.FAMS["c06"] = dict(
    ins=[('rV', 'REAL', '发酵液体积 m3'), ('rC', 'REAL', '赖氨酸浓度 g/L'),
         ('rSugar', 'REAL', '耗糖量 t'), ('rT', 'REAL', '发酵周期 h')],
    outs=[('rAcid', 'REAL', '产酸总量 t'), ('rYield', 'REAL', '糖酸转化率 %'),
          ('rRate', 'REAL', '产酸速率 g/Lh'), ('bOk', 'BOOL', '数据是否有效')],
    locs=[],
    body="""
    rAcid := 0.0;                                // 产酸量清零
    rYield := 0.0;                               // 转化率清零
    rRate := 0.0;                                // 产酸速率清零
    bOk := FALSE;                                // 默认数据无效
    IF rV <= 0.0 THEN                            // 体积非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rC <= 0.0 THEN                            // 浓度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rSugar <= 0.0 THEN                        // 耗糖非正
        RETURN;                                  // 无法算转化率
    END_IF;
    IF rT <= 0.0 THEN                            // 周期非正
        RETURN;                                  // 无法算速率
    END_IF;
    rAcid := rV * rC / 1000.0;                   // m3×g/L → t
    rYield := rAcid / rSugar * 100.0;            // 糖酸转化率
    rRate := rC / rT;                            // 单位体积小时产酸
    IF (rYield >= 30.0) AND (rYield <= 75.0) THEN // 工程合理带
        bOk := TRUE;                             // 有效
    END_IF;
    {F} := rAcid;                                // 返回产酸总量
""",
    py="0.0 if (rV<=0.0 or rC<=0.0 or rSugar<=0.0 or rT<=0.0) else rV*rC/1000.0",
    ret="REAL",
)

# ---- c07 硫酸法钛白酸解：酸矿比与钛收率
FM.FAMS["c07"] = dict(
    ins=[('rOre', 'REAL', '钛精矿量 t'), ('rTiO2', 'REAL', '矿中 TiO2 品位 %'),
         ('rAcid', 'REAL', '折 100 % 硫酸量 t'), ('rPig', 'REAL', '钛白产量 t')],
    outs=[('rAcidRatio', 'REAL', '酸矿比 t/t'), ('rTheo', 'REAL', '理论 TiO2 量 t'),
          ('rYield', 'REAL', '钛收率 %'), ('bOk', 'BOOL', '数据是否有效')],
    locs=[],
    body="""
    rAcidRatio := 0.0;                           // 酸矿比清零
    rTheo := 0.0;                                // 理论量清零
    rYield := 0.0;                               // 收率清零
    bOk := FALSE;                                // 默认数据无效
    IF rOre <= 0.0 THEN                          // 矿量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rTiO2 <= 0.0 OR rTiO2 >= 100.0 THEN       // 品位越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rAcid <= 0.0 THEN                         // 酸量非正
        RETURN;                                  // 无法算酸矿比
    END_IF;
    IF rPig < 0.0 THEN                           // 产量为负
        RETURN;                                  // 参数非法
    END_IF;
    rAcidRatio := rAcid / rOre;                  // 酸矿比
    rTheo := rOre * rTiO2 / 100.0;               // 理论 TiO2 量
    rYield := rPig / rTheo * 100.0;              // 钛收率
    IF (rAcidRatio >= 1.2) AND (rAcidRatio <= 2.2) THEN  // 酸解配比合理带
        bOk := TRUE;                             // 有效
    END_IF;
    {F} := rAcidRatio;                           // 返回酸矿比
""",
    py="0.0 if (rOre<=0.0 or rTiO2<=0.0 or rTiO2>=100.0 or rAcid<=0.0 or rPig<0.0) else rAcid/rOre",
    ret="REAL",
)

# ---- c08 破碎筛分：筛分效率与筛面负荷
FM.FAMS["c08"] = dict(
    ins=[('rF', 'REAL', '入筛量 t/h'), ('rD', 'REAL', '筛下量 t/h'),
         ('rFine', 'REAL', '入料中小于筛孔含量 %'), ('rArea', 'REAL', '筛面面积 m2')],
    outs=[('rEff', 'REAL', '筛分效率 %'), ('rLoad', 'REAL', '筛面负荷 t/m2h'),
          ('rOver', 'REAL', '筛上循环负荷 %'), ('bOk', 'BOOL', '数据是否有效')],
    locs=[],
    body="""
    rEff := 0.0;                                 // 效率清零
    rLoad := 0.0;                                // 负荷清零
    rOver := 0.0;                                // 循环负荷清零
    bOk := FALSE;                                // 默认数据无效
    IF rF <= 0.0 THEN                            // 入筛量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rFine <= 0.0 OR rFine >= 100.0 THEN       // 细粒含量越界
        RETURN;                                  // 无法算效率
    END_IF;
    IF rD < 0.0 OR rD > rF THEN                  // 筛下量越界
        RETURN;                                  // 物料不平衡
    END_IF;
    IF rArea <= 0.0 THEN                         // 面积非正
        RETURN;                                  // 无法算负荷
    END_IF;
    rEff := rD / (rF * rFine / 100.0) * 100.0;   // 实际筛下/入料细粒
    rLoad := rF / rArea;                         // 单位筛面处理量
    rOver := (rF - rD) / rF * 100.0;             // 筛上占比（循环负荷）
    IF rEff <= 100.0 THEN                        // 不出现超效率
        bOk := TRUE;                             // 有效
    END_IF;
    {F} := rEff;                                 // 返回筛分效率
""",
    py="0.0 if (rF<=0.0 or rFine<=0.0 or rFine>=100.0 or rD<0.0 or rD>rF or rArea<=0.0) else rD/(rF*rFine/100.0)*100.0",
    ret="REAL",
)

# ---- c09 页岩砖隧道窑：单位热耗
FM.FAMS["c09"] = dict(
    ins=[('rQ', 'REAL', '燃气量 m3/h'), ('rLHV', 'REAL', '燃气低位热值 kJ/m3'),
         ('rP', 'REAL', '产量 块/h'), ('rW', 'REAL', '单块质量 kg')],
    outs=[('rOut', 'REAL', '小时产量 t/h'), ('rUnit', 'REAL', '单位热耗 kJ/kg'),
          ('bOk', 'BOOL', '热耗是否在合理带')],
    locs=[],
    body="""
    rOut := 0.0;                                 // 产量清零
    rUnit := 0.0;                                // 热耗清零
    bOk := FALSE;                                // 默认不在带内
    IF rQ <= 0.0 THEN                            // 燃气量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rLHV <= 0.0 THEN                          // 热值非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rP <= 0.0 OR rW <= 0.0 THEN               // 产量或块重非正
        RETURN;                                  // 无法折算单耗
    END_IF;
    rOut := rP * rW / 1000.0;                    // 块/h×kg/块 → t/h
    rUnit := rQ * rLHV / (rP * rW);              // kJ/h ÷ kg/h → kJ/kg
    IF (rUnit >= 800.0) AND (rUnit <= 4000.0) THEN  // 隧道窑合理带
        bOk := TRUE;                             // 在带内
    END_IF;
    {F} := rUnit;                                // 返回单位热耗
""",
    py="0.0 if (rQ<=0.0 or rLHV<=0.0 or rP<=0.0 or rW<=0.0) else rQ*rLHV/(rP*rW)",
    ret="REAL",
)

# ---- c10 卫生纸机：蒸发水量与干燥汽耗
FM.FAMS["c10"] = dict(
    ins=[('rP', 'REAL', '成品产量 t/d'), ('rCons', 'REAL', '进烘缸干度 %'),
         ('rFinal', 'REAL', '成品干度 %'), ('rSteamRatio', 'REAL', '汽水比 kg汽/kg水')],
    outs=[('rDry', 'REAL', '绝干纤维量 t/d'), ('rEvap', 'REAL', '蒸发水量 t/d'),
          ('rSteam', 'REAL', '干燥蒸汽耗 t/d'), ('bOk', 'BOOL', '数据是否有效')],
    locs=[],
    body="""
    rDry := 0.0;                                 // 绝干量清零
    rEvap := 0.0;                                // 蒸发量清零
    rSteam := 0.0;                               // 汽耗清零
    bOk := FALSE;                                // 默认数据无效
    IF rP <= 0.0 THEN                            // 产量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rCons <= 0.0 OR rCons >= 100.0 THEN       // 进缸干度越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rFinal <= rCons OR rFinal > 100.0 THEN    // 成品干度不合理
        RETURN;                                  // 无脱水过程
    END_IF;
    IF rSteamRatio <= 0.0 THEN                   // 汽水比非正
        RETURN;                                  // 参数非法
    END_IF;
    rDry := rP * rFinal / 100.0;                 // 绝干纤维
    rEvap := rDry / (rCons / 100.0) - rP;        // 进浆量减成品量
    rSteam := rEvap * rSteamRatio;               // 汽耗
    IF (rSteam / rP >= 0.8) AND (rSteam / rP <= 2.5) THEN  // 吨纸汽耗合理带
        bOk := TRUE;                             // 有效
    END_IF;
    {F} := rEvap;                                // 返回蒸发水量
""",
    py="0.0 if (rP<=0.0 or rCons<=0.0 or rCons>=100.0 or rFinal<=rCons or rFinal>100.0 or rSteamRatio<=0.0) else rP*rFinal/100.0/(rCons/100.0)-rP",
    ret="REAL",
)

# ---- c11 重介洗煤：可能偏差与介耗
FM.FAMS["c11"] = dict(
    ins=[('rFeed', 'REAL', '入洗量 t/h'), ('rClean', 'REAL', '精煤量 t/h'),
         ('rRho1', 'REAL', '轻产物分选密度 kg/m3'), ('rRho2', 'REAL', '重产物分选密度 kg/m3'),
         ('rMag', 'REAL', '磁铁粉耗量 kg/h')],
    outs=[('rEp', 'REAL', '可能偏差 kg/m3'), ('rYield', 'REAL', '精煤产率 %'),
          ('rMagPer', 'REAL', '介耗 kg/t'), ('bOk', 'BOOL', '数据是否有效')],
    locs=[],
    body="""
    rEp := 0.0;                                  // 可能偏差清零
    rYield := 0.0;                               // 产率清零
    rMagPer := 0.0;                              // 介耗清零
    bOk := FALSE;                                // 默认数据无效
    IF rFeed <= 0.0 THEN                         // 入洗量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rClean < 0.0 OR rClean > rFeed THEN       // 精煤量越界
        RETURN;                                  // 物料不平衡
    END_IF;
    IF rRho2 <= rRho1 THEN                       // 分选密度关系反
        RETURN;                                  // 无法算 Ep
    END_IF;
    IF rMag < 0.0 THEN                           // 介耗为负
        RETURN;                                  // 参数非法
    END_IF;
    rEp := (rRho2 - rRho1) / 2.0;                // 分配曲线 δ50±Ep 定义
    rYield := rClean / rFeed * 100.0;            // 精煤产率
    rMagPer := rMag / rFeed;                     // 吨煤介耗
    IF rEp <= 0.06 * rRho1 THEN                  // Ep 小于分选密度的 6 %
        bOk := TRUE;                             // 分选精度合格
    END_IF;
    {F} := rEp;                                  // 返回可能偏差
""",
    py="0.0 if (rFeed<=0.0 or rClean<0.0 or rClean>rFeed or rRho2<=rRho1 or rMag<0.0) else (rRho2-rRho1)/2.0",
    ret="REAL",
)

# ---- c12 木薯燃料乙醇：理论乙醇量与实际收率
FM.FAMS["c12"] = dict(
    ins=[('rStarch', 'REAL', '淀粉投料 t'), ('rConv', 'REAL', '糖化转化率 %'),
         ('rFer', 'REAL', '发酵效率 %'), ('rEth', 'REAL', '无水乙醇产量 t')],
    outs=[('rTheo', 'REAL', '理论乙醇量 t'), ('rYield', 'REAL', '实际收率 %'),
          ('bOk', 'BOOL', '收率是否在合理带')],
    locs=[],
    body="""
    rTheo := 0.0;                                // 理论量清零
    rYield := 0.0;                               // 收率清零
    bOk := FALSE;                                // 默认不在带内
    IF rStarch <= 0.0 THEN                       // 淀粉量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rConv <= 0.0 OR rConv > 100.0 THEN        // 转化率越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rFer <= 0.0 OR rFer > 100.0 THEN          // 发酵效率越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rEth < 0.0 THEN                           // 产量为负
        RETURN;                                  // 参数非法
    END_IF;
    rTheo := rStarch * 0.568 * rConv / 100.0 * rFer / 100.0;  // 淀粉理论产醇 56.8 %
    rYield := rEth / rTheo * 100.0;              // 实际/理论
    IF (rYield >= 80.0) AND (rYield <= 100.0) THEN  // 收率合理带
        bOk := TRUE;                             // 在带内
    END_IF;
    {F} := rYield;                               // 返回实际收率
""",
    py="0.0 if (rStarch<=0.0 or rConv<=0.0 or rConv>100.0 or rFer<=0.0 or rFer>100.0 or rEth<0.0) else rEth/(rStarch*0.568*rConv/100.0*rFer/100.0)*100.0",
    ret="REAL",
)

# ---- c13 葡萄糖结晶：结晶糖产量与收率
FM.FAMS["c13"] = dict(
    ins=[('rMs', 'REAL', '糖浆干物量 t'), ('rP', 'REAL', '糖浆纯度 %'),
         ('rPc', 'REAL', '结晶糖纯度 %'), ('rPm', 'REAL', '母液纯度 %')],
    outs=[('rCryst', 'REAL', '结晶糖产量 t'), ('rYield', 'REAL', '结晶收率 %'),
          ('rMother', 'REAL', '母液量 t'), ('bOk', 'BOOL', '数据是否有效')],
    locs=[],
    body="""
    rCryst := 0.0;                               // 结晶量清零
    rYield := 0.0;                               // 收率清零
    rMother := 0.0;                              // 母液量清零
    bOk := FALSE;                                // 默认数据无效
    IF rMs <= 0.0 THEN                           // 干物量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rPc <= rPm THEN                           // 结晶纯度不高于母液
        RETURN;                                  // 无法结晶
    END_IF;
    IF rP <= rPm OR rP >= rPc THEN               // 糖浆纯度不在区间
        RETURN;                                  // 参数非法
    END_IF;
    rCryst := rMs * (rP - rPm) / (rPc - rPm);    // 纯度物料衡算
    rMother := rMs - rCryst;                     // 母液量
    rYield := rCryst / rMs * 100.0;              // 结晶收率（对干物）
    IF rMother > 0.0 THEN                        // 母液为正
        bOk := TRUE;                             // 有效
    END_IF;
    {F} := rCryst;                               // 返回结晶糖产量
""",
    py="0.0 if (rMs<=0.0 or rPc<=rPm or rP<=rPm or rP>=rPc) else rMs*(rP-rPm)/(rPc-rPm)",
    ret="REAL",
)

# ---- c14 植物油浸出：粕产量与溶剂单耗
FM.FAMS["c14"] = dict(
    ins=[('rFlake', 'REAL', '入浸料坯 t/h'), ('rOil', 'REAL', '料坯含油率 %'),
         ('rMealOil', 'REAL', '粕残油率 %'), ('rSolvent', 'REAL', '新鲜溶剂量 kg/h')],
    outs=[('rMeal', 'REAL', '粕产量 t/h'), ('rOilOut', 'REAL', '抽出毛油 t/h'),
          ('rSolvPer', 'REAL', '溶剂单耗 kg/t'), ('bOk', 'BOOL', '数据是否有效')],
    locs=[],
    body="""
    rMeal := 0.0;                                // 粕产量清零
    rOilOut := 0.0;                              // 毛油量清零
    rSolvPer := 0.0;                             // 溶剂单耗清零
    bOk := FALSE;                                // 默认数据无效
    IF rFlake <= 0.0 THEN                        // 料坯量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rOil <= 0.0 OR rOil >= 100.0 THEN         // 含油率越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rMealOil < 0.0 OR rMealOil >= 100.0 THEN  // 残油率越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rSolvent < 0.0 THEN                       // 溶剂量为负
        RETURN;                                  // 参数非法
    END_IF;
    rMeal := rFlake * (1.0 - rOil / 100.0) / (1.0 - rMealOil / 100.0);  // 粕含残油的衡算
    rOilOut := rFlake - rMeal;                   // 抽出毛油
    rSolvPer := rSolvent / rFlake;               // 吨料溶剂单耗
    IF rSolvPer <= 3.0 THEN                      // 单耗在工程带内
        bOk := TRUE;                             // 有效
    END_IF;
    {F} := rMeal;                                // 返回粕产量
""",
    py="0.0 if (rFlake<=0.0 or rOil<=0.0 or rOil>=100.0 or rMealOil<0.0 or rMealOil>=100.0 or rSolvent<0.0) else rFlake*(1.0-rOil/100.0)/(1.0-rMealOil/100.0)",
    ret="REAL",
)

ITEMS = [
    ("c01", "FC_DL_VisbreakerConversionCalc", "DL_Process", "FUNCTION",
     "减粘裂化炉转化率与等效反应温度：由进料与未转化渣油求转化率，再按一级动力学 k=−ln(1−x)/τ "
     "与活化能 250 kJ/mol、频率因子 1E13 1/s 反解等效反应温度，用于炉出口温度与停留时间的在线对标。",
     ["炼油", "减粘裂化", "转化率", "等效温度", "visbreaking", "arrhenius"],
     dict(rFeed=100.0, rResid=72.0, rTf=495.0, rTau=1800.0)),
    ("c02", "FC_DL_KetoneDewaxingWaxYieldCalc", "DL_Process", "FUNCTION",
     "酮苯溶剂脱蜡蜡收率与过滤通量：蜡收率取蜡产量/原料量，过滤通量按（原料+溶剂）折 kg/m2h，"
     "并按蜡含油率折算夹带油损，用于真空转鼓过滤机进料预热与溶剂比联调。",
     ["炼油", "溶剂脱蜡", "酮苯", "蜡收率", "dewaxing", "filtration"],
     dict(rFeed=25.0, rWax=3.5, rOilInWax=8.0, rSolvent=60.0, rArea=80.0)),
    ("c03", "FC_DL_FurfuralRefiningYieldCalc", "DL_Process", "FUNCTION",
     "糠醛精制精制油收率与溶剂比：收率取精制油/原料油，溶剂比为糠醛循环量与原料量之比，"
     "并按糠醛损耗折算溶剂回收率，用于抽出液蒸发塔与溶剂干燥塔的热负荷分配。",
     ["炼油", "糠醛精制", "溶剂比", "回收率", "furfural", "refining"],
     dict(rFeed=80.0, rProd=72.0, rSolvent=160.0, rSolvLoss=120.0)),
    ("c04", "FC_DL_LngLiquefactionSpecificPowerCalc", "DL_Process", "FUNCTION",
     "天然气液化装置比功耗：进气量按密度折质量流量，与压缩及冷剂循环功耗相除得 kWh/t，"
     "并给出 200~800 kWh/t 的工程合理带判据，用于混合冷剂压缩机负荷与单位能耗考核。",
     ["化工", "天然气液化", "比功耗", "lng", "liquefaction", "compressor"],
     dict(rG=100000.0, rP=35000.0, rRho=0.72)),
    ("c05", "FC_DL_BogReliquefierLngFlowCalc", "DL_Process", "FUNCTION",
     "LNG 接收站 BOG 再冷凝器过冷 LNG 用量：按 BOG 汽化潜热与过冷 LNG 显热做冷量平衡，"
     "得所需过冷 LNG 流量与回流比，回流比超出 3~20 区间即判再冷凝器冷量不足。",
     ["化工", "蒸发气", "再冷凝", "回流比", "bog", "reliquefaction"],
     dict(rBog=3000.0, rHv=510.0, rCpL=3.5, rDtsub=10.0)),
    ("c06", "FC_DL_LysineFermentAcidYieldCalc", "DL_Process", "FUNCTION",
     "赖氨酸发酵产酸量与糖酸转化率：产酸量按发酵液体积×赖氨酸浓度折算，"
     "与耗糖量相比得糖酸转化率，并按周期给单位体积产酸速率，用于补糖流加与放罐判据。",
     ["发酵", "赖氨酸", "糖酸比", "比生产率", "lysine", "ferment"],
     dict(rV=200.0, rC=150.0, rSugar=60.0, rT=60.0)),
    ("c07", "FC_DL_SulfateTio2DigestionYieldCalc", "DL_Process", "FUNCTION",
     "硫酸法钛白酸解酸矿比与钛收率：酸矿比取折百硫酸量与钛精矿量之比，理论 TiO2 按矿品位折算，"
     "实际钛白产量与理论量之比即钛收率，用于酸解配酸与水解晶种加入量联锁。",
     ["化工", "酸解", "硫酸法", "酸矿比", "titanium", "hydrolysis"],
     dict(rOre=100.0, rTiO2=46.0, rAcid=160.0, rPig=41.0)),
    ("c08", "FC_DL_CrushingScreeningEfficiencyCalc", "DL_Process", "FUNCTION",
     "破碎筛分回路筛分效率与筛面负荷：筛分效率取实际筛下量与入料中小于筛孔量之比，"
     "筛面负荷按入筛量除以筛面面积，筛上占比作循环负荷，效率超 100 % 判取样或计量有误。",
     ["矿山", "筛分", "破碎", "筛面负荷", "screening", "crushing"],
     dict(rF=100.0, rD=36.0, rFine=40.0, rArea=20.0)),
    ("c09", "FC_DL_ShaleBrickTunnelKilnHeatCalc", "DL_Process", "FUNCTION",
     "页岩砖隧道窑单位热耗：按燃气量×低位热值求小时供热量，除以产量×单块质量得 kJ/kg 制品，"
     "落在 800~4000 kJ/kg 带外即判窑炉热效率异常或计量失准。",
     ["窑", "隧道窑", "页岩砖", "单位热耗", "tunnel kiln", "brick"],
     dict(rQ=800.0, rLHV=35000.0, rP=6000.0, rW=2.5)),
    ("c10", "FC_DL_TissuePaperDryingSteamCalc", "DL_Process", "FUNCTION",
     "卫生纸机干燥部蒸发水量与蒸汽耗：按成品干度求绝干纤维量，由进缸干度反推进浆量得蒸发水量，"
     "乘汽水比得干燥蒸汽耗并折吨纸汽耗，用于扬克烘缸汽压与热回收系统调节。",
     ["造纸", "卫生纸", "干燥", "汽水比", "tissue", "yankee"],
     dict(rP=100.0, rCons=45.0, rFinal=94.0, rSteamRatio=1.35)),
    ("c11", "FC_DL_DenseMediumCoalEpCalc", "DL_Process", "FUNCTION",
     "重介选煤可能偏差与介质消耗：可能偏差按轻/重产物分选密度差的一半（δ50±Ep 定义）计算，"
     "精煤产率与吨煤磁铁粉耗同时给出，Ep 超过分选密度 6 % 即判旋流器或介质系统失稳。",
     ["矿山", "重介", "洗煤", "可能偏差", "dense medium", "coal"],
     dict(rFeed=300.0, rClean=195.0, rRho1=1450.0, rRho2=1530.0, rMag=750.0)),
    ("c12", "FC_DL_CassavaEthanolConversionCalc", "DL_Process", "FUNCTION",
     "木薯燃料乙醇理论产醇与实际收率：按淀粉理论产醇 56.8 %（1.111×0.511）乘糖化转化率与发酵效率，"
     "得理论乙醇量，与实际无水乙醇产量之比即收率，收率低于 80 % 判发酵或蒸馏损失偏大。",
     ["发酵", "燃料乙醇", "木薯", "糊化", "ethanol", "starch"],
     dict(rStarch=100.0, rConv=98.0, rFer=92.0, rEth=48.0)),
    ("c13", "FC_DL_GlucoseCrystallizationYieldCalc", "DL_Process", "FUNCTION",
     "葡萄糖结晶工序结晶糖产量与收率：按纯度物料衡算 Ms·P = C·Pc + (Ms−C)·Pm 解出结晶量，"
     "母液量为差量，收率对糖浆干物计，用于煮糖罐过饱和度与助晶时间设定。",
     ["食品", "葡萄糖", "煮糖", "母液纯度", "glucose", "crystal"],
     dict(rMs=100.0, rP=90.0, rPc=99.5, rPm=75.0)),
    ("c14", "FC_DL_OilseedExtractionMealResidualCalc", "DL_Process", "FUNCTION",
     "植物油浸出车间粕产量与溶剂单耗：按料坯含油率与粕残油率做固相衡算求粕量，"
     "料坯量减粕量即抽出毛油，新鲜溶剂量除以料坯量得吨料单耗，用于浸出器料位与溶剂回收塔调优。",
     ["食品", "浸出", "粕残油", "溶剂单耗", "oilseed", "extraction"],
     dict(rFlake=100.0, rOil=20.0, rMealOil=0.8, rSolvent=140.0)),
]
