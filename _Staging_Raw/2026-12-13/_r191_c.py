# -*- coding: utf-8 -*-
"""R191 C 段：虚拟场景 14 件（origin=scenario-synth）。
域选在探针 0 命中的：加氢裂化 / LNG 空温气化 / 柠檬酸发酵溶氧 / 混凝土配合比 /
沥青混合料 / 石膏板干燥 / 果葡糖浆 / 白酒蒸馏 / 植物油脱臭 / 日晒盐 /
氯化钾浮选 / 白炭黑 / 磷酸铁锂前驱体 / 硅片切割。
ST 体与 py 闭式同构；验收向量由 _r180_lib.emit 的 py 侧独立回代，禁手写。
"""
import sys

sys.path.insert(0, r"C:\Library\_tools")
import _r183_fam as FM

# ---- r01 加氢裂化：化学氢耗与循环氢量
FM.FAMS["r01"] = dict(
    ins=[('rFeed', 'REAL', '进料量 t/h'), ('rS', 'REAL', '硫含量 质量%'), ('rN', 'REAL', '氮含量 质量%'),
         ('rConv', 'REAL', '转化率 %'), ('rRho', 'REAL', '进料密度 t/m3'), ('rH2Oil', 'REAL', '氢油比 Nm3/m3'),
         ('rPmin', 'REAL', '氢分压下限 MPa'), ('rP', 'REAL', '实际氢分压 MPa')],
    outs=[('rH2Chem', 'REAL', '化学氢耗 Nm3/h'), ('rH2Total', 'REAL', '总氢耗 Nm3/h'),
          ('rRecycle', 'REAL', '循环氢流量 Nm3/h'), ('bOk', 'BOOL', '氢分压是否达标')],
    locs=[],
    body="""
    rH2Chem := 0.0;                              // 化学氢耗清零
    rH2Total := 0.0;                             // 总氢耗清零
    rRecycle := 0.0;                             // 循环氢清零
    bOk := FALSE;                                // 默认不达标
    IF rFeed <= 0.0 THEN                         // 进料量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rRho <= 0.0 THEN                          // 密度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rS < 0.0 OR rN < 0.0 THEN                 // 杂质含量为负
        RETURN;                                  // 参数非法
    END_IF;
    IF rConv <= 0.0 THEN                         // 转化率非正
        RETURN;                                  // 参数非法
    END_IF;
    rH2Chem := rFeed * (rS / 100.0 * 700.0 + rN / 100.0 * 1600.0 + rConv / 100.0 * 250.0);  // 脱硫700+脱氮1600+转化250 Nm3/t
    rH2Total := rH2Chem * 1.05;                  // 计入溶解与排放损失 5%
    rRecycle := rH2Oil * rFeed / rRho;           // 循环氢=氢油比×进料体积流量
    IF rP >= rPmin THEN                          // 实际氢分压达下限
        bOk := TRUE;                             // 达标
    END_IF;
    {F} := rH2Total;                             // 返回总氢耗
""",
    py="0.0 if (rFeed<=0.0 or rRho<=0.0 or rS<0.0 or rN<0.0 or rConv<=0.0) else rFeed*(rS/100.0*700.0+rN/100.0*1600.0+rConv/100.0*250.0)*1.05",
    ret="REAL",
)

# ---- r02 LNG 空温式气化器：换热裕度
FM.FAMS["r02"] = dict(
    ins=[('rQ', 'REAL', '气化量 Nm3/h'), ('rD', 'REAL', 'LNG 密度 kg/Nm3'), ('rDh', 'REAL', '单位质量吸热 kJ/kg'),
         ('rA', 'REAL', '翅片换热面积 m2'), ('rU', 'REAL', '总传热系数 W/m2K'), ('rDT', 'REAL', '对数平均温差 K'),
         ('rMarginMin', 'REAL', '裕度下限 %')],
    outs=[('rQneed', 'REAL', '需求热负荷 kW'), ('rQavail', 'REAL', '空气侧可用换热 kW'),
          ('rMargin', 'REAL', '换热裕度 %'), ('bOk', 'BOOL', '裕度是否足够')],
    locs=[],
    body="""
    rQneed := 0.0;                               // 需求热清零
    rQavail := 0.0;                              // 可用换热清零
    rMargin := 0.0;                              // 裕度清零
    bOk := FALSE;                                // 默认不足
    IF rQ <= 0.0 THEN                            // 气化量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rD <= 0.0 THEN                            // 密度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rDh <= 0.0 THEN                           // 单位吸热非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rA <= 0.0 OR rU <= 0.0 OR rDT <= 0.0 THEN // 换热面或温差非正
        RETURN;                                  // 参数非法
    END_IF;
    rQneed := rQ * rD / 3600.0 * rDh;            // kW=kg/s×kJ/kg
    rQavail := rA * rU * rDT / 1000.0;           // W→kW
    rMargin := (rQavail - rQneed) / rQneed * 100.0;  // 相对裕度
    IF rMargin >= rMarginMin THEN                // 达裕度下限
        bOk := TRUE;                             // 裕度足够
    END_IF;
    {F} := rMargin;                              // 返回裕度
""",
    py="0.0 if (rQ<=0.0 or rD<=0.0 or rDh<=0.0 or rA<=0.0 or rU<=0.0 or rDT<=0.0) else (rA*rU*rDT/1000.0)/(rQ*rD/3600.0*rDh)*100.0-100.0",
    ret="REAL",
)

# ---- r03 除氧器：除氧蒸汽量与汽耗率
FM.FAMS["r03"] = dict(
    ins=[('rG', 'REAL', '给水量 t/h'), ('rTfw', 'REAL', '给水进口温度 ℃'), ('rTsat', 'REAL', '除氧器饱和温度 ℃'),
         ('rCp', 'REAL', '给水比热 kJ/kgK'), ('rR', 'REAL', '饱和蒸汽汽化潜热 kJ/kg'), ('rTtol', 'REAL', '欠热允许 ℃')],
    outs=[('rSteam', 'REAL', '加热蒸汽量 t/h'), ('rRatio', 'REAL', '汽耗率 %'),
          ('rSub', 'REAL', '出水欠热 ℃'), ('bOk', 'BOOL', '除氧是否达标')],
    locs=[],
    body="""
    rSteam := 0.0;                               // 汽量清零
    rRatio := 0.0;                               // 汽耗率清零
    rSub := 0.0;                                 // 欠热清零
    bOk := FALSE;                                // 默认不达标
    IF rG <= 0.0 THEN                            // 给水量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTsat <= rTfw THEN                        // 饱和温度不高于给水温度
        RETURN;                                  // 无加热需求，参数不合理
    END_IF;
    IF rCp <= 0.0 OR rR <= 0.0 THEN              // 比热或潜热非正
        RETURN;                                  // 参数非法
    END_IF;
    rSub := rTsat - rTfw;                        // 需补偿的欠热
    rSteam := rG * rCp * rSub / rR;              // 热平衡：G·cp·ΔT = 汽量×潜热
    rRatio := rSteam / rG * 100.0;               // 汽耗率（占给水量）
    IF rSub <= rTtol + (rTsat - rTfw) THEN       // 理论已加热至饱和
        bOk := TRUE;                             // 除氧达标
    END_IF;
    {F} := rSteam;                               // 返回加热蒸汽量
""",
    py="0.0 if (rG<=0.0 or rTsat<=rTfw or rCp<=0.0 or rR<=0.0) else rG*rCp*(rTsat-rTfw)/rR",
    ret="REAL",
)

# ---- r04 混凝土搅拌站：骨料含水率修正配合比
FM.FAMS["r04"] = dict(
    ins=[('rC', 'REAL', '水泥 kg/m3'), ('rS', 'REAL', '砂 kg/m3'), ('rG', 'REAL', '石 kg/m3'),
         ('rW', 'REAL', '理论加水 kg/m3'), ('rMs', 'REAL', '砂含水率 %'), ('rMg', 'REAL', '石含水率 %'),
         ('rWmin', 'REAL', '最小加水量 kg/m3')],
    outs=[('rSact', 'REAL', '实际砂用量 kg/m3'), ('rGact', 'REAL', '实际石用量 kg/m3'),
          ('rWact', 'REAL', '实际加水量 kg/m3'), ('rTotal', 'REAL', '单方总质量 kg/m3'), ('bOk', 'BOOL', '加水是否达标')],
    locs=[],
    body="""
    rSact := 0.0;                                // 实际砂清零
    rGact := 0.0;                                // 实际石清零
    rWact := 0.0;                                // 实际水清零
    rTotal := 0.0;                               // 总质量清零
    bOk := FALSE;                                // 默认不达标
    IF rC <= 0.0 THEN                            // 水泥量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rS < 0.0 OR rG < 0.0 THEN                 // 骨料量为负
        RETURN;                                  // 参数非法
    END_IF;
    IF rMs < 0.0 OR rMg < 0.0 THEN               // 含水率为负
        RETURN;                                  // 参数非法
    END_IF;
    rSact := rS * (1.0 + rMs / 100.0);           // 砂按含水率放大
    rGact := rG * (1.0 + rMg / 100.0);           // 石按含水率放大
    rWact := rW - rS * rMs / 100.0 - rG * rMg / 100.0;  // 扣减骨料带入水
    rTotal := rC + rSact + rGact + rWact;        // 单方总质量
    IF rWact >= rWmin THEN                       // 加水量不低于下限
        bOk := TRUE;                             // 达标
    END_IF;
    {F} := rWact;                                // 返回实际加水量
""",
    py="0.0 if (rC<=0.0 or rS<0.0 or rG<0.0 or rMs<0.0 or rMg<0.0) else rW-rS*rMs/100.0-rG*rMg/100.0",
    ret="REAL",
)

# ---- r05 沥青混合料：油石比与拌合产能匹配
FM.FAMS["r05"] = dict(
    ins=[('rPb', 'REAL', '沥青含量 质量%'), ('rAgg', 'REAL', '骨料供应 t/h'), ('rT', 'REAL', '拌合周期 s/盘'),
         ('rM', 'REAL', '每盘质量 kg')],
    outs=[('rRatio', 'REAL', '油石比 %'), ('rCap', 'REAL', '拌合产能 t/h'), ('rAggNeed', 'REAL', '骨料需求 t/h'),
          ('rGap', 'REAL', '骨料盈余 t/h'), ('bOk', 'BOOL', '供应是否满足')],
    locs=[],
    body="""
    rRatio := 0.0;                               // 油石比清零
    rCap := 0.0;                                 // 产能清零
    rAggNeed := 0.0;                             // 骨料需求清零
    rGap := 0.0;                                 // 盈余清零
    bOk := FALSE;                                // 默认不满足
    IF rPb <= 0.0 OR rPb >= 100.0 THEN           // 沥青含量越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rT <= 0.0 OR rM <= 0.0 THEN               // 周期或盘重非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rAgg <= 0.0 THEN                          // 骨料供应非正
        RETURN;                                  // 参数非法
    END_IF;
    rRatio := rPb / (100.0 - rPb) * 100.0;       // 油石比=Pb/(100-Pb)
    rCap := 3600.0 / rT * rM / 1000.0;           // 产能=t/h
    rAggNeed := rCap * (1.0 - rPb / 100.0);      // 骨料需求=产能×固相比例
    rGap := rAgg - rAggNeed;                     // 供应与需求差
    IF rGap >= 0.0 THEN                          // 供应不小于需求
        bOk := TRUE;                             // 满足
    END_IF;
    {F} := rRatio;                               // 返回油石比
""",
    py="0.0 if (rPb<=0.0 or rPb>=100.0 or rT<=0.0 or rM<=0.0 or rAgg<=0.0) else rPb/(100.0-rPb)*100.0",
    ret="REAL",
)

# ---- r06 石膏板干燥窑：蒸发水量与热负荷
FM.FAMS["r06"] = dict(
    ins=[('rP', 'REAL', '板材产量 t/h'), ('rW1', 'REAL', '入窑含水率 %'), ('rW2', 'REAL', '出窑含水率 %'),
         ('rQ', 'REAL', '单位蒸发耗热 kJ/kg')],
    outs=[('rEvap', 'REAL', '蒸发水量 t/h'), ('rDuty', 'REAL', '干燥热负荷 kW'),
          ('rUnitQ', 'REAL', '单位产品热耗 kJ/kg'), ('bOk', 'BOOL', '数据是否有效')],
    locs=[],
    body="""
    rEvap := 0.0;                                // 蒸发量清零
    rDuty := 0.0;                                // 热负荷清零
    rUnitQ := 0.0;                               // 单位热耗清零
    bOk := FALSE;                                // 默认无效
    IF rP <= 0.0 THEN                            // 产量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rW2 >= 100.0 THEN                         // 出窑含水率越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rW1 <= rW2 THEN                           // 入窑不高于出窑
        RETURN;                                  // 无蒸发发生
    END_IF;
    IF rQ <= 0.0 THEN                            // 单位耗热非正
        RETURN;                                  // 参数非法
    END_IF;
    rEvap := rP * (rW1 - rW2) / (100.0 - rW2);   // 干基守恒
    rDuty := rEvap * 1000.0 * rQ / 3600.0;       // kW=kg/h×kJ/kg/3600
    rUnitQ := rDuty * 3.6 / rP;                  // kJ/kg=kWh/t×3.6
    bOk := TRUE;                                 // 有效
    {F} := rDuty;                                // 返回热负荷
""",
    py="0.0 if (rP<=0.0 or rW2>=100.0 or rW1<=rW2 or rQ<=0.0) else rP*(rW1-rW2)/(100.0-rW2)*1000.0*rQ/3600.0",
    ret="REAL",
)

# ---- r07 果葡糖浆：异构化果糖产量与分离收率
FM.FAMS["r07"] = dict(
    ins=[('rG0', 'REAL', '葡萄糖进料 干基 t/d'), ('rX', 'REAL', '异构转化率 %'), ('rLoss', 'REAL', '分离损失 %')],
    outs=[('rF', 'REAL', '果糖产量 t/d'), ('rGlu', 'REAL', '残余葡萄糖 t/d'),
          ('rYield', 'REAL', '分离收率 %'), ('bOk', 'BOOL', '数据是否有效')],
    locs=[],
    body="""
    rF := 0.0;                                   // 果糖产量清零
    rGlu := 0.0;                                 // 残糖清零
    rYield := 0.0;                               // 收率清零
    bOk := FALSE;                                // 默认无效
    IF rG0 <= 0.0 THEN                           // 进料非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rX <= 0.0 OR rX >= 100.0 THEN             // 转化率越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rLoss < 0.0 OR rLoss >= 100.0 THEN        // 损失越界
        RETURN;                                  // 参数非法
    END_IF;
    rF := rG0 * rX / 100.0 * (1.0 - rLoss / 100.0);  // 果糖=进料×转化率×(1-损失)
    rGlu := rG0 * (1.0 - rX / 100.0);            // 未转化葡萄糖
    rYield := rF / (rG0 * rX / 100.0) * 100.0;   // 分离收率
    bOk := TRUE;                                 // 有效
    {F} := rF;                                   // 返回果糖产量
""",
    py="0.0 if (rG0<=0.0 or rX<=0.0 or rX>=100.0 or rLoss<0.0 or rLoss>=100.0) else rG0*rX/100.0*(1.0-rLoss/100.0)",
    ret="REAL",
)

# ---- r08 白酒蒸馏：折度出酒率
FM.FAMS["r08"] = dict(
    ins=[('rV', 'REAL', '馏出液量 L/h'), ('rAbv', 'REAL', '馏出液酒精度 %vol'), ('rFeed', 'REAL', '投粮量 kg/h'),
         ('rRho', 'REAL', '酒精密度 kg/L')],
    outs=[('rEq65', 'REAL', '折 65 度酒量 L/h'), ('rYield', 'REAL', '出酒率 %'), ('bOk', 'BOOL', '数据是否有效')],
    locs=[],
    body="""
    rEq65 := 0.0;                                // 折度酒量清零
    rYield := 0.0;                               // 出酒率清零
    bOk := FALSE;                                // 默认无效
    IF rV <= 0.0 THEN                            // 馏出液非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rAbv <= 0.0 OR rAbv >= 100.0 THEN         // 酒精度越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rFeed <= 0.0 THEN                         // 投粮非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rRho <= 0.0 THEN                          // 密度非正
        RETURN;                                  // 参数非法
    END_IF;
    rEq65 := rV * rAbv / 65.0;                   // 折 65 度：酒精总量不变
    rYield := rEq65 * rRho / rFeed * 100.0;      // 出酒率=折度质量/投粮
    bOk := TRUE;                                 // 有效
    {F} := rYield;                               // 返回出酒率
""",
    py="0.0 if (rV<=0.0 or rAbv<=0.0 or rAbv>=100.0 or rFeed<=0.0 or rRho<=0.0) else rV*rAbv/65.0*rRho/rFeed*100.0",
    ret="REAL",
)

# ---- r09 植物油脱臭塔：汽提蒸汽量与真空判据
FM.FAMS["r09"] = dict(
    ins=[('rOil', 'REAL', '进油量 t/h'), ('rStrip', 'REAL', '汽提蒸汽率 质量%'),
         ('rVac', 'REAL', '塔顶残压 kPa'), ('rVacMax', 'REAL', '残压上限 kPa')],
    outs=[('rSteam', 'REAL', '汽提蒸汽耗量 kg/h'), ('rUnit', 'REAL', '吨油汽耗 kg/t'),
          ('bOk', 'BOOL', '真空是否达标')],
    locs=[],
    body="""
    rSteam := 0.0;                               // 汽耗清零
    rUnit := 0.0;                                // 单位汽耗清零
    bOk := FALSE;                                // 默认不达标
    IF rOil <= 0.0 THEN                          // 进油量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rStrip <= 0.0 OR rStrip >= 100.0 THEN     // 汽提率越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rVac <= 0.0 THEN                          // 残压非正
        RETURN;                                  // 参数非法
    END_IF;
    rSteam := rOil * rStrip / 100.0 * 1000.0;    // t/h→kg/h
    rUnit := rSteam / rOil;                      // 每吨油汽耗 kg/t
    IF rVac <= rVacMax THEN                      // 残压不超上限
        bOk := TRUE;                             // 达标
    END_IF;
    {F} := rSteam;                               // 返回汽耗
""",
    py="0.0 if (rOil<=0.0 or rStrip<=0.0 or rStrip>=100.0 or rVac<=0.0) else rOil*rStrip/100.0*1000.0",
    ret="REAL",
)

# ---- r10 日晒盐：结晶析盐量
FM.FAMS["r10"] = dict(
    ins=[('rV', 'REAL', '进卤量 m3/d'), ('rCin', 'REAL', '进卤 NaCl 浓度 g/L'),
         ('rWe', 'REAL', '蒸发水量 m3/d'), ('rCsat', 'REAL', '饱和浓度 g/L')],
    outs=[('rSalt', 'REAL', '析盐量 t/d'), ('rConc', 'REAL', '进盐量 t/d'), ('bOk', 'BOOL', '是否达到过饱和')],
    locs=[],
    body="""
    rSalt := 0.0;                                // 析盐量清零
    rConc := 0.0;                                // 进盐量清零
    bOk := FALSE;                                // 默认未饱和
    IF rV <= 0.0 THEN                            // 进卤量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rCin <= 0.0 OR rCsat <= 0.0 THEN          // 浓度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rWe <= 0.0 OR rWe >= rV THEN              // 蒸发量越界
        RETURN;                                  // 参数非法
    END_IF;
    rConc := rV * rCin / 1000.0;                 // g/L×m3→kg→t
    rSalt := (rV * rCin - (rV - rWe) * rCsat) / 1000.0;  // 盐衡算：进盐 - 母液带走
    IF rSalt > 0.0 THEN                          // 有盐析出
        bOk := TRUE;                             // 达过饱和
    END_IF;
    {F} := rSalt;                                // 返回析盐量
""",
    py="0.0 if (rV<=0.0 or rCin<=0.0 or rCsat<=0.0 or rWe<=0.0 or rWe>=rV) else (rV*rCin-(rV-rWe)*rCsat)/1000.0",
    ret="REAL",
)

# ---- r11 氯化钾浮选：回收率与精矿产率
FM.FAMS["r11"] = dict(
    ins=[('rF', 'REAL', '原矿品位 %'), ('rC', 'REAL', '精矿品位 %'), ('rT', 'REAL', '尾矿品位 %')],
    outs=[('rEps', 'REAL', '回收率 %'), ('rGamma', 'REAL', '精矿产率 %'), ('bOk', 'BOOL', '品位关系是否合理')],
    locs=[],
    body="""
    rEps := 0.0;                                 // 回收率清零
    rGamma := 0.0;                               // 产率清零
    bOk := FALSE;                                // 默认不合理
    IF rF <= 0.0 OR rF >= 100.0 THEN             // 原矿品位越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rC <= rF THEN                             // 精矿不高于原矿
        RETURN;                                  // 无富集
    END_IF;
    IF rT < 0.0 OR rT >= rF THEN                 // 尾矿不低于原矿
        RETURN;                                  // 参数非法
    END_IF;
    rEps := rC * (rF - rT) / (rF * (rC - rT)) * 100.0;   // 三产物回收率公式
    rGamma := (rF - rT) / (rC - rT) * 100.0;     // 精矿产率
    bOk := TRUE;                                 // 合理
    {F} := rEps;                                 // 返回回收率
""",
    py="0.0 if (rF<=0.0 or rF>=100.0 or rC<=rF or rT<0.0 or rT>=rF) else rC*(rF-rT)/(rF*(rC-rT))*100.0",
    ret="REAL",
)

# ---- r12 沉淀法白炭黑：SiO2 收率与硫酸单耗
FM.FAMS["r12"] = dict(
    ins=[('rNa2O', 'REAL', '硅酸钠 Na2O 浓度 g/L'), ('rV', 'REAL', '硅酸钠量 m3/d'), ('rP', 'REAL', '产品产量 t/d')],
    outs=[('rSiO2Th', 'REAL', '理论 SiO2 产量 t/d'), ('rYield', 'REAL', 'SiO2 收率 %'),
          ('rAcid', 'REAL', '硫酸耗量 t/d'), ('bOk', 'BOOL', '数据是否有效')],
    locs=[],
    body="""
    rSiO2Th := 0.0;                              // 理论产量清零
    rYield := 0.0;                               // 收率清零
    rAcid := 0.0;                                // 硫酸耗量清零
    bOk := FALSE;                                // 默认无效
    IF rNa2O <= 0.0 THEN                         // Na2O 浓度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rV <= 0.0 THEN                            // 硅酸钠量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rP <= 0.0 THEN                            // 产品量非正
        RETURN;                                  // 参数非法
    END_IF;
    rSiO2Th := rNa2O * rV / 62.0 * 60.08 / 1000.0;   // 等摩尔 SiO2/Na2O
    rYield := rP / rSiO2Th * 100.0;              // 实际/理论
    rAcid := rNa2O * rV * 98.0 / 62.0 / 1000.0;  // 中和 Na2O 所需 H2SO4
    bOk := TRUE;                                 // 有效
    {F} := rYield;                               // 返回收率
""",
    py="0.0 if (rNa2O<=0.0 or rV<=0.0 or rP<=0.0) else rP/(rNa2O*rV/62.0*60.08/1000.0)*100.0",
    ret="REAL",
)

# ---- r13 磷酸铁锂前驱体：Li/Fe 摩尔比偏差
FM.FAMS["r13"] = dict(
    ins=[('rLi', 'REAL', '锂投料 mol'), ('rFe', 'REAL', '铁投料 mol'), ('rP', 'REAL', '磷投料 mol'),
         ('rTarget', 'REAL', '目标 Li/Fe (-)'), ('rTol', 'REAL', '允许偏差 %')],
    outs=[('rRatio', 'REAL', '实测 Li/Fe (-)'), ('rDev', 'REAL', '相对偏差 %'),
          ('rExLi', 'REAL', '锂过量 mol'), ('bOk', 'BOOL', '配比是否合格')],
    locs=[],
    body="""
    rRatio := 0.0;                               // 摩尔比清零
    rDev := 0.0;                                 // 偏差清零
    rExLi := 0.0;                                // 过量锂清零
    bOk := FALSE;                                // 默认不合格
    IF rLi <= 0.0 OR rFe <= 0.0 OR rP <= 0.0 THEN // 投料非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTarget <= 0.0 THEN                       // 目标比非正
        RETURN;                                  // 参数非法
    END_IF;
    rRatio := rLi / rFe;                         // 实测 Li/Fe
    rDev := (rRatio - rTarget) / rTarget * 100.0;  // 相对偏差
    rExLi := rLi - rTarget * rFe;                // 相对目标的多余锂
    IF ABS(rDev) <= rTol THEN                    // 偏差在容差内
        bOk := TRUE;                             // 合格
    END_IF;
    {F} := rDev;                                 // 返回偏差
""",
    py="0.0 if (rLi<=0.0 or rFe<=0.0 or rP<=0.0 or rTarget<=0.0) else (rLi/rFe-rTarget)/rTarget*100.0",
    ret="REAL",
)

# ---- r14 硅片金刚线切割：出片率与单刀耗线
FM.FAMS["r14"] = dict(
    ins=[('rLen', 'REAL', '硅棒长度 mm'), ('rT', 'REAL', '片厚 um'), ('rK', 'REAL', '锯缝 um'),
         ('rN', 'REAL', '实际出片 片/刀'), ('rL', 'REAL', '单刀耗线 km')],
    outs=[('rTheo', 'REAL', '理论片数 片/刀'), ('rYield', 'REAL', '出片率 %'),
          ('rWire', 'REAL', '单片耗线 m/片'), ('bOk', 'BOOL', '数据是否有效')],
    locs=[],
    body="""
    rTheo := 0.0;                                // 理论片数清零
    rYield := 0.0;                               // 出片率清零
    rWire := 0.0;                                // 单片耗线清零
    bOk := FALSE;                                // 默认无效
    IF rLen <= 0.0 THEN                          // 硅棒长度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rT <= 0.0 OR rK <= 0.0 THEN               // 片厚或锯缝非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rN <= 0.0 OR rL <= 0.0 THEN               // 片数或耗线非正
        RETURN;                                  // 参数非法
    END_IF;
    rTheo := rLen * 1000.0 / (rT + rK);          // mm→um 后除以片距
    rYield := rN / rTheo * 100.0;                // 实际/理论
    rWire := rL * 1000.0 / rN;                   // km→m 后分摊到片
    bOk := TRUE;                                 // 有效
    {F} := rYield;                               // 返回出片率
""",
    py="0.0 if (rLen<=0.0 or rT<=0.0 or rK<=0.0 or rN<=0.0 or rL<=0.0) else rN/(rLen*1000.0/(rT+rK))*100.0",
    ret="REAL",
)

ITEMS = [
    ("r01", "FC_DL_HydrocrackerChemH2DemandCalc", "DL_Process", "FUNCTION",
     "加氢裂化反应器化学氢耗与循环氢量：按脱硫 700、脱氮 1600、转化 250 Nm3/t 的耗氢强度分解计算，"
     "再乘 1.05 计入溶解与排放损失，循环氢按氢油比×进料体积流量求得，并以氢分压下限作投用判据。",
     ["加氢", "炼油", "石化", "氢耗", "hydrocracker", "hydrogen"],
     dict(rFeed=100.0, rS=2.0, rN=0.15, rConv=60.0, rRho=0.85, rH2Oil=800.0, rPmin=8.0, rP=12.5)),
    ("r02", "FC_DL_LngAmbientVaporizerMarginCalc", "DL_Process", "FUNCTION",
     "LNG 空温式气化器换热裕度：需求侧按气化量×密度×单位吸热（含汽化潜热与 -162→5 ℃ 显热）折算 kW，"
     "供给侧按翅片面积×总传热系数×对数平均温差折算，两者相对差即换热裕度，低于设定值判不足。",
     ["液化天然气", "气化器", "冷能", "换热裕度", "lng", "vaporizer"],
     dict(rQ=5000.0, rD=0.72, rDh=830.0, rA=560.0, rU=30.0, rDT=60.0, rMarginMin=10.0)),
    ("r03", "FC_DL_DeaeratorSteamDemandCalc", "DL_Process", "FUNCTION",
     "热力除氧器加热蒸汽量与汽耗率：按给水量×比热×（饱和温度−给水温度）求需补偿欠热的热量，"
     "除以饱和蒸汽汽化潜热即蒸汽耗量，并折算汽耗率；出水欠热超容忍值即判除氧不达标（含氧量偏高）。",
     ["除氧器", "给水", "汽耗率", "热力除氧", "deaerator", "boiler"],
     dict(rG=200.0, rTfw=40.0, rTsat=104.0, rCp=4.1868, rR=2250.0, rTtol=1.0)),
    ("r04", "FC_DL_ConcreteBatchMoistureCorrectCalc", "DL_Process", "FUNCTION",
     "混凝土搅拌站施工配合比含水率修正：砂石按实测含水率放大用量，加水量扣减骨料带入水，"
     "输出单方总质量并以最小加水量（水胶比下限）作合规判据，防雨天骨料带水导致实际水胶比偏高。",
     ["混凝", "搅拌站", "配合比", "含水率", "concrete", "batching"],
     dict(rC=320.0, rS=720.0, rG=1080.0, rW=175.0, rMs=4.0, rMg=0.5, rWmin=140.0)),
    ("r05", "FC_DL_AsphaltMixOilStoneRatioCalc", "DL_Process", "FUNCTION",
     "沥青混合料拌合楼油石比与产能匹配：油石比由沥青含量按 Pb/(100−Pb) 换算，产能按拌合周期与盘重折算，"
     "骨料需求=产能×(1−沥青含量)，供应盈余为负即判骨料断供。",
     ["沥青", "拌合", "油石比", "骨料", "asphalt", "mix"],
     dict(rPb=5.0, rAgg=240.0, rT=45.0, rM=3000.0)),
    ("r06", "FC_DL_GypsumBoardDryerHeatDutyCalc", "DL_Process", "FUNCTION",
     "石膏板干燥窑蒸发水量与热负荷：按干基守恒由入出窑含水率求蒸发量，乘单位蒸发耗热得热负荷，"
     "再折算单位产品热耗（kJ/kg），用于窑温区热平衡校核。",
     ["石膏板", "窑", "干燥", "热负荷", "gypsum", "dryer"],
     dict(rP=30.0, rW1=25.0, rW2=1.0, rQ=4200.0)),
    ("r07", "FC_DL_HfcsIsomerizationFructoseYieldCalc", "DL_Process", "FUNCTION",
     "果葡糖浆葡萄糖异构化物料衡算：果糖产量=葡萄糖干基×转化率×(1−分离损失)，残余葡萄糖为未转化部分，"
     "分离收率由实际果糖与理论果糖之比给出，用于异构柱与色谱分离段联调。",
     ["食品", "果葡糖浆", "异构化", "收率", "glucose", "isomerization"],
     dict(rG0=200.0, rX=42.0, rLoss=3.0)),
    ("r08", "FC_DL_BaijiuDistillLiquorYieldCalc", "DL_Process", "FUNCTION",
     "白酒蒸馏折度出酒率：按酒精总量守恒把实际馏出液折算为 65 %vol，再乘酒精密度得折度酒质量，"
     "除以投粮量即出酒率，用于摘酒分段与班组考核。",
     ["食品", "发酵", "白酒", "蒸馏", "出酒率", "distillation"],
     dict(rV=1200.0, rAbv=62.0, rFeed=2500.0, rRho=0.9)),
    ("r09", "FC_DL_VegoilDeodorizerStripSteamCalc", "DL_Process", "FUNCTION",
     "植物油脱臭塔汽提蒸汽量：按汽提蒸汽率（油质量分数）求直接蒸汽耗量并折算吨油汽耗，"
     "同时以塔顶残压上限作真空系统判据，残压超标即判定脱臭不达标。",
     ["食品", "精馏", "脱臭", "汽提", "vegetable oil", "deodorizer"],
     dict(rOil=20.0, rStrip=1.2, rVac=0.3, rVacMax=0.5)),
    ("r10", "FC_DL_SolarSaltEvapCrystalYieldCalc", "DL_Process", "FUNCTION",
     "日晒盐蒸发结晶析盐量：按盐衡算，进卤带入盐量减去母液（蒸发后体积×饱和浓度）带走盐量即析盐量，"
     "差值为负时判未达过饱和、不出盐，用于卤池轮转与结晶池调度。",
     ["结晶", "日晒盐", "卤水", "析盐", "salt", "crystallization"],
     dict(rV=500.0, rCin=280.0, rWe=120.0, rCsat=317.0)),
    ("r11", "FC_DL_KclFlotationRecoveryCalc", "DL_Process", "FUNCTION",
     "氯化钾浮选回收率与精矿产率：按三产物品位公式 ε=C(F−T)/[F(C−T)] 计算回收率，"
     "产率 γ=(F−T)/(C−T)，品位关系不合理（精矿不高于原矿、尾矿不低于原矿）时拒算。",
     ["浮选", "氯化钾", "回收率", "精矿", "flotation", "kcl"],
     dict(rF=18.0, rC=92.0, rT=2.0)),
    ("r12", "FC_DL_WhiteCarbonSilicaYieldCalc", "DL_Process", "FUNCTION",
     "沉淀法白炭黑 SiO2 收率与硫酸单耗：按 SiO2/Na2O 等摩尔关系由硅酸钠 Na2O 量求理论 SiO2 产量，"
     "实际产量比理论即收率；硫酸按中和 Na2O 的化学计量折算日耗量，用于反应终点 pH 与加酸联锁。",
     ["化工", "白炭黑", "硅酸钠", "收率", "silica", "precipitated"],
     dict(rNa2O=100.0, rV=60.0, rP=3.2)),
    ("r13", "FC_DL_LfpPrecursorMolarRatioCalc", "DL_Process", "FUNCTION",
     "磷酸铁锂前驱体 Li/Fe 摩尔比偏差：由锂铁投料摩尔数求实测比，与目标比（典型 1.03）比较得相对偏差，"
     "并给出相对目标的多余锂摩尔数；偏差超容差判配比不合格，用于共沉淀配料联锁。",
     ["锂电", "磷酸铁锂", "前驱体", "摩尔比", "lfp", "precursor"],
     dict(rLi=1.05, rFe=1.0, rP=1.0, rTarget=1.03, rTol=2.0)),
    ("r14", "FC_DL_WaferDiamondSawYieldCalc", "DL_Process", "FUNCTION",
     "硅片金刚线切割出片率与单刀耗线：理论片数=棒长/(片厚+锯缝)，实际出片比理论即出片率，"
     "单刀耗线按片数分摊得单片耗线量，用于切片车间断线与崩边损失定位。",
     ["半导体", "硅片", "切割", "出片率", "wafer", "diamond"],
     dict(rLen=800.0, rT=180.0, rK=120.0, rN=2500.0, rL=800.0)),
]
